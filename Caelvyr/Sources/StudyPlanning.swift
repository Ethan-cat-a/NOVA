import Foundation

struct StudyStreak: Codable, Equatable {
    let lastDay: Date
    let days: Int

    func length(at date: Date, calendar: Calendar = .current) -> Int {
        let distance = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastDay),
                                               to: calendar.startOfDay(for: date)).day
        return distance == 0 || distance == 1 ? days : 0
    }
}

extension StudySubject {
    mutating func study(at now: Date, calendar: Calendar = .current) {
        let day = calendar.startOfDay(for: now)
        if let streak, day <= streak.lastDay { return }
        let previous = streak?.length(at: day, calendar: calendar) ?? 0
        streak = StudyStreak(lastDay: day, days: min(previous, 999_999) + 1)
    }

    // An observed accuracy, never a prediction of a passing grade.
    var readiness: Int? {
        let recent = marks.suffix(30)
        guard recent.count >= 5 else { return nil }
        return Int((100 * Double(recent.filter(\.correct).count) / Double(recent.count)).rounded())
    }
}

extension StudySubject.Topic {
    var status: String {
        if total < 3 { return "Keep testing" }
        if correct * 5 >= total * 4 { return "Mastered" }
        return correct * 5 >= total * 3 ? "Building" : "Revisit"
    }
}

struct StudyPlan {
    struct Day: Identifiable {
        let date: Date
        let task: String
        let detail: String
        var id: Date { date }
    }

    let remaining: Int
    let days: [Day]
    var countdown: String {
        switch remaining {
        case ..<0: return "Exam date passed"
        case 0: return "Exam today"
        case 1: return "Exam tomorrow"
        default: return "\(remaining) days to exam"
        }
    }

    init(subject: StudySubject, exam: Date, now: Date, calendar: Calendar = .current) {
        let start = calendar.startOfDay(for: now)
        let end = calendar.startOfDay(for: exam)
        let distance = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        remaining = distance
        let topics = subject.mastery
        let focus = topics.first?.name ?? subject.name
        // Anchor rotation to the exam day so tomorrow's plan survives a midnight rollover.
        days = (0..<max(0, min(7, distance + 1))).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let left = distance - offset
            let topic = topics.isEmpty ? subject.name : topics[((left - 1) / 3) % topics.count].name
            let task: String
            let detail: String
            switch left {
            case 0:
                task = "Light review"
                detail = "Recall three key ideas from \(focus)."
            case 1:
                task = "Final check"
                detail = subject.notebook.isEmpty ? "Explain \(focus) without looking at your notes." :
                    "Revisit the \(subject.notebook.count) remaining \(subject.notebook.count == 1 ? "mistake" : "mistakes") in your notebook."
            case 2:
                task = "Mock exam"
                detail = "Try five questions in 10 minutes on \(focus)."
            case _ where left.isMultiple(of: 3):
                task = "Teach Me Back"
                detail = "Teach \(topic) using an example of your own."
            case _ where left % 3 == 1 && !subject.notebook.isEmpty:
                task = "Smart Retest"
                detail = "Try new questions based on recent mistakes."
            case _ where left % 3 == 1:
                task = "Worked example"
                detail = "Use Explain for \(topic), then try the example from memory."
            default:
                task = "Practice"
                detail = "Answer five questions on \(topic)."
            }
            return Day(date: date, task: task, detail: detail)
        }
    }
}
