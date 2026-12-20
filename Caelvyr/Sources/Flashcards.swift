import Foundation
import Combine

// Only plain question/answer text crosses the provider boundary. Identifiers,
// due dates and review history always come from the local app.
struct CardText: Codable, Equatable {
    var question: String
    var answer: String

    var trimmed: Self {
        Self(question: question.trimmingCharacters(in: .whitespacesAndNewlines),
             answer: answer.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    var isValid: Bool {
        !trimmed.question.isEmpty && !trimmed.answer.isEmpty &&
        question.count <= 300 && answer.count <= 800 &&
        question.utf8.count <= 1200 && answer.utf8.count <= 3200
    }

    var key: String {
        // Capitalization can change the meaning of a unit, variable or formula.
        question.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func parse(_ response: String) -> [Self] {
        guard response.utf8.count <= 32_768,
              let begin = response.firstIndex(of: "["), let end = response.lastIndex(of: "]"),
              begin < end, let drafts = try? JSONDecoder().decode([Self].self, from: Data(response[begin...end].utf8))
        else { return [] }
        var seen = Set<String>()
        var cards: [Self] = []
        for draft in drafts {
            let card = draft.trimmed
            guard card.isValid, seen.insert(card.key).inserted else { continue }
            cards.append(card)
            if cards.count == 5 { break }
        }
        return cards
    }
}

struct Flashcard: Codable, Identifiable, Equatable {
    let id: UUID
    var text: CardText
    var due: Date
    var intervalDays = 0
    var subjectID: UUID? = nil

    enum Rating: String, CaseIterable {
        case again = "Again", hard = "Hard", good = "Good", easy = "Easy"
    }

    func days(after rating: Rating) -> Int {
        switch rating {
        case .again: return 0
        case .hard: return max(1, intervalDays / 2)
        case .good: return min(365, max(2, intervalDays * 2))
        case .easy: return min(365, max(4, intervalDays * 3))
        }
    }

    func delayLabel(_ rating: Rating) -> String {
        let days = days(after: rating)
        return days == 0 ? "10 min" : days == 1 ? "1 day" : "\(days) days"
    }

    mutating func rate(_ rating: Rating, at date: Date) {
        intervalDays = days(after: rating)
        due = intervalDays == 0 ? date.addingTimeInterval(600) :
            Calendar.current.date(byAdding: .day, value: intervalDays, to: date) ?? date.addingTimeInterval(86400)
    }
}

@MainActor
final class FlashcardStore: ObservableObject {
    static let shared = FlashcardStore(file: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Caelvyr/Flashcards-v1.json"))

    @Published private(set) var cards: [Flashcard] = [] {
        didSet { updateCopyNumbers() }
    }
    private var copyNumbers: [UUID: Int] = [:]

    // Keep both answers and both schedules when a removed deck collides with
    // unfiled cards. Derive labels without rewriting the original questions.
    private func updateCopyNumbers() {
        copyNumbers.removeAll(keepingCapacity: true)
        let groups = Dictionary(grouping: cards.filter { $0.subjectID == nil }, by: { $0.text.key })
        for group in groups.values where group.count > 1 {
            // Review dates change, so number the copies in stable ID order.
            for (i, card) in group.sorted(by: { $0.id.uuidString < $1.id.uuidString }).enumerated() {
                copyNumbers[card.id] = i + 1
            }
        }
    }

    func displayQuestion(_ card: Flashcard) -> String {
        guard let number = copyNumbers[card.id] else { return card.text.question }
        return "Copy \(number) · " + card.text.question
    }

    private let file: URL
    private(set) var loadFailed = false

    enum Failure: LocalizedError {
        case invalid, duplicate, unavailable, write, missing

        var errorDescription: String? {
            switch self {
            case .invalid: return "Use a question of 1–300 characters and an answer of 1–800."
            case .duplicate: return "That question is already in your cards."
            case .unavailable: return "Couldn’t read your cards. The saved file was left untouched."
            case .write: return "Couldn’t save on this Mac. Check available storage and try again."
            case .missing: return "This card has changed. Reopen it and try again."
            }
        }
    }

    init(file: URL) {
        self.file = file
        do {
            let stored = try JSONDecoder().decode([Flashcard].self, from: Data(contentsOf: file))
            guard stored.allSatisfy({ $0.text.isValid && (0...365).contains($0.intervalDays) }),
                  Set(stored.map(\.id)).count == stored.count else { throw Failure.unavailable }
            cards = stored.sorted { $0.due < $1.due }
            updateCopyNumbers()
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            // First use. Opening the viewer alone does not create a file.
        } catch { loadFailed = true }
    }

    func dueCount(at now: Date) -> Int {
        cards.prefix(while: { $0.due <= now }).count
    }

    @discardableResult
    func add(_ drafts: [CardText], at now: Date = Date(), subjectID: UUID? = nil) throws -> Int {
        var questions = Set(cards.filter { $0.subjectID == subjectID }.map { $0.text.key })
        var added: [Flashcard] = []
        for draft in drafts.map(\.trimmed) {
            guard draft.isValid else { throw Failure.invalid }
            if questions.insert(draft.key).inserted {
                added.append(Flashcard(id: UUID(), text: draft, due: now, subjectID: subjectID))
            }
        }
        guard !added.isEmpty else { return 0 }
        try save(cards + added)
        return added.count
    }

    func rate(_ card: Flashcard, _ rating: Flashcard.Rating, at now: Date = Date()) throws {
        guard let index = cards.firstIndex(of: card), card.due <= now else { throw Failure.missing }
        var updated = cards
        updated[index].rate(rating, at: now)
        try save(updated)
    }

    func edit(_ card: Flashcard, text: CardText) throws {
        guard let index = cards.firstIndex(of: card) else { throw Failure.missing }
        guard text.trimmed.isValid else { throw Failure.invalid }
        // An existing collision must not prevent correcting either answer.
        if text.key != card.text.key && cards.contains(where: {
            $0.id != card.id && $0.subjectID == card.subjectID && $0.text.key == text.key
        }) { throw Failure.duplicate }
        var updated = cards
        updated[index].text = text.trimmed
        try save(updated)
    }

    func move(_ card: Flashcard, to id: UUID?) throws {
        guard let index = cards.firstIndex(of: card) else { throw Failure.missing }
        guard !cards.contains(where: { $0.id != card.id && $0.subjectID == id && $0.text.key == card.text.key })
        else { throw Failure.duplicate }
        var updated = cards
        updated[index].subjectID = id
        try save(updated)
    }

    func unfile(subjectID: UUID) throws {
        guard !loadFailed else { throw Failure.unavailable }
        guard cards.contains(where: { $0.subjectID == subjectID }) else { return }
        var updated = cards
        for index in updated.indices where updated[index].subjectID == subjectID { updated[index].subjectID = nil }
        try save(updated)
    }

    func remove(_ card: Flashcard) throws {
        guard cards.contains(card) else { throw Failure.missing }
        try save(cards.filter { $0.id != card.id })
    }

    private func save(_ updated: [Flashcard]) throws {
        guard !loadFailed else { throw Failure.unavailable }
        let sorted = updated.sorted { $0.due < $1.due }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(sorted).write(to: file, options: .atomic)
            cards = sorted
        } catch { throw Failure.write }
    }
}
