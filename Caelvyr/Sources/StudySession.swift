import AppKit
import SwiftUI
import ImageIO
import UniformTypeIdentifiers

struct StudyMaterial {
    var text = ""
    var label = ""
    var image: Data?
    var truncated = false
    var pageWarning: String?

    static func load(_ url: URL) async throws -> Self {
        if UTType(filenameExtension: url.pathExtension)?.conforms(to: .image) == true {
            return try await Task.detached(priority: .userInitiated) {
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                      let crop = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 1536
                      ] as CFDictionary) else { throw ContextCaptureError.unsupportedFile }
                return try await fromImage(crop, name: url.lastPathComponent)
            }.value
        }
        let item = try await ContextTextExtractor.readFile(at: url)
        return Self(text: item.extractedText, label: item.name, truncated: item.wasTruncated, pageWarning: item.pageWarning)
    }

    static func fromImage(_ image: CGImage, name: String) async throws -> Self {
        try Task.checkCancellation()
        let item = try? await ContextTextExtractor.readScreenshot(image, name: name)
        try Task.checkCancellation()
        // A diagram without recognized text is still useful for a direct vision model.
        guard let png = item?.previewData ?? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        else { throw ContextCaptureError.unsupportedFile }
        return Self(text: item?.extractedText ?? "", label: name, image: png, truncated: item?.wasTruncated ?? false)
    }
}

struct StudyCrop: Identifiable {
    let id = UUID()
    let image: CGImage

    func region(_ rect: CGRect, scale: CGFloat) -> CGImage? {
        guard scale > 0, rect.width >= 5, rect.height >= 5 else { return nil }
        let pixels = rect.applying(CGAffineTransform(scaleX: 1 / scale, y: 1 / scale)).integral
        return image.cropping(to: pixels.intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height)))
    }
}

@MainActor
final class StudySession: ObservableObject {
    enum Tab: String, CaseIterable { case learn = "Learn", practice = "Practice", review = "Review" }
    @Published var tab: Tab = .learn
    @Published var material = StudyMaterial()
    @Published var includeImage = false
    @Published var includeNotes = false
    @Published var lessonType: StudyActivity = .tutor
    @Published var count = 5
    @Published private(set) var exam: StudyExam?
    @Published private(set) var graded = false
    @Published var index = 0
    @Published var draft = ""
    @Published private(set) var dialogue: [NovaAPIMessage] = []
    enum Work: String {
        case capture = "Choose a window or display…", reading = "Reading on this Mac…"
        case exam = "Preparing questions…", lesson = "Thinking…"
    }
    @Published private(set) var working: Work?
    @Published var crop: StudyCrop?
    private var cancelPicker: (() -> Void)?
    @Published private(set) var output = NovaResponseStreamBuffer()
    @Published var problem: String?
    @Published var notice: String?
    @Published private(set) var provider: AIProviderConfiguration

    private let configuration: @MainActor () -> AIProviderConfiguration
    private let client: NovaAPIClient
    private var task: Task<Void, Never>?
    private var revision = UUID()
    private var context: [NovaAPIMessage] = []
    private var sharedImage: Data?

    init(passage: String = "", client: NovaAPIClient? = nil,
         configuration: @escaping @MainActor () -> AIProviderConfiguration = { NovaAccountStore.shared.aiProviderConfiguration }) {
        self.configuration = configuration
        self.client = client ?? .shared
        self.provider = configuration()
        if !passage.isEmpty {
            material = StudyMaterial(text: passage, label: "Selected text")
            tab = .practice
        }
    }

    var destination: String { provider.destination }

    var busy: Bool { working != nil }
    var hasLesson: Bool { !context.isEmpty }
    var canStart: Bool {
        !busy && material.text.count <= ContextTextExtractor.maximumCharacters &&
        (!material.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (includeImage && material.image != nil))
    }

    func cancel() {
        revision = UUID()
        cancelPicker?()
        cancelPicker = nil
        crop = nil
        task?.cancel()
        task = nil
        working = nil
    }

    func restart() {
        cancel()
        problem = nil
        notice = nil
        index = 0
        exam = nil
        graded = false
        draft = ""
        context = []
        dialogue = []
        sharedImage = nil
        includeImage = false
        includeNotes = false
        provider = configuration()
    }

    func replace(_ item: StudyMaterial) {
        restart()
        material = item
    }

    func capture() {
        guard !busy else { return }
        guard #available(macOS 14.0, *) else {
            problem = ContextCaptureError.systemCaptureUnavailable.localizedDescription
            return
        }
        let picker = ScreenContextPicker()
        problem = nil
        working = .capture
        cancelPicker = { picker.cancel() }
        let token = revision
        do {
            try picker.presentImage { [weak self] result in
                guard let self, self.revision == token else { return }
                self.working = nil
                self.cancelPicker = nil
                switch result {
                case .success(let image): self.crop = StudyCrop(image: image)
                case .failure(let error):
                    if !(error is CancellationError) { self.problem = error.localizedDescription }
                }
            }
        } catch {
            cancelPicker = nil
            working = nil
            problem = error.localizedDescription
        }
    }

    func importSource(_ load: @escaping () async throws -> StudyMaterial) {
        guard !busy else { return }
        problem = nil
        working = .reading
        let token = UUID()
        revision = token
        task = Task { [weak self] in
            do {
                let item = try await load()
                guard let self, self.revision == token, !Task.isCancelled else { return }
                self.replace(item)
            } catch {
                guard let self, self.revision == token else { return }
                self.problem = error.localizedDescription
                self.working = nil
                self.task = nil
            }
        }
    }

    func start(_ subject: StudySubject) {
        guard canStart, !hasLesson, exam == nil, tab != .review else { return }
        let activity = tab == .practice ? StudyActivity.exam : lessonType
        let image = includeImage ? material.image : nil
        let messages = activity.messages(subject: subject, includeNotes: includeNotes,
                                         source: material.text, count: count, image: image != nil)
        submit(messages, image: image, activity: activity, question: nil)
    }

    func ask(_ input: String) {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard hasLesson, !busy, !text.isEmpty, text.count <= 2000 else { return }
        // Retain the original tutor question and up to four complete exchanges.
        // The source already ends with a user turn, so the next role must be assistant.
        var messages = context
        messages.append(contentsOf: dialogue.prefix(1))
        messages.append(contentsOf: dialogue.dropFirst().suffix(8))
        messages.append(NovaAPIMessage(role: "user", content: text))
        submit(messages, image: sharedImage, activity: lessonType, question: text)
    }

    private func submit(_ messages: [NovaAPIMessage], image: Data?, activity: StudyActivity, question: String?) {
        guard configuration() == provider else {
            if !hasLesson { provider = configuration(); includeNotes = false; includeImage = false }
            problem = "Provider changed. Review your destination before starting a new lesson or exam."
            return
        }
        guard image == nil || provider.provider != .caelvyrCloud else { problem = StudyError.imageUnsupported.localizedDescription; return }
        let token = UUID()
        revision = token
        let target = provider
        let requested = count
        problem = nil
        notice = nil
        working = activity == .exam ? .exam : .lesson
        let buffer = NovaResponseStreamBuffer()
        output = buffer
        task = Task { [weak self, client] in
            defer {
                if let self, self.revision == token { self.working = nil; self.task = nil }
            }
            do {
                let auth = target.provider == .caelvyrCloud ? try await NovaAccountStore.shared.accessTokenForRequest() : nil
                try Task.checkCancellation()
                guard self?.configuration() == target else { throw StudyError.changed }
                try await client.stream(messages: messages, accessToken: auth, configuration: target,
                                        mode: .thinker, enableAgentTools: false, studyImage: image) { text in
                    if !Task.isCancelled { buffer.append(text) }
                }
                guard let self, self.revision == token, !Task.isCancelled else { return }
                buffer.flush()
                let text = buffer.text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { throw NovaAPIError.invalidResponse }
                if activity == .exam {
                    let questions = try StudyQuestion.parse(text, limit: requested)
                    self.exam = StudyExam(questions: questions)
                    self.index = 0
                    if questions.count < requested { self.notice = "Received \(questions.count) usable questions out of \(requested)." }
                } else {
                    if let question {
                        self.dialogue.append(.init(role: "user", content: question))
                        if self.draft.trimmingCharacters(in: .whitespacesAndNewlines) == question { self.draft = "" }
                    } else {
                        self.context = messages
                        self.sharedImage = image
                    }
                    self.dialogue.append(.init(role: "assistant", content: text))
                }
            } catch {
                guard let self, self.revision == token, !Task.isCancelled else { return }
                self.problem = NovaAPIError.message(for: error, provider: target.provider)
            }
            if target.provider == .caelvyrCloud { Task { await NovaAccountStore.shared.refreshCreditBalance() } }
        }
    }

    func choose(_ choice: Int) {
        guard !graded else { return }
        exam?.choose(choice, for: index)
    }

    func grade(in library: StudyLibrary, subjectID: UUID) {
        guard !graded, let exam, exam.complete else { return }
        do {
            try library.record(exam, for: subjectID)
            graded = true
            notice = nil
            problem = nil
        } catch { problem = error.localizedDescription }
    }
}
