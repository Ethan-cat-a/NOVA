import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class StudyWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private var session: StudySession?

    func open(passage: String = "") {
        NSApp.activate(ignoringOtherApps: true)
        if let window, let session {
            window.deminiaturize(nil)
            window.makeKeyAndOrderFront(nil)
            if !passage.isEmpty {
                if session.busy || session.hasLesson || session.exam != nil || !session.material.text.isEmpty || session.material.image != nil {
                    let alert = NSAlert()
                    alert.messageText = "Practice with the new selection?"
                    alert.informativeText = "This replaces the open lesson or exam. Saved scores and flashcards stay on this Mac."
                    alert.addButton(withTitle: "Replace")
                    alert.addButton(withTitle: "Cancel")
                    guard alert.runModal() == .alertFirstButtonReturn else { return }
                }
                session.replace(StudyMaterial(text: passage, label: "Selected text"))
                session.tab = .practice
            }
            return
        }
        let session = StudySession(passage: passage, library: .shared)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 550, height: 616),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.title = "Caelvyr Study"
        window.backgroundColor = .white
        window.contentMinSize = NSSize(width: 470, height: 510)
        window.contentView = NSHostingView(rootView: StudyWorkspace(session: session, library: .shared, cards: .shared))
        window.center()
        self.session = session
        self.window = window
        window.makeKeyAndOrderFront(nil)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard let session, session.busy || session.canPause else { return true }
        let alert = NSAlert()
        alert.messageText = "Leave this study session?"
        if session.canPause {
            let replace = StudyLibrary.shared.paused != nil ? " This replaces your previously saved session." : ""
            let clock = session.exam?.deadline == nil ? "" : " The exam timer keeps running while closed."
            alert.informativeText = "Save the material, included image, notes and progress on this Mac? Any pending request will stop." + clock + replace
            alert.addButton(withTitle: "Save & Close")
            alert.addButton(withTitle: "Keep Studying").keyEquivalent = "\u{1b}"
            alert.addButton(withTitle: "Discard")
            switch alert.runModal() {
            case .alertFirstButtonReturn:
                guard session.canPause else { return true }
                do { try StudyLibrary.shared.pause(session.checkpoint()); return true }
                catch { session.problem = error.localizedDescription; return false }
            case .alertThirdButtonReturn: return true
            default: return false
            }
        }
        alert.informativeText = "The current request will stop."
        alert.addButton(withTitle: "Keep studying")
        alert.addButton(withTitle: "Leave")
        return alert.runModal() == .alertSecondButtonReturn
    }

    func windowWillClose(_ notification: Notification) {
        session?.cancel()
        window?.contentView = nil
        window = nil
        session = nil
    }
}

struct StudyPrimary: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 13, weight: .semibold))
                .padding(.horizontal, 18).frame(minHeight: 38)
        }.buttonStyle(SendActionStyle(shape: Capsule()))
    }
}

struct StudyWorkspace: View {
    @ObservedObject var session: StudySession
    @ObservedObject var library: StudyLibrary
    @ObservedObject var cards: FlashcardStore
    @State private var editing: StudySubject?
    @State private var discarding = false
    @State private var endingExam = false

    private var subject: StudySubject { library.subjects.first { $0.id == session.chosen } ?? library.subjects[0] }
    private var active: Bool { session.busy || session.exam != nil || session.hasLesson }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            if library.loadFailed {
                Text(StudyError.unavailable.localizedDescription).foregroundStyle(.red)
                Spacer()
            } else {
                if !active {
                    tabs
                    if let saved = library.paused, session.material.text.isEmpty, session.material.image == nil,
                       session.tab != .review, let owner = library.subjects.first(where: { $0.id == saved.subjectID }) {
                        HStack {
                            Button { session.resume(from: library) } label: {
                                Label("Resume \(saved.exam == nil ? "lesson" : "exam") · \(owner.name)", systemImage: "play.circle")
                                    .lineLimit(1)
                            }.buttonStyle(LavenderButtonStyle())
                            Spacer()
                            Button { discarding = true } label: { Image(systemName: "trash") }
                                .buttonStyle(.plain).accessibilityLabel("Delete saved session")
                        }
                    }
                }
                if let error = session.problem {
                    Text(verbatim: error).font(.callout).foregroundStyle(.red)
                        .lineLimit(3).help(error)
                }
                if let note = session.notice {
                    Text(verbatim: note).font(.callout).foregroundStyle(CaelvyrTheme.deepViolet)
                }
                if let exam = session.exam {
                    StudyExamView(session: session, library: library, cards: cards, subject: subject, exam: exam)
                } else if session.hasLesson || session.working == .lesson {
                    StudyLessonView(session: session)
                } else if session.tab == .review {
                    StudyReview(session: session, library: library, cards: cards, subject: subject)
                } else {
                    ViewThatFits(in: .vertical) {
                        StudySourceView(session: session, subject: subject)
                        ScrollView {
                            StudySourceView(session: session, subject: subject).frame(minHeight: 390)
                        }
                    }
                }
            }
        }
        .padding(22).frame(maxWidth: 740, maxHeight: .infinity, alignment: .topLeading)
        .frame(maxWidth: .infinity)
        .caelvyrPanel()
        .sheet(item: $editing) { item in
            StudyProfileEditor(library: library, cards: cards, item: item) { newID in
                if session.chosen != newID { session.selectSubject(newID) }
                session.includeNotes = false
            }
        }
        .confirmationDialog("Delete the saved session?", isPresented: $discarding, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                do { try library.pause(nil) } catch { session.problem = error.localizedDescription }
            }
        }
        .confirmationDialog("End the exam without recording a score?", isPresented: $endingExam, titleVisibility: .visible) {
            Button("End exam", role: .destructive) { session.restart() }
            Button("Keep answering", role: .cancel) {}
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "graduationcap.fill").font(.system(size: 20))
                .frame(width: 42, height: 42).caelvyrPill().accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Study").font(.system(size: 22, weight: .bold, design: .rounded))
                Text(subject.level.rawValue + " · Adaptive").font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
            }
            Spacer()
            if session.exam != nil || session.hasLesson {
                Text(verbatim: subject.name).lineLimit(1).font(.callout.weight(.medium))
                Button(session.exam == nil ? "End lesson" : session.graded ? "Done" : "End exam") {
                    if session.exam != nil && !session.graded { endingExam = true } else { session.restart() }
                }.buttonStyle(LavenderButtonStyle())
            } else {
                Menu {
                    ForEach(library.subjects) { item in
                        Button {
                            guard item.id != subject.id else { return }
                            session.selectSubject(item.id)
                        } label: {
                            Label(item.name, systemImage: item.id == subject.id ? "checkmark" : "book")
                        }
                    }
                    Divider()
                    Button("New subject…") { editing = StudySubject(name: "") }
                    Button("Edit subject and memory…") { session.chosen = subject.id; editing = subject }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "book.closed")
                        Text(verbatim: subject.name).lineLimit(1)
                        Image(systemName: "chevron.down").font(.caption.bold())
                    }.font(.body.weight(.medium)).padding(.horizontal, 12).frame(height: 32).caelvyrPill()
                }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
                .disabled(active || library.loadFailed)
                .help("Switch subjects, create a subject or edit its memory")
                Button { editing = StudySubject(name: "") } label: {
                    Image(systemName: "plus").frame(width: 32, height: 32).caelvyrPill()
                }.buttonStyle(.plain).disabled(active || library.loadFailed)
                .accessibilityLabel("New subject").help("New subject")
            }
        }
    }

    private var tabs: some View {
        HStack(spacing: 4) {
            ForEach(StudySession.Tab.allCases, id: \.self) { tab in
                let selected = tab == session.tab
                Button {
                    session.tab = tab
                    session.problem = nil
                    session.notice = nil
                } label: {
                    Label(tab.rawValue, systemImage: tab == .learn ? "lightbulb" : tab == .practice ? "pencil.and.list.clipboard" : "rectangle.stack")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .foregroundStyle(selected ? .white : CaelvyrTheme.deepViolet)
                        .background(selected ? CaelvyrTheme.violet : .clear, in: Capsule())
                        .contentShape(Capsule())
                }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4).background(CaelvyrTheme.control, in: Capsule())
    }
}

private struct StudyProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var library: StudyLibrary
    let cards: FlashcardStore
    @State var item: StudySubject
    let select: (UUID) -> Void
    @State private var problem: String?
    @State private var deleting = false
    @State private var resetting = false
    private var exists: Bool { library.subjects.contains { $0.id == item.id } }

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(exists ? "Edit subject" : "New subject").font(.system(size: 20, weight: .bold, design: .rounded))
            TextField("Biology, Calculus, History…", text: $item.name)
                .textFieldStyle(.plain).padding(12).caelvyrCard(radius: 12)
                .accessibilityLabel("Subject name")
            HStack {
                Text("Subject memory").font(.headline)
                Spacer()
                Text("\(item.notes.count)/600").font(.caption).foregroundStyle(.secondary)
            }
            TextEditor(text: $item.notes).font(.body).scrollContentBackground(.hidden)
                .padding(8).caelvyrCard(radius: 12).accessibilityLabel("Learning goals or preferences")
            Text("Add goals or preferences, such as “Use simple examples before equations.” Notes stay on this Mac unless you include them in a session.")
                .font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk).fixedSize(horizontal: false, vertical: true)
            if let problem { Text(problem).font(.caption).foregroundStyle(.red) }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                if exists {
                    Menu("Manage") {
                        Button("Reset scores…") { resetting = true }.disabled(item.marks.isEmpty && item.streak == nil)
                        Button("Remove subject…", role: .destructive) { deleting = true }.disabled(library.subjects.count <= 1)
                    }.fixedSize()
                }
                Spacer()
                Button("Save") {
                    do { try library.update(item); select(item.id); dismiss() }
                    catch { problem = error.localizedDescription }
                }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(20).frame(width: 390, height: 380).caelvyrPanel()
        .confirmationDialog("Remove this subject, its notes, scores, mistakes and saved session? Cards will stay in All cards.", isPresented: $deleting, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                do { try library.remove(item.id, cards: cards); select(library.subjects[0].id); dismiss() }
                catch { problem = error.localizedDescription }
            }
        }
        .confirmationDialog("Clear scores, mistakes and streak? This resets adaptive difficulty.", isPresented: $resetting, titleVisibility: .visible) {
            Button("Reset scores", role: .destructive) {
                do { try library.reset(item.id); item.marks = []; item.streak = nil }
                catch { problem = error.localizedDescription }
            }
        }
    }
}

private struct StudySourceView: View {
    @ObservedObject var session: StudySession
    let subject: StudySubject
    @State private var pdf: StudyPDF?
    @State private var picking = false
    @State private var showingNotes = false
    @State private var preview: NSImage?
    private var practice: Bool { session.tab == .practice }
    private var limit: Int { ContextTextExtractor.maximumCharacters }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(practice ? (session.timerMinutes > 0 ? "Mock exam" : "Practice exam") : "Study material")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                Spacer()
                Button { picking = true } label: { Label("Add file", systemImage: "paperclip") }
                    .help("Replace the input with a PDF, Word document, image or text file")
                Button { session.capture() } label: { Label("Capture area", systemImage: "viewfinder") }
                    .help("Choose a window or display, then drag over a diagram or equation.")
            }
            .buttonStyle(LavenderButtonStyle())
            .disabled(session.busy)
            .fileImporter(isPresented: $picking, allowedContentTypes: [.pdf, .image, .plainText, .rtf] + ["docx","doc","md"].compactMap { UTType(filenameExtension: $0) }) { result in
                do {
                    let url = try result.get()
                    if url.pathExtension.lowercased() == "pdf" { pdf = StudyPDF(url: url) }
                    else { session.importSource { try await StudyMaterial.load(url) } }
                } catch { session.problem = error.localizedDescription }
            }
            .sheet(item: $pdf) { document in
                StudyPagePicker(pdf: document) { pages in
                    session.importSource { try await StudyMaterial.load(document.url, pdfPages: pages) }
                }
            }
            .sheet(item: $session.crop) { capture in
                StudyCropEditor(capture: capture) { image in
                    session.importSource { try await StudyMaterial.fromImage(image, name: "Selected region") }
                }
            }
            source
                .onAppear { preview = session.material.image.flatMap { NSImage(data: $0) } }
                .onChange(of: session.material.image) { data in preview = data.flatMap { NSImage(data: $0) } }
            if let working = session.working {
                HStack {
                    VioletThinkingDots()
                    Text(working.rawValue).foregroundStyle(CaelvyrTheme.deepViolet)
                    Spacer()
                    Button("Stop") { session.cancel() }.buttonStyle(LavenderButtonStyle())
                }
            } else {
                controls
                if !subject.notes.isEmpty {
                    HStack {
                        Toggle("Include subject memory", isOn: $session.includeNotes)
                        Button("Preview") { showingNotes = true }.popover(isPresented: $showingNotes) {
                            Text(verbatim: subject.notes).textSelection(.enabled).padding().frame(width: 285)
                        }
                    }.font(.callout)
                }
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: session.destination + " · Precision").font(.caption.bold())
                            .lineLimit(1).truncationMode(.middle).help(session.destination)
                        Text(session.includeImage ? "Sends subject, material and crop" : "Sends subject and reviewed text")
                            .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
                    }
                    Spacer()
                    StudyPrimary(title: practice ? (session.timerMinutes > 0 ? "Create mock exam" : "Create exam") : session.lessonType.startTitle,
                                 icon: practice ? "checklist" : "sparkles") { session.start(subject) }
                        .disabled(!session.canStart)
                }
            }
        }
    }

    private var source: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !session.material.label.isEmpty {
                HStack {
                    Text(verbatim: session.material.label).font(.callout.weight(.semibold)).lineLimit(1)
                    Spacer()
                    Button { session.replace(StudyMaterial()) } label: {
                        Image(systemName: "xmark.circle.fill")
                    }.buttonStyle(.plain).accessibilityLabel("Clear material")
                }
            }
            if let data = session.material.image, let preview {
                HStack(spacing: 10) {
                    Image(nsImage: preview).resizable().scaledToFit().frame(width: 110, height: 68)
                        .accessibilityLabel("Selected crop")
                    VStack(alignment: .leading, spacing: 4) {
                        if session.provider.provider != .caelvyrCloud && data.count <= 4_194_304 {
                            Toggle("Send this image too", isOn: $session.includeImage)
                            Text("Requires a vision model. Check the text below.")
                        } else {
                            Text(data.count > 4_194_304 ? "Image exceeds 4 MB. Choose a smaller area or use the text below." : "Text only. Check symbols and describe any shapes. A direct vision model can read the crop.")
                        }
                    }.font(.caption)
                }
            }
            ZStack(alignment: .topLeading) {
                if session.material.text.isEmpty {
                    Text(practice ? "Paste a passage, enter a topic or add your notes…" : "What would you like to understand?\nTry “Why does the moon have phases?”")
                        .font(.body).lineSpacing(4).foregroundStyle(.secondary)
                        .padding(.horizontal, 5).allowsHitTesting(false)
                }
                TextEditor(text: $session.material.text)
                    .font(.body).scrollContentBackground(.hidden).accessibilityLabel("Study material")
            }.frame(minHeight: 55, maxHeight: .infinity)
            HStack {
                Text(!session.material.pages.isEmpty && session.material.sources.isEmpty ? "Edited text · Page links off" : session.material.pageWarning ?? (session.material.truncated ? "Excerpt only. Check the text before sending." : "Review before sending."))
                    .fontWeight(session.material.truncated ? .semibold : .regular)
                    .foregroundStyle(session.material.truncated ? CaelvyrTheme.deepViolet : CaelvyrTheme.secondaryInk)
                Spacer()
                Text("\(session.material.text.count) / \(limit)").monospacedDigit()
                    .foregroundStyle(session.material.text.count > limit ? Color.red : CaelvyrTheme.secondaryInk)
            }.font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
        }
        .padding(14).caelvyrCard().disabled(session.busy)
    }

    private var controls: some View {
        Group {
            if practice {
                HStack {
                    Picker("Timer", selection: $session.timerMinutes) {
                        Text("Untimed").tag(0)
                        ForEach([5, 10, 15, 30], id: \.self) { Text("\($0) min").tag($0) }
                    }.labelsHidden().frame(width: 106).accessibilityLabel("Exam timer")
                        .help("Starts when questions appear and keeps running if you save and close. Blank answers count as missed.")
                    Spacer()
                    Text("Questions").font(.callout.weight(.medium))
                    Picker("Questions", selection: $session.count) {
                        ForEach([3, 5, 10], id: \.self) { Text("\($0)").tag($0) }
                    }.labelsHidden().pickerStyle(.segmented).frame(width: 168)
                }
            } else {
                HStack {
                    Picker("Lesson", selection: $session.lessonType) {
                        Text("Tutor").tag(StudyActivity.tutor)
                        Text("Explain").tag(StudyActivity.explain)
                        Text("Teach Me Back").tag(StudyActivity.teachBack)
                    }.labelsHidden().pickerStyle(.segmented).frame(width: 250)
                    Text(session.lessonType.hint).fixedSize(horizontal: false, vertical: true)
                        .font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
                }
            }
        }
    }

}

struct StudyCropEditor: View {
    let capture: StudyCrop
    var onCancel: (() -> Void)? = nil
    let onUse: (CGImage) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var rect: CGRect = .zero

    var body: some View {
        let image = capture.image
        let scale = min(610 / CGFloat(image.width), 380 / CGFloat(image.height))
        let size = CGSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
        VStack(alignment: .leading, spacing: 14) {
            Text("Drag to select a region").font(.title2.bold())
            Text("Only the selected area goes into your preview. Nothing is sent yet.").font(.callout)
            Image(decorative: image, scale: 1).resizable()
                .frame(width: size.width, height: size.height)
                .overlay(alignment: .topLeading) {
                    if !rect.isEmpty {
                        Rectangle().strokeBorder(.white, lineWidth: 4)
                            .overlay(Rectangle().strokeBorder(CaelvyrTheme.violet, lineWidth: 2))
                            .frame(width: rect.width, height: rect.height)
                            .offset(x: rect.minX, y: rect.minY)
                    }
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                    rect = CGRect(origin: value.startLocation, size: value.translation)
                        .standardized.intersection(CGRect(origin: .zero, size: size))
                })
                .frame(maxWidth: .infinity)
            HStack {
                Spacer()
                Button("Cancel") { if let onCancel { onCancel() } else { dismiss() } }.keyboardShortcut(.cancelAction)
                StudyPrimary(title: "Use region", icon: "crop") {
                    guard let region = capture.region(rect, scale: scale) else { return }
                    if onCancel == nil { dismiss() }
                    onUse(region)
                }.disabled(rect.width < 5 || rect.height < 5)
            }
        }.padding(20).frame(width: 650).caelvyrPanel()
    }
}
