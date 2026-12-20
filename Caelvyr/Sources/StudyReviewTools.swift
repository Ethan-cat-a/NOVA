import SwiftUI

struct MistakeNotebook: View {
    @ObservedObject var session: StudySession
    let library: StudyLibrary
    let subject: StudySubject

    var body: some View {
        DisclosureGroup {
            ForEach(subject.notebook) { mistake in
                let item = mistake.item
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(verbatim: item.topic).font(.caption.bold())
                        Spacer()
                        Button("Remove") {
                            do { try library.forget(mistake, for: subject.id) }
                            catch { session.problem = error.localizedDescription }
                        }.buttonStyle(.plain).font(.caption).foregroundStyle(.secondary)
                    }
                    Text(verbatim: item.question).fontWeight(.medium)
                    if let picked = mistake.picked {
                        Text(verbatim: "You chose “\(item.options[picked])”").foregroundStyle(.secondary)
                    } else { Text("Unanswered").foregroundStyle(.secondary) }
                    Text(verbatim: "Answer · " + item.options[item.correct]).foregroundStyle(CaelvyrTheme.deepViolet)
                    Text(verbatim: item.explanation)
                }.textSelection(.enabled).padding(12).caelvyrCard(radius: 12)
            }
        } label: {
            HStack {
                Text("Mistake Notebook · \(subject.notebook.count)").font(.headline)
                Spacer()
                Button("Smart Retest") { session.prepareRetest(subject) }
                    .buttonStyle(LavenderButtonStyle())
                    .help("Replace the input with recent mistakes. Review it before creating a new exam.")
            }
        }
    }
}

struct DailyReview: View {
    @Environment(\.dismiss) private var dismiss
    let prompts: [DailyPrompt]
    let subjectID: UUID
    let library: StudyLibrary
    let cards: FlashcardStore
    @State private var index = 0
    @State private var revealed = false
    @State private var choice: Int?
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Daily Review").font(.system(size: 20, weight: .bold, design: .rounded))
                Spacer()
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            ProgressView(value: Double(index), total: Double(max(prompts.count, 1)))
            if index < prompts.count {
                Text("\(index + 1) of \(prompts.count)").font(.callout).foregroundStyle(.secondary)
                ScrollView {
                    switch prompts[index] {
                    case .card(let card): flashcard(card)
                    case .retry(let item): retry(item)
                    }
                }.id(index)
                if let problem { Text(problem).foregroundStyle(.red) }
            } else {
                Spacer()
                Label("Review complete", systemImage: "checkmark.circle.fill").font(.title2.bold())
                    .foregroundStyle(CaelvyrTheme.deepViolet).frame(maxWidth: .infinity)
                Spacer()
                StudyPrimary(title: "Done", icon: "checkmark") { dismiss() }.frame(maxWidth: .infinity)
            }
        }.padding(22).frame(width: 410, height: 430).caelvyrPanel()
    }

    private func advance() {
        problem = nil
        choice = nil
        revealed = false
        index += 1
    }

    private func flashcard(_ card: Flashcard) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(verbatim: card.text.question).font(.title3.bold())
            if revealed {
                Text(verbatim: card.text.answer).lineSpacing(3).textSelection(.enabled)
                HStack {
                    ForEach(Flashcard.Rating.allCases, id: \.self) { rating in
                        Button(rating.rawValue) {
                            do {
                                try cards.rate(card, rating)
                                advance()
                                try library.noteActivity(for: subjectID)
                            }
                            catch { problem = error.localizedDescription }
                        }.help(card.delayLabel(rating))
                    }
                }
            } else {
                StudyPrimary(title: "Show answer", icon: "eye") { revealed = true }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func retry(_ item: StudyQuestion) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: item.question).font(.title3.bold())
            if let choice {
                Text(choice == item.correct ? "Correct" : "Keep practicing").font(.headline)
                    .foregroundStyle(CaelvyrTheme.deepViolet)
                Text(verbatim: "Answer · " + item.options[item.correct]).fontWeight(.medium)
                Text(verbatim: item.explanation).lineSpacing(3).textSelection(.enabled)
                StudyPrimary(title: index + 1 == prompts.count ? "Finish" : "Next", icon: "arrow.right") { advance() }
            } else {
                ForEach(item.options.indices, id: \.self) { option in
                    Button {
                        var attempt = StudyExam(questions: [item])
                        attempt.choose(option, for: 0)
                        do {
                            try library.record(attempt, for: subjectID)
                            choice = option
                            problem = nil
                        } catch { problem = error.localizedDescription }
                    } label: {
                        Text(verbatim: item.options[option]).multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(11).caelvyrCard(radius: 12).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }
        }.padding(1).frame(maxWidth: .infinity, alignment: .leading)
    }
}
