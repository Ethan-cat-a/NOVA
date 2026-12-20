import Foundation

struct StudyMistake: Codable, Equatable, Identifiable {
    let item: StudyQuestion
    let picked: Int?
    var id: String { item.card.key }
    var valid: Bool { item.valid && (picked.map { item.options.indices.contains($0) && $0 != item.correct } ?? true) }
}

extension StudyQuestion {
    var valid: Bool {
        (1...60).contains(topic.count) && options.count == 4 && options.indices.contains(correct) &&
        options.allSatisfy { (1...240).contains($0.count) } && Set(options).count == 4 &&
        !explanation.isEmpty && card.isValid
    }
}

struct StudyCheckpoint: Codable {
    let subjectID: UUID
    let provider: AIProviderConfiguration
    let material: StudyMaterial
    let lessonType: StudyActivity
    let context: [NovaAPIMessage]
    let dialogue: [NovaAPIMessage]
    let draft: String
    let exam: StudyExam?
    let index: Int
    let includeNotes: Bool
    let includeImage: Bool

    var valid: Bool {
        guard material.text.count <= ContextTextExtractor.maximumCharacters,
              lessonType != .exam, !includeImage || (material.image != nil && provider.provider != .caelvyrCloud)
        else { return false }
        if let exam {
            return exam.timedOut != true && context.isEmpty && dialogue.isEmpty && (1...10).contains(exam.questions.count) &&
                exam.questions.allSatisfy(\.valid) && exam.questions.indices.contains(index) &&
                exam.answers.allSatisfy { exam.questions.indices.contains($0.key) && (0..<4).contains($0.value) } &&
                (0..<index).allSatisfy { exam.answers[$0] != nil }
        }
        return context.map(\.role) == ["assistant", "user"] && dialogue.count % 2 == 1 &&
            dialogue.enumerated().allSatisfy { $0.element.role == ($0.offset.isMultiple(of: 2) ? "assistant" : "user") }
    }
}

// Keep one explicitly saved session outside preferences. No access token or API key.
struct StudySaveFile {
    let url: URL
    static let local = StudySaveFile(url: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Caelvyr/Study-session.json"))

    func read() -> StudyCheckpoint? {
        guard let data = try? Data(contentsOf: url),
              let saved = try? JSONDecoder().decode(StudyCheckpoint.self, from: data),
              saved.valid else { return nil }
        return saved
    }

    func write(_ saved: StudyCheckpoint?) throws {
        let manager = FileManager.default
        guard let saved else {
            if manager.fileExists(atPath: url.path) { try manager.removeItem(at: url) }
            return
        }
        guard saved.valid else { throw StudyError.unavailable }
        let folder = url.deletingLastPathComponent()
        try manager.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let tmp = folder.appendingPathComponent(UUID().uuidString)
        defer { try? manager.removeItem(at: tmp) }
        let data = try JSONEncoder().encode(saved)
        guard manager.createFile(atPath: tmp.path, contents: data, attributes: [.posixPermissions: 0o600]),
              rename(tmp.path, url.path) == 0 else { throw CocoaError(.fileWriteUnknown) }
    }
}

enum DailyPrompt {
    case card(Flashcard)
    case retry(StudyQuestion)

    static func plan(_ subject: StudySubject, cards: [Flashcard], now: Date) -> [Self] {
        let questions = Set(subject.notebook.map(\.id))
        var due = cards.lazy.filter {
            $0.subjectID == subject.id && $0.due <= now && !questions.contains($0.text.key)
        }.makeIterator()
        var missed = subject.notebook.makeIterator()
        var seen = Set<String>()
        var prompts = [Self]()
        while prompts.count < 5 {
            let mistake = missed.next()
            let card = due.next()
            if mistake == nil && card == nil { break }
            if let mistake, seen.insert(mistake.id).inserted { prompts.append(.retry(mistake.item)) }
            if prompts.count < 5, let card, seen.insert(card.text.key).inserted { prompts.append(.card(card)) }
        }
        return prompts
    }
}
