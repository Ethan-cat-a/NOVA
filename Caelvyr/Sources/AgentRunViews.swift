import SwiftUI

struct AgentRunBar: View {
    let run: AgentRun
    @Binding var input: String
    let toggle: (UUID) -> Void
    let steer: () -> Void
    let stop: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                AgentRunButton(run: run, toggle: toggle)
                Spacer(minLength: 0)
                Button(action: stop) {
                    Label("Stop", systemImage: "stop.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 9).frame(height: 24)
                        .background(CaelvyrTheme.control, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Stop Agent and disconnect")
                .help("Cancel pending steps and return to Safe")
            }

            HStack(spacing: 6) {
                TextField("Change direction…", text: $input, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .lineLimit(1...3)
                    .onSubmit(steer)
                    .accessibilityLabel("New instructions for Agent")
                Button(action: steer) {
                    Label("Steer", systemImage: "arrow.turn.up.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).frame(height: 28)
                }
                .buttonStyle(SendActionStyle(shape: Capsule()))
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .help("Stop this reply and send a new message in Safe mode (⌘Return). Files won’t be reattached.")
            }
            .padding(.leading, 12).padding(.trailing, 5).padding(.vertical, 5)
            .background(CaelvyrTheme.control, in: RoundedRectangle(cornerRadius: 13))
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(CaelvyrTheme.canvas)
        .overlay(alignment: .top) { Divider() }
    }
}

struct AgentRunButton: View {
    let run: AgentRun
    let toggle: (UUID) -> Void
    @State private var showDetails = false

    var body: some View {
        Button { showDetails.toggle() } label: {
            HStack(spacing: 6) {
                if run.end == nil {
                    AgentActivityMark()
                } else {
                    Image(systemName: "checklist")
                }
                Text(run.end == nil ? "Plan · " + run.title : "Plan & activity · " + run.title)
                    .lineLimit(1).truncationMode(.middle)
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .medium))
                    .foregroundStyle(run.end == nil ? CaelvyrTheme.violet : Color.secondary)
            }
            .font(.system(size: 11, weight: .medium))
            .padding(.horizontal, run.end == nil ? 8 : 0)
            .frame(minHeight: 24)
            .background(run.end == nil ? CaelvyrTheme.lavender.opacity(0.65) : Color.clear, in: Capsule())
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("View task plan and activity")
        .accessibilityLabel("Task plan and activity. " + run.title)
        .popover(isPresented: $showDetails, arrowEdge: .top) {
            AgentRunDetails(run: run, toggle: toggle)
        }
    }
}

struct AgentRunDetails: View {
    let run: AgentRun
    let toggle: (UUID) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(run.suggested ? "Suggested plan" : "Task plan").font(.headline)
                Spacer()
                if !run.tasks.isEmpty {
                    Text("\(run.tasks.filter(\.checked).count) of \(run.tasks.count) checked")
                        .monospacedDigit().foregroundStyle(.secondary)
                }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(run.tasks) { item in
                        Button { toggle(item.id) } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Image(systemName: item.checked ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(item.checked ? CaelvyrTheme.violet : Color.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: item.title)
                                        .strikethrough(item.checked)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if let status = item.progress {
                                        Text(status).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(item.checked ? "Checked" : "Unchecked")
                        .help("Mark this task for your own review")
                    }
                    Divider()
                    HStack {
                        Text("Activity").font(.headline)
                        Spacer()
                        Text(run.completedTools == 1 ? "1 tool result" : "\(run.completedTools) tool results").foregroundStyle(.secondary)
                    }
                    ForEach(run.events.reversed()) { event in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Image(systemName: event.symbol).frame(width: 14)
                                .foregroundStyle(run.end == nil && event.id == run.events.last?.id ? CaelvyrTheme.violet : Color.secondary)
                            Text(verbatim: event.title)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 2)
                            Text(event.time, format: .dateTime.hour().minute().second())
                                .font(.caption2).monospacedDigit().foregroundStyle(.secondary)
                        }
                        .foregroundStyle(event.id == run.events.last?.id ? Color.primary : Color.secondary)
                    }
                }
            }
            Text("Session only · Check off tasks as you review them.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .font(.system(size: 12))
        .padding(16).frame(width: 322, height: 336)
        .background(CaelvyrTheme.canvas)
        .environment(\.colorScheme, .light)
    }
}

#if DEBUG
struct AgentRunPreviews: PreviewProvider {
    static var previews: some View {
        let run = AgentRun(id: UUID(), threadID: UUID(), question: "Compare the notes, then draft a summary")
        VStack {
            AgentRunDetails(run: run, toggle: { _ in })
            AgentRunBar(run: run, input: .constant("Focus on the last chapter"), toggle: { _ in }, steer: {}, stop: {})
        }.frame(width: 370)
    }
}
#endif
