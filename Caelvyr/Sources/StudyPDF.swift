import SwiftUI
import PDFKit

struct StudyPage: Codable, Equatable, Identifiable {
    let number: Int
    let text: String
    var id: Int { number }
    var section: String { "Page \(number)\n\(text)" }

    static func selection(_ input: String, total: Int) -> [Int]? {
        guard total > 0, input.count <= 128 else { return nil }
        var pages = Set<Int>()
        for part in input.replacingOccurrences(of: "–", with: "-").components(separatedBy: ",") {
            let bounds = part.components(separatedBy: "-").map { $0.trimmingCharacters(in: .whitespaces) }
            guard bounds.count <= 2, let first = Int(bounds[0]), let last = Int(bounds.last ?? ""),
                  first > 0, last >= first, last <= total, last - first < ContextTextExtractor.maximumPDFPages
            else { return nil }
            pages.formUnion(first...last)
            guard pages.count <= ContextTextExtractor.maximumPDFPages else { return nil }
        }
        return pages.sorted()
    }

    static func citations(_ text: String, pages: [Self]) -> (text: String, sources: [Self]) {
        guard !pages.isEmpty else { return (text, []) }
        var result = ""
        var cursor = text.startIndex
        var cited = Set<Int>()
        for match in text.matches(of: #/\[p\.\s*(\d+)\]/#) {
            result += text[cursor..<match.range.lowerBound]
            cursor = match.range.upperBound
            if let n = Int(match.1), pages.contains(where: { $0.number == n }) {
                cited.insert(n)
                result += match.0
            }
        }
        result += text[cursor...]
        return (result, pages.filter { cited.contains($0.number) })
    }
}

struct StudyPDF: Identifiable {
    let url: URL
    var id: URL { url }

    func pageCount() async throws -> Int {
        try await Task.detached(priority: .userInitiated) {
            guard url.isFileURL else { throw ContextCaptureError.unsupportedFile }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            if let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > ContextTextExtractor.maximumFileBytes {
                throw ContextCaptureError.fileTooLarge
            }
            guard let document = PDFDocument(url: url), !document.isLocked, document.pageCount > 0
            else { throw ContextCaptureError.noReadableText }
            return document.pageCount
        }.value
    }
}

struct StudyPagePicker: View {
    @Environment(\.dismiss) private var dismiss
    let pdf: StudyPDF
    let load: ([Int]) -> Void
    @State private var total = 0
    @State private var input = ""
    @State private var error: String?

    var body: some View {
        let pages = StudyPage.selection(input, total: total)
        VStack(alignment: .leading, spacing: 12) {
            Text("Choose PDF pages").font(.system(size: 19, weight: .bold, design: .rounded))
            Text(verbatim: pdf.url.lastPathComponent).lineLimit(1).truncationMode(.middle)
            if let error { Text(error).foregroundStyle(.red) }
            else if total == 0 { ProgressView().controlSize(.small) }
            else {
                TextField("1, 3–6", text: $input).textFieldStyle(.roundedBorder).accessibilityLabel("Pages")
                Text("Pages 1–\(total) · Choose up to 12, for example 1, 3–6.").font(.callout)
                    .foregroundStyle(pages == nil ? Color.red : CaelvyrTheme.secondaryInk)
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Preview text") {
                    if let pages { dismiss(); load(pages) }
                }.disabled(pages == nil).keyboardShortcut(.defaultAction)
            }
        }.padding(22).frame(width: 375).caelvyrPanel()
        .task {
            do {
                total = try await pdf.pageCount()
                input = total == 1 ? "1" : "1–\(min(total, ContextTextExtractor.maximumPDFPages))"
            } catch { self.error = error.localizedDescription }
        }
    }
}

struct StudyExplanation: View {
    let text: String
    let pages: [StudyPage]
    @State private var source: StudyPage?

    var body: some View {
        let answer = StudyPage.citations(text, pages: pages)
        VStack(alignment: .leading, spacing: 7) {
            Text(verbatim: answer.text).lineSpacing(3).frame(maxWidth: .infinity, alignment: .leading)
            if !answer.sources.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(answer.sources) { page in
                            Button { source = page } label: {
                                Label("Page \(page.number)", systemImage: "doc.text").font(.caption.bold())
                            }.buttonStyle(LavenderButtonStyle())
                        }
                    }
                }.fixedSize(horizontal: false, vertical: true)
            }
        }.popover(item: $source) { page in
            ScrollView {
                Text(verbatim: page.section).lineSpacing(3).textSelection(.enabled).padding()
            }.frame(width: 340, height: 260)
        }
    }
}
