import AppKit
import ImageIO
import PDFKit
import ScreenCaptureKit
import UniformTypeIdentifiers
import Vision

struct ContextAttachment: Identifiable {
    enum Kind: Equatable {
        case image
        case pdf
        case screenshot
        case selection
        case word
        case textDocument

        var label: String {
            switch self {
            case .image: return "Image"
            case .pdf: return "PDF"
            case .screenshot: return "Screenshot"
            case .selection: return "Selected text"
            case .word: return "Word document"
            case .textDocument: return "Text document"
            }
        }

        var icon: String {
            switch self {
            case .image: return "photo"
            case .pdf: return "doc.richtext"
            case .screenshot: return "viewfinder"
            case .selection: return "text.quote"
            case .word: return "doc.text"
            case .textDocument: return "doc.plaintext"
            }
        }
    }

    let id = UUID()
    let name: String
    let kind: Kind
    let extractedText: String
    let previewData: Data?
    let originalCharacterCount: Int
    var fromLibrary: Bool = false

    // The text length alone cannot tell us about PDF pages we did not read.
    var pageWarning: String?
    var pdfPages: [StudyPage] = []
    var wasTruncated: Bool { pageWarning != nil || extractedText.count < originalCharacterCount }
}

enum ContextCaptureError: LocalizedError {
    case unsupportedFile
    case fileTooLarge
    case noReadableText
    case systemCaptureUnavailable, captureInProgress

    var errorDescription: String? {
        switch self {
        case .unsupportedFile:
            return "Choose an image, PDF, Word document or supported source-code file."
        case .fileTooLarge:
            return "This file is too large to read. Choose a file smaller than 20 MB."
        case .noReadableText:
            return "Caelvyr couldn’t find readable text. Try a clearer image or a document containing text."
        case .captureInProgress: return "Finish the open screen capture first."
        case .systemCaptureUnavailable:
            return "Screen capture requires macOS 14 or later. You can still add an image or PDF."
        }
    }
}

enum ContextTextExtractor {
    static let maximumCharacters = 15_000
    static let sourceCodeExtensions = [
        "swift", "m", "h", "c", "cc", "cpp", "cxx", "py", "js", "jsx", "ts", "tsx",
        "java", "kt", "go", "rs", "rb", "php", "sh", "zsh", "json", "yaml", "yml",
        "toml", "xml", "plist", "html", "css", "scss", "sql", "gradle", "pbxproj"
    ]
    static var sourceCodeTypes: [UTType] {
        sourceCodeExtensions.compactMap { UTType(filenameExtension: $0) }
    }

    static let maximumFileBytes = 20 * 1024 * 1024
    static let maximumPDFPages = 12

    static func readFile(at url: URL, pdfPages: [Int]? = nil) async throws -> ContextAttachment {
        try await Task.detached(priority: .userInitiated) {
            try extractFile(at: url, pdfPages: pdfPages)
        }.value
    }

    static func readScreenshot(_ image: CGImage, name: String) async throws -> ContextAttachment {
        try await Task.detached(priority: .userInitiated) {
            let text = try recognizeText(in: image)
            return try makeAttachment(
                name: name,
                kind: .screenshot,
                text: text,
                previewData: pngData(from: image)
            )
        }.value
    }

    private static func extractFile(at url: URL, pdfPages: [Int]?) throws -> ContextAttachment {
        guard url.isFileURL else { throw ContextCaptureError.unsupportedFile }
        let didStartAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccess { url.stopAccessingSecurityScopedResource() }
        }

        let values = try url.resourceValues(forKeys: [.fileSizeKey])
        if let size = values.fileSize, size > maximumFileBytes {
            throw ContextCaptureError.fileTooLarge
        }

        if WordDocument.isWordFile(url) {
            return try makeAttachment(
                name: url.lastPathComponent,
                kind: .word,
                text: WordDocument.readText(from: url),
                previewData: nil
            )
        }
        switch url.pathExtension.lowercased() {
        case "txt", "md", "eml", "csv", "swift", "m", "h", "c", "cc", "cpp", "cxx", "py", "js", "jsx", "ts", "tsx", "java", "kt", "go", "rs", "rb", "php", "sh", "zsh", "json", "yaml", "yml", "toml", "xml", "plist", "html", "css", "scss", "sql", "gradle", "pbxproj":
            let data = try Data(contentsOf: url)
            let text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
            return try makeAttachment(
                name: url.lastPathComponent,
                kind: .textDocument,
                text: text,
                previewData: nil
            )
        case "rtf":
            let attributed = try NSAttributedString(
                url: url,
                options: [.documentType: NSAttributedString.DocumentType.rtf],
                documentAttributes: nil
            )
            return try makeAttachment(
                name: url.lastPathComponent,
                kind: .textDocument,
                text: attributed.string,
                previewData: nil
            )
        default:
            break
        }
        if UTType(filenameExtension: url.pathExtension)?.conforms(to: .pdf) == true {
            return try extractPDF(at: url, selected: pdfPages)
        }
        if UTType(filenameExtension: url.pathExtension)?.conforms(to: .image) == true {
            return try extractImage(at: url)
        }
        throw ContextCaptureError.unsupportedFile
    }

    private static func extractImage(at url: URL) throws -> ContextAttachment {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw ContextCaptureError.unsupportedFile
        }
        let text = try recognizeText(in: image)
        return try makeAttachment(
            name: url.lastPathComponent,
            kind: .image,
            text: text,
            previewData: thumbnailData(from: source)
        )
    }

    private static func extractPDF(at url: URL, selected: [Int]?) throws -> ContextAttachment {
        guard let document = PDFDocument(url: url), document.pageCount > 0 else {
            throw ContextCaptureError.unsupportedFile
        }

        let numbers = selected ?? Array(1...min(document.pageCount, maximumPDFPages))
        guard !numbers.isEmpty, numbers.count <= maximumPDFPages, numbers == Set(numbers).sorted(),
              numbers.allSatisfy({ (1...document.pageCount).contains($0) })
        else { throw ContextCaptureError.unsupportedFile }

        var pages = [StudyPage]()
        var remaining = maximumCharacters
        var clipped = false
        for number in numbers {
            let prefix = "Page \(number)\n"
            let budget = remaining - prefix.count - (pages.isEmpty ? 0 : 2)
            guard budget > 0 else { break }
            guard let page = document.page(at: number - 1) else { continue }
            var text = page.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if text.count <= 30 {
                let image = page.thumbnail(of: NSSize(width: 1700, height: 1700), for: .cropBox)
                if let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
                   let recognized = try? recognizeText(in: cg), !recognized.isEmpty {
                    text = recognized
                }
            }
            guard !text.isEmpty else { continue }
            let excerpt = String(text.prefix(budget))
            pages.append(StudyPage(number: number, text: excerpt))
            remaining = budget - excerpt.count
            if excerpt.count < text.count { clipped = true; break }
        }

        let previewImage = document.page(at: numbers[0] - 1)?.thumbnail(of: NSSize(width: 520, height: 680), for: .cropBox)
        var attachment = try makeAttachment(
            name: url.lastPathComponent,
            kind: .pdf,
            text: pages.map(\.section).joined(separator: "\n\n"),
            previewData: previewImage.flatMap(pngData(from:))
        )
        attachment.pdfPages = pages
        if pages.count < numbers.count || (selected == nil && pages.count < document.pageCount) || clipped {
            let total = selected == nil ? document.pageCount : numbers.count
            attachment.pageWarning = "Excerpt only · Read \(pages.count) of \(total) pages" + (clipped ? " · Text cut short" : "")
        }
        return attachment
    }

    private static func recognizeText(in image: CGImage) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true

        try VNImageRequestHandler(cgImage: image).perform([request])
        let observations = (request.results ?? []).sorted {
            $0.boundingBox.midY > $1.boundingBox.midY
        }
        return observations.compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func makeAttachment(
        name: String,
        kind: ContextAttachment.Kind,
        text: String,
        previewData: Data?
    ) throws -> ContextAttachment {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { throw ContextCaptureError.noReadableText }
        return ContextAttachment(
            name: name,
            kind: kind,
            extractedText: String(cleaned.prefix(maximumCharacters)),
            previewData: previewData,
            originalCharacterCount: cleaned.count
        )
    }

    private static func thumbnailData(from source: CGImageSource) -> Data? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 900,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return pngData(from: thumbnail)
    }

    private static func pngData(from image: CGImage) -> Data? {
        let representation = NSBitmapImageRep(cgImage: image)
        return representation.representation(using: .png, properties: [:])
    }

    private static func pngData(from image: NSImage) -> Data? {
        guard let tiff = image.tiffRepresentation,
              let representation = NSBitmapImageRep(data: tiff) else { return nil }
        return representation.representation(using: .png, properties: [:])
    }
}

@MainActor
protocol ScreenContextCapturing: AnyObject {
    func present(completion: @escaping (Result<ContextAttachment, Error>) -> Void) throws
}

@available(macOS 14.0, *)
@MainActor
final class ScreenContextPicker: NSObject, @preconcurrency SCContentSharingPickerObserver, ScreenContextCapturing {
    private var completion: ((Result<CGImage, Error>) -> Void)?
    private var isRegistered = false

    func present(completion: @escaping (Result<ContextAttachment, Error>) -> Void) throws {
        try presentImage { result in
            Task { @MainActor in
                do {
                    let item = try await ContextTextExtractor.readScreenshot(result.get(), name: "Screen capture")
                    completion(.success(item))
                } catch { completion(.failure(error)) }
            }
        }
    }

    func cancel() {
        if isRegistered { finish(.failure(CancellationError()), picker: .shared) }
    }

    func presentImage(completion: @escaping (Result<CGImage, Error>) -> Void) throws {
        let picker = SCContentSharingPicker.shared
        guard !picker.isActive else { throw ContextCaptureError.captureInProgress }
        self.completion = completion
        var configuration = SCContentSharingPickerConfiguration()
        configuration.allowedPickerModes = [.singleDisplay, .singleWindow]
        configuration.excludedBundleIDs = [Bundle.main.bundleIdentifier ?? "com.novatechnologies.novacopilot"]
        configuration.allowsChangingSelectedContent = false
        picker.defaultConfiguration = configuration
        picker.add(self)
        picker.isActive = true
        isRegistered = true
        picker.present()
    }

    func contentSharingPicker(
        _ picker: SCContentSharingPicker,
        didUpdateWith filter: SCContentFilter,
        for stream: SCStream?
    ) {
        Task { @MainActor in
            do {
                let configuration = SCStreamConfiguration()
                guard isRegistered else { return }
                let size = filter.contentRect.size
                let scale = min(CGFloat(filter.pointPixelScale), 4096 / max(1, size.width, size.height))
                configuration.width = max(1, Int(size.width * scale))
                configuration.height = max(1, Int(size.height * scale))
                configuration.showsCursor = false
                let image = try await SCScreenshotManager.captureImage(
                    contentFilter: filter,
                    configuration: configuration
                )
                finish(.success(image), picker: picker)
            } catch {
                finish(.failure(error), picker: picker)
            }
        }
    }

    func contentSharingPicker(_ picker: SCContentSharingPicker, didCancelFor stream: SCStream?) {
        finish(.failure(CancellationError()), picker: picker)
    }

    func contentSharingPickerStartDidFailWithError(_ error: Error) {
        finish(.failure(error), picker: .shared)
    }

    private func finish(_ result: Result<CGImage, Error>, picker: SCContentSharingPicker) {
        guard isRegistered else { return }
        isRegistered = false
        picker.remove(self)
        picker.isActive = false
        let callback = completion
        completion = nil
        callback?(result)
    }
}

/// Browser and desktop share only a random pasteboard name in the launch URL.
struct VaeltrioRequest: Identifiable {
    enum Action: String { case ask, context, study, patch }
    let id: UUID
    let action: Action
    let text: String

    @MainActor
    static func requestFrontmostTab() -> Bool {
        guard let browser = NSWorkspace.shared.frontmostApplication,
              browser.bundleIdentifier == "com.novaos.desktop",
              let url = browser.bundleURL,
              Bundle(url: url)?.object(forInfoDictionaryKey: "VaeltrioBridgeVersion") as? Int == 1 else { return false }
        DistributedNotificationCenter.default().postNotificationName(
            .init("com.novaos.desktop.capture.v1"),
            object: String(ProcessInfo.processInfo.processIdentifier),
            userInfo: nil, deliverImmediately: true
        )
        return true
    }

    static func matches(_ url: URL) -> Bool {
        url.scheme == "com.novatechnologies.novacopilot" && url.host == "vaeltrio"
    }

    @MainActor
    static func take(_ url: URL, now: Date = Date()) -> Self? {
        guard matches(url), let id = UUID(uuidString: url.lastPathComponent),
              url.absoluteString == "com.novatechnologies.novacopilot://vaeltrio/" + id.uuidString else { return nil }
        let board = NSPasteboard(name: .init("com.novaos.desktop." + id.uuidString))
        guard let data = board.data(forType: .init("com.novaos.desktop.context")) else { return nil }
        board.clearContents()
        guard data.count < 65536,
              let fields = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let created = fields["created"] as? Date, (0..<45).contains(now.timeIntervalSince(created)),
              let raw = fields["action"] as? String, let action = Action(rawValue: raw),
              let text = fields["text"] as? String, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              text.utf16.count <= ContextTextExtractor.maximumCharacters else { return nil }
        return Self(id: id, action: action, text: text)
    }

    var attachment: ContextAttachment {
        ContextAttachment(name: "Vaeltrio · Web excerpt", kind: .selection,
                          extractedText: text, previewData: nil, originalCharacterCount: text.count)
    }
}
