import SwiftUI

struct StudyLessonView: View {
    @ObservedObject var session: StudySession
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(session.lessonType.rawValue, systemImage: "lightbulb").font(.headline)
                Spacer()
                Text(verbatim: session.destination + (session.includeImage ? " · Includes image" : ""))
                    .font(.caption).lineLimit(1).truncationMode(.middle).help(session.destination)
                    .foregroundStyle(CaelvyrTheme.secondaryInk)
            }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        Text(verbatim: session.material.text.isEmpty ? session.material.label : session.material.text)
                            .lineLimit(3).font(.callout).foregroundStyle(.secondary)
                        ForEach(session.dialogue.indices, id: \.self) { i in
                            let turn = session.dialogue[i]
                            if turn.role == "user" {
                                Text(verbatim: turn.content).padding(12).caelvyrPill()
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                            } else {
                                StudyExplanation(text: turn.content, pages: session.material.sources)
                                    .padding(14).caelvyrCard()
                            }
                        }
                        if session.busy {
                            StudyStream(buffer: session.output).id("writing")
                        }
                        Color.clear.frame(height: 1).id("last")
                    }.textSelection(.enabled).padding(.horizontal, 1)
                }
                .onChange(of: session.busy) { writing in
                    if writing { proxy.scrollTo("last", anchor: .bottom) }
                    else if let i = session.dialogue.indices.last { proxy.scrollTo(i, anchor: .top) }
                }
            }
            if session.busy {
                Button("Stop") { session.cancel() }.buttonStyle(LavenderButtonStyle())
            } else {
                HStack {
                    if session.lessonType == .tutor {
                        Button("Give me a hint") { session.ask("Give me a hint without giving away the answer.") }
                        Button("Show solution") { session.ask("Please show the full solution with a short explanation.") }
                    }
                    Spacer()
                    Button("Practice this") {
                        session.restart()
                        session.tab = .practice
                    }.help("Prepare an exam from the original material")
                }.buttonStyle(LavenderButtonStyle())
            }
            HStack {
                TextField("Your answer or follow-up…", text: $session.draft, axis: .vertical)
                    .lineLimit(1...4).textFieldStyle(.plain).padding(12).caelvyrCard(radius: 14)
                    .onSubmit { session.ask(session.draft) }
                Button { session.ask(session.draft) } label: {
                    Image(systemName: "arrow.up").font(.headline).frame(width: 34, height: 34)
                }.buttonStyle(SendActionStyle(shape: Circle()))
                    .disabled(session.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || session.draft.count > 2000)
                    .accessibilityLabel("Send answer")
            }.disabled(session.busy)
            if session.draft.count > 2000 { Text("Use up to 2,000 characters.").font(.caption).foregroundStyle(.red) }
        }
    }
}

private struct StudyStream: View {
    @ObservedObject var buffer: NovaResponseStreamBuffer
    var body: some View {
        if buffer.text.isEmpty {
            HStack { VioletThinkingDots(); Text("Thinking…").foregroundStyle(.secondary) }
        } else {
            Text(verbatim: buffer.text).lineSpacing(4).frame(maxWidth: .infinity, alignment: .leading)
                .padding(14).caelvyrCard()
        }
    }
}

struct StudyExamView: View {
    @ObservedObject var session: StudySession
    let library: StudyLibrary
    let cards: FlashcardStore
    let subject: StudySubject
    let exam: StudyExam
    @State private var saved: Int?

    var body: some View {
        if session.graded { summary } else { question }
    }

    private var question: some View {
        let index = session.index
        let item = exam.questions[index]
        let last = index + 1 == exam.questions.count
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Question \(index + 1) of \(exam.questions.count)").font(.headline)
                Spacer()
                Text("\(exam.answers.count) answered").font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
            }
            ProgressView(value: Double(exam.answers.count), total: Double(exam.questions.count))
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(verbatim: item.question).font(.system(size: 19, weight: .semibold, design: .rounded))
                        .lineSpacing(3).padding(.bottom, 6).textSelection(.enabled)
                    ForEach(item.options.indices, id: \.self) { option in
                        let selected = exam.answers[index] == option
                        Button { session.choose(option) } label: {
                            HStack(spacing: 12) {
                                Text(["A", "B", "C", "D"][option]).font(.body.bold())
                                    .frame(width: 30, height: 30)
                                    .foregroundStyle(selected ? Color.white : CaelvyrTheme.deepViolet)
                                    .background(selected ? CaelvyrTheme.violet : CaelvyrTheme.lavender, in: Circle())
                                Text(verbatim: item.options[option]).multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                                if selected { Image(systemName: "checkmark").foregroundStyle(CaelvyrTheme.violet) }
                            }
                            .padding(12).caelvyrCard(radius: 15, highlighted: selected)
                            .contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }.padding(1)
            }.id(index)
            HStack {
                Button("Previous") { session.index -= 1 }.buttonStyle(LavenderButtonStyle()).disabled(index == 0)
                Spacer()
                StudyPrimary(title: last ? "Mark exam" : "Next", icon: last ? "checkmark.circle" : "arrow.right") {
                    if last { session.grade(in: library, subjectID: subject.id) }
                    else { session.index += 1 }
                }.disabled(exam.answers[index] == nil)
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 15) {
                ZStack {
                    Circle().stroke(CaelvyrTheme.lavender, lineWidth: 6)
                    Circle().trim(from: 0, to: CGFloat(exam.score) / CGFloat(exam.questions.count))
                        .stroke(CaelvyrTheme.violet, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(exam.score)/\(exam.questions.count)").font(.headline)
                }.frame(width: 66, height: 66)
                VStack(alignment: .leading, spacing: 4) {
                    Text(exam.score == exam.questions.count ? "All correct" : "Review your answers")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Text("Marked on this Mac with an AI-generated key. Check important details against your source.")
                        .font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
                }
            }.padding(.horizontal, 5)
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(exam.questions.indices, id: \.self) { i in
                        let item = exam.questions[i]
                        VStack(alignment: .leading, spacing: 7) {
                            Label(item.topic, systemImage: exam.correct(i) ? "checkmark.circle.fill" : "arrow.counterclockwise.circle")
                                .font(.caption.bold()).foregroundStyle(exam.correct(i) ? .green : CaelvyrTheme.deepViolet)
                            Text(verbatim: item.question).font(.body.weight(.semibold))
                            if !exam.correct(i), let picked = exam.answers[i] {
                                Text(verbatim: "You chose “" + item.options[picked] + "”").foregroundStyle(.secondary)
                            }
                            Text(verbatim: "Answer · " + item.options[item.correct]).foregroundStyle(CaelvyrTheme.deepViolet)
                            StudyExplanation(text: item.explanation, pages: session.material.sources)
                        }
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(14).caelvyrCard(radius: 15)
                    }
                }
            }
            HStack {
                if exam.score < exam.questions.count {
                    if let saved {
                        Text(saved == 0 ? "Already in this deck" : "Saved \(saved) to this deck").font(.callout)
                    } else {
                        Button("Save missed as cards") {
                            let missed = exam.questions.indices.filter { !exam.correct($0) }.map { exam.questions[$0].card }
                            do { saved = try cards.add(missed, subjectID: subject.id) }
                            catch { session.problem = error.localizedDescription }
                        }.buttonStyle(LavenderButtonStyle())
                    }
                }
                Spacer()
                StudyPrimary(title: "Review", icon: "rectangle.stack") { session.restart(); session.tab = .review }
            }
        }
    }
}

struct StudyReview: View {
    @ObservedObject var session: StudySession
    let library: StudyLibrary
    @ObservedObject var cards: FlashcardStore
    let subject: StudySubject
    private enum Sheet: Identifiable {
        case deck, daily([DailyPrompt])
        var id: String { if case .deck = self { return "deck" }; return "daily" }
    }
    @State private var sheet: Sheet?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { clock in
            let deck = cards.cards.filter { $0.subjectID == subject.id }
            let due = deck.prefix { $0.due <= clock.date }.count
            let prompts = DailyPrompt.plan(subject, cards: deck, now: clock.date)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            if prompts.isEmpty {
                                Text("\(due) due now").font(.title3.bold())
                                Text("\(deck.count) cards · \(subject.name)").font(.callout)
                                if let next = deck.first(where: { $0.due > clock.date }) {
                                    Text("Next · \(next.due.formatted(date: .abbreviated, time: .shortened))").font(.caption)
                                }
                            } else {
                                Text("Daily Review").font(.system(size: 20, weight: .bold, design: .rounded))
                                Text("\(prompts.count) \(prompts.count == 1 ? "question" : "questions") · ~\(prompts.count) min").font(.callout)
                            }
                        }.foregroundStyle(CaelvyrTheme.deepViolet)
                        Spacer()
                        if prompts.isEmpty {
                            StudyPrimary(title: "Open deck", icon: "rectangle.stack") { sheet = .deck }
                        } else {
                            StudyPrimary(title: "Start", icon: "play.fill") { sheet = .daily(prompts) }
                        }
                    }.padding(16).caelvyrCard()
                    if !prompts.isEmpty && !deck.isEmpty {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(due) due · \(deck.count) cards").font(.callout)
                                if let next = deck.first(where: { $0.due > clock.date }) {
                                    Text("Next · \(next.due.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button("Open deck") { sheet = .deck }.buttonStyle(LavenderButtonStyle())
                        }
                    }
                    if !subject.notebook.isEmpty {
                        MistakeNotebook(session: session, library: library, subject: subject)
                    }
                    if deck.isEmpty && subject.marks.isEmpty {
                        Text("Save missed questions after an exam, or select text and choose Make flashcards. Pick this subject before saving.")
                            .font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
                    }
                    if subject.marks.isEmpty && deck.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "chart.bar").font(.title).foregroundStyle(CaelvyrTheme.violet)
                            Text("See where to focus").font(.headline)
                            Text("Finish a practice exam to see topics to revisit.").foregroundStyle(.secondary)
                            Button("Practice now") { session.tab = .practice }.buttonStyle(LavenderButtonStyle())
                        }.frame(maxWidth: .infinity).padding(.vertical, 24)
                    } else if !subject.marks.isEmpty {
                        progress
                    }
                }.padding(1)
            }
        }
        .sheet(item: $sheet) { route in
            switch route {
            case .deck: FlashcardReview(store: cards, subject: subject)
            case .daily(let prompts):
                DailyReview(prompts: prompts, subjectID: subject.id, library: library, cards: cards)
            }
        }
    }

    private var progress: some View {
        let recent = subject.marks.suffix(10)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent answers").font(.headline)
                Spacer()
                Text("\(recent.filter(\.correct).count) of \(recent.count) correct").font(.callout)
            }
            HStack(spacing: 4) {
                ForEach(Array(recent.enumerated()), id: \.offset) { _, mark in
                    Capsule().fill(mark.correct ? CaelvyrTheme.violet : CaelvyrTheme.lavender)
                        .frame(height: 8)
                }
            }.accessibilityHidden(true)
            Text("Difficulty adjusts after three answers using up to ten recent marks.").font(.caption).foregroundStyle(.secondary)
            Text("Topics to revisit").font(.headline).padding(.top, 4)
            if subject.weakTopics.isEmpty { Text("No missed questions in your last 30 answers.").foregroundStyle(.secondary) }
            ForEach(subject.weakTopics) { topic in
                HStack {
                    VStack(alignment: .leading) {
                        Text(verbatim: topic.name).font(.body.weight(.medium))
                        Text("\(topic.correct) of \(topic.total) correct").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Practice") {
                        session.replace(StudyMaterial(text: topic.name, label: "Topic to revisit"))
                        session.tab = .practice
                    }.buttonStyle(LavenderButtonStyle()).help("Replace the input with this topic. Review it before creating an exam.")
                }.padding(12).caelvyrCard(radius: 12)
            }
        }
    }
}
