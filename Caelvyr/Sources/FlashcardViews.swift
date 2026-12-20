import SwiftUI

struct FlashcardDraftsView: View {
    @ObservedObject var model: SelectionAnswerModel
    let store: FlashcardStore
    let onDismiss: () -> Void
    @ObservedObject private var library = StudyLibrary.shared
    @State private var deckID: UUID?
    @State private var skipped: Set<Int> = []
    @State private var saved: Int?
    @State private var error: String?

    private var chosen: [CardText] {
        model.cardDrafts.enumerated().compactMap { skipped.contains($0.offset) ? nil : $0.element }
    }

    var body: some View {
        if model.isThinking {
            StudyNotice(icon: "rectangle.stack", title: "Making flashcards…",
                        detail: "You can check each card before saving.")
        } else if let problem = model.errorMessage {
            StudyNotice(icon: "exclamationmark.circle", title: "Couldn’t make cards", detail: problem)
            Button("Try again") { model.retry() }.buttonStyle(LavenderButtonStyle())
        } else if let count = saved {
            StudyNotice(icon: "checkmark.circle.fill",
                        title: count == 0 ? "Already in your cards" : count == 1 ? "1 card saved" : "\(count) cards saved",
                        detail: (count < chosen.count ? "Skipped duplicate questions. " : "") +
                            "In Caelvyr, press ⌘K and choose Flashcards to review.")
            Button("Done", action: onDismiss).buttonStyle(LavenderButtonStyle())
        } else {
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(model.cardDrafts.indices, id: \.self) { index in
                        let draft = model.cardDrafts[index]
                        Toggle(isOn: Binding(get: { !skipped.contains(index) }, set: { keep in
                            if keep { skipped.remove(index) } else { skipped.insert(index) }
                        })) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(verbatim: draft.question).font(.system(size: 13, weight: .semibold))
                                Text(verbatim: draft.answer).font(.system(size: 12)).foregroundStyle(CaelvyrTheme.secondaryInk)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .toggleStyle(.checkbox)
                        .padding(12)
                        .caelvyrCard(radius: 14)
                        .opacity(skipped.contains(index) ? 0.6 : 1)
                    }
                }
            }
            if let error { Text(error).font(.caption).foregroundStyle(.red) }
            HStack {
                Picker("Deck", selection: $deckID) {
                    Text("Unfiled").tag(UUID?.none)
                    ForEach(library.subjects) { item in Text(verbatim: item.name).tag(Optional(item.id)) }
                }.labelsHidden().frame(maxWidth: 190).accessibilityLabel("Subject deck").disabled(library.loadFailed)
                Spacer()
                Button {
                    do { saved = try store.add(chosen, subjectID: deckID) }
                    catch { self.error = error.localizedDescription }
                } label: {
                    Text(chosen.count == 1 ? "Save 1 card" : "Save \(chosen.count) cards")
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 15).frame(height: 30)
                }
                .buttonStyle(SendActionStyle(shape: Capsule()))
                .disabled(chosen.isEmpty)
            }
        }
    }
}

private struct StudyNotice: View {
    let icon: String
    let title: String
    let detail: String
    var body: some View {
        VStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 23, weight: .medium))
                .frame(width: 52, height: 52).caelvyrPill()
                .accessibilityHidden(true)
            Text(title).font(.system(size: 18, weight: .bold, design: .rounded))
            ScrollView {
                Text(verbatim: detail).font(.system(size: 12)).lineSpacing(3)
                    .foregroundStyle(CaelvyrTheme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }.frame(maxHeight: 78)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct FlashcardReview: View {
    @ObservedObject var store: FlashcardStore
    var subject: StudySubject? = nil
    @ObservedObject private var libraryStore = StudyLibrary.shared
    private var shownCards: [Flashcard] {
        guard let subject else { return store.cards }
        return store.cards.filter { $0.subjectID == subject.id }
    }
    @Environment(\.dismiss) private var dismiss
    @State private var showingLibrary = false
    @State private var revealedID: UUID?
    @State private var editing: Flashcard?
    @State private var pendingDeletion: Flashcard?
    @State private var error: String?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { clock in
            let due = shownCards.prefix { $0.due <= clock.date }.count
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "rectangle.stack.fill").frame(width: 34, height: 34).caelvyrPill()
                    VStack(alignment: .leading, spacing: 2) {
                        Text(subject?.name ?? "Flashcards").lineLimit(1).font(.system(size: 17, weight: .bold, design: .rounded))
                        Text("\(due) due  ·  \(shownCards.count) on this Mac")
                            .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
                    }
                    Spacer()
                    if !shownCards.isEmpty {
                        Button(showingLibrary ? "Review" : "All cards") {
                            showingLibrary.toggle()
                            revealedID = nil
                            error = nil
                        }.buttonStyle(LavenderButtonStyle())
                    }
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").frame(width: 26, height: 26).caelvyrPill()
                    }.buttonStyle(.plain).accessibilityLabel("Close flashcards")
                }
                CaelvyrRule()
                if store.loadFailed {
                    StudyNotice(icon: "exclamationmark.circle", title: "Cards unavailable",
                                detail: FlashcardStore.Failure.unavailable.localizedDescription)
                } else if shownCards.isEmpty {
                    StudyNotice(icon: "rectangle.stack.badge.plus", title: "Make your first cards",
                                detail: "Select text and press ⌃⇧Space, or copy it and click the lightning button. Choose … → Make flashcards, then save the cards you want.")
                } else if showingLibrary {
                    library(at: clock.date)
                } else if let card = shownCards.first, due > 0 {
                    review(card).id(card.id)
                } else if let next = shownCards.first {
                    StudyNotice(icon: "checkmark.circle.fill", title: "All caught up",
                                detail: "Next review \(next.due.formatted(date: .abbreviated, time: .shortened)). Come back with ⌘K → Flashcards.")
                }
                if let error { Text(error).foregroundStyle(.red).font(.caption) }
            }
            .padding(18)
            .frame(width: 390, height: 408)
            .caelvyrPanel()
        }
        .sheet(item: $editing) { card in
            FlashcardEditor(store: store, card: card, text: card.text)
        }
        .confirmationDialog("Delete this flashcard?", isPresented: Binding(
            get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }
        ), titleVisibility: .visible, presenting: pendingDeletion) { card in
            Button("Delete", role: .destructive) {
                do { try store.remove(card); error = nil }
                catch { self.error = error.localizedDescription }
            }
            Button("Cancel", role: .cancel) {}
        } message: { card in Text(verbatim: store.displayQuestion(card)) }
    }

    @ViewBuilder
    private func review(_ card: Flashcard) -> some View {
        let revealed = revealedID == card.id
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("QUESTION").font(.caption.bold()).tracking(0.8).foregroundStyle(CaelvyrTheme.deepViolet)
                Text(verbatim: store.displayQuestion(card))
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                if revealed {
                    CaelvyrRule()
                    Text(verbatim: card.text.answer).font(.system(size: 14)).lineSpacing(3)
                }
            }
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(17)
        }
        .caelvyrCard()
        if revealed {
            HStack(spacing: 6) {
                ForEach(Flashcard.Rating.allCases, id: \.self) { rating in
                    Button {
                        do {
                            try store.rate(card, rating)
                            revealedID = nil
                            if let id = card.subjectID { try libraryStore.noteActivity(for: id) }
                            error = nil
                        } catch { self.error = error.localizedDescription }
                    } label: {
                        VStack(spacing: 3) {
                            Text(rating.rawValue).font(.system(size: 12, weight: .semibold))
                            Text(card.delayLabel(rating)).font(.caption)
                        }
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .foregroundStyle(CaelvyrTheme.deepViolet)
                        .background(CaelvyrTheme.lavender, in: RoundedRectangle(cornerRadius: 15))
                    }
                    .buttonStyle(.plain)
                }
            }
        } else {
            Button { revealedID = card.id } label: {
                Text("Show answer").font(.system(size: 13, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: 40)
            }
            .buttonStyle(SendActionStyle(shape: Capsule()))
            .keyboardShortcut(.defaultAction)
        }
    }

    private func move(_ card: Flashcard, to id: UUID?) {
        do { try store.move(card, to: id); error = nil }
        catch { self.error = error.localizedDescription }
    }

    private func library(at date: Date) -> some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(shownCards) { card in
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(verbatim: store.displayQuestion(card)).font(.body.weight(.medium)).lineLimit(3)
                            if subject == nil, let name = libraryStore.subjects.first(where: { $0.id == card.subjectID })?.name {
                                Text(verbatim: name).font(.caption.bold()).foregroundStyle(.secondary)
                            }
                            Text(card.due <= date ? "Due now" : card.due.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption).foregroundStyle(CaelvyrTheme.deepViolet)
                        }
                        Spacer()
                        Menu {
                            Button("View and edit") { editing = card }
                            Menu("Move to deck") {
                                Button("Unfiled") { move(card, to: nil) }.disabled(card.subjectID == nil)
                                ForEach(libraryStore.subjects) { item in
                                    Button(item.name) { move(card, to: item.id) }.disabled(item.id == card.subjectID)
                                }
                            }.disabled(libraryStore.loadFailed)
                            Button("Delete…", role: .destructive) { pendingDeletion = card }
                        } label: { Image(systemName: "ellipsis").frame(width: 26, height: 26).caelvyrPill() }
                        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
                        .accessibilityLabel("Options for \(store.displayQuestion(card))")
                    }
                    .padding(12)
                    .caelvyrCard(radius: 14)
                }
            }
        }
    }
}

private struct FlashcardEditor: View {
    let store: FlashcardStore
    let card: Flashcard
    @State var text: CardText
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Edit flashcard").font(.headline)
            Text("Question").font(.caption.bold())
            TextField("Question", text: $text.question, axis: .vertical).lineLimit(2...5)
            Text("Answer").font(.caption.bold())
            TextField("Answer", text: $text.answer, axis: .vertical).lineLimit(3...7)
            if !text.isValid {
                Text(FlashcardStore.Failure.invalid.localizedDescription).font(.caption).foregroundStyle(.secondary)
            } else if let error {
                Text(error).font(.caption).foregroundStyle(.red)
            }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") {
                    do { try store.edit(card, text: text); dismiss() }
                    catch { self.error = error.localizedDescription }
                }
                .disabled(!text.isValid)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20).frame(width: 350).caelvyrPanel()
    }
}
