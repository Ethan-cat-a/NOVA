import SwiftUI

extension StudyActivity {
    var startTitle: String {
        switch self {
        case .tutor: return "Start tutoring"
        case .explain: return "Explain"
        case .teachBack: return "Start teach-back"
        case .exam: return "Create exam"
        }
    }

    var hint: String {
        switch self {
        case .tutor: return "One question at a time."
        case .explain: return "Steps and an example."
        case .teachBack: return "Teach it and get feedback."
        case .exam: return "Practice questions."
        }
    }
}

// Refresh just the clock. The deadline also gates answers if the window is asleep.
struct StudyClock: View {
    let deadline: Date
    let finish: () -> Void
    @State private var now = Date()

    var body: some View {
        let seconds = max(0, Int(ceil(deadline.timeIntervalSince(now))))
        Label(String(format: "%d:%02d", seconds / 60, seconds % 60), systemImage: "timer")
            .font(.headline.monospacedDigit())
            .foregroundStyle(seconds <= 60 ? Color.red : CaelvyrTheme.deepViolet)
            .accessibilityLabel("\(seconds / 60) minutes, \(seconds % 60) seconds left")
            .task(id: deadline) {
                while !Task.isCancelled {
                    now = Date()
                    if now >= deadline { finish(); return }
                    do { try await Task.sleep(nanoseconds: 500_000_000) }
                    catch { return }
                }
            }
    }
}

struct StudyPlanRow: View {
    let subject: StudySubject
    let now: Date
    let edit: () -> Void

    var body: some View {
        let plan = subject.examDate.map { StudyPlan(subject: subject, exam: $0, now: now) }
        let streak = subject.streak?.length(at: now) ?? 0
        HStack(spacing: 10) {
            Button(action: edit) {
                HStack(spacing: 7) {
                    Image(systemName: "calendar")
                    Text(plan?.countdown ?? "Set exam date").fontWeight(.semibold)
                    Image(systemName: "chevron.right").font(.caption2.bold())
                }.foregroundStyle(CaelvyrTheme.deepViolet).contentShape(Rectangle())
            }.buttonStyle(.plain).help("Set an exam date or open your study plan")
            Spacer()
            if streak > 0 {
                Label("\(streak)-day streak", systemImage: "flame.fill")
                    .font(.callout.weight(.medium)).foregroundStyle(CaelvyrTheme.deepViolet)
                    .help("Study this subject on consecutive days to keep your streak.")
            }
        }
    }
}

struct StudyPlanEditor: View {
    let library: StudyLibrary
    let subject: StudySubject
    @Environment(\.dismiss) private var dismiss
    @State private var date: Date
    @State private var problem: String?

    init(library: StudyLibrary, subject: StudySubject) {
        self.library = library
        self.subject = subject
        let today = Calendar.current.startOfDay(for: .now)
        let proposed = Calendar.current.date(byAdding: .day, value: 7, to: today) ?? today
        _date = State(initialValue: max(today, subject.examDate ?? proposed))
    }

    var body: some View {
        let today = Calendar.current.startOfDay(for: .now)
        let plan = StudyPlan(subject: subject, exam: date, now: today)
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Exam plan").font(.system(size: 21, weight: .bold, design: .rounded))
                Spacer()
                Text(verbatim: subject.name).lineLimit(1).foregroundStyle(.secondary)
            }
            HStack {
                DatePicker("Exam date", selection: $date, in: today..., displayedComponents: .date)
                    .datePickerStyle(.field).fixedSize()
                Spacer()
                Text(plan.countdown).font(.callout.bold()).foregroundStyle(CaelvyrTheme.deepViolet)
            }
            Text("Your next seven days adapt to your recent practice.")
                .font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk).fixedSize(horizontal: false, vertical: true)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(plan.days) { day in
                        let current = day.date == today
                        HStack(alignment: .top, spacing: 12) {
                            Text(current ? "Today" : day.date.formatted(.dateTime.month(.abbreviated).day()))
                                .font(.callout.weight(.semibold)).foregroundStyle(CaelvyrTheme.deepViolet)
                                .frame(width: 60, alignment: .leading)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(day.task).font(.headline)
                                Text(verbatim: day.detail).font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10).caelvyrCard(radius: 12, highlighted: current)
                    }
                }.padding(1)
            }
            if let problem { Text(problem).font(.caption).foregroundStyle(.red) }
            HStack {
                if subject.examDate != nil {
                    Button("Clear date") { save(nil) }.buttonStyle(.plain).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save plan") { save(date) }.keyboardShortcut(.defaultAction)
            }
        }.padding(20).frame(width: 418, height: 438).caelvyrPanel()
    }

    private func save(_ date: Date?) {
        do { try library.schedule(date, for: subject.id); dismiss() }
        catch { problem = error.localizedDescription }
    }
}

struct StudyAccuracyBar: View {
    let correct: Int
    let total: Int

    var body: some View {
        GeometryReader { bounds in
            Capsule().fill(CaelvyrTheme.lavender)
                .overlay(alignment: .leading) {
                    Capsule().fill(CaelvyrTheme.violet)
                        .frame(width: bounds.size.width * CGFloat(correct) / CGFloat(max(total, 1)))
                }
        }.frame(height: 7).accessibilityHidden(true)
    }
}

struct StudyMasteryView: View {
    let subject: StudySubject
    let session: StudySession

    var body: some View {
        let recent = subject.marks.suffix(30)
        let correct = recent.filter(\.correct).count
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Exam readiness").font(.headline)
                Spacer()
                if let value = subject.readiness {
                    Text("\(value)%").font(.headline.monospacedDigit()).foregroundStyle(CaelvyrTheme.deepViolet)
                }
            }
            if subject.readiness != nil {
                StudyAccuracyBar(correct: correct, total: recent.count)
                Text("\(correct) of \(recent.count) recent answers correct · Practice accuracy only")
                    .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
            } else {
                Text("\(recent.count) of 5 answers recorded · Answer five to see recent accuracy.")
                    .font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
            }
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Based on your last 30 answers. Mastered means at least 80% correct in three or more attempts.")
                        .font(.caption).foregroundStyle(.secondary)
                    ForEach(subject.mastery) { topic in
                        HStack {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(verbatim: topic.name).fontWeight(.medium)
                                Text("\(topic.status) · \(topic.correct) of \(topic.total) correct")
                                    .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
                                StudyAccuracyBar(correct: topic.correct, total: topic.total)
                            }
                            Spacer()
                            Button("Practice") {
                                session.replace(StudyMaterial(text: topic.name, label: "Mastery map"))
                                session.tab = .practice
                            }.buttonStyle(LavenderButtonStyle()).help("Replace the practice input with this topic")
                        }.padding(12).caelvyrCard(radius: 12)
                    }
                }.padding(.top, 6)
            } label: {
                Text("Mastery map · \(subject.mastery.count) \(subject.mastery.count == 1 ? "topic" : "topics")")
                    .font(.headline)
            }
        }
    }
}
