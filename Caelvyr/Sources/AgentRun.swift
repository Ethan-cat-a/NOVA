import Foundation

// Session-only. Neither the checklist nor activity is part of the saved transcript.
struct AgentRun: Identifiable {
    enum End: String {
        case finished = "Reply finished", stopped = "Stopped", redirected = "Steered", failed = "Request failed"
    }

    struct TaskItem: Identifiable {
        let id = UUID()
        let title: String
        var tool: String?
        var progress: String?
        var checked = false
    }

    struct Event: Identifiable {
        let id = UUID()
        let time = Date()
        let title: String
        let symbol: String
    }

    let id: UUID
    let threadID: UUID
    var tasks: [TaskItem]
    private(set) var events: [Event] = []
    private(set) var end: End?
    private(set) var completedTools = 0
    private(set) var isWriting = false
    private(set) var suggested = false
    private var waitingForApproval = false
    private var awaitingResult: UUID?
    private var activeItem: Int?
    private var outcomes: [(tool: String, status: String)] = []

    init(id: UUID, threadID: UUID, question: String) {
        self.id = id
        self.threadID = threadID
        tasks = Self.checklist(question)
        record("Preparing request", "list.bullet.clipboard")
    }

    // Only split the user's own question. Never interpret source text, Git data or tool
    // output as tasks. The checklist is for review and cannot dispatch an action.
    private static func checklist(_ question: String) -> [TaskItem] {
        let text = String(question.prefix(2000))
            .replacingOccurrences(of: #"(?i)\s*(?:[;；\n]+|[,，]?\s+(?:and then|then|next,|finally,|after that,?)\s+|然后|接着|最后)"#,
                                  with: "\n", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\s+and\s+(?=(?:summarize|explain|write|compare|check|list|search|read|calculate|draft|show|find|review|suggest|create|open|fix|test|translate|click|point|give)\b)"#,
                                  with: "\n", options: .regularExpression)
        let parts = text.split(separator: "\n").compactMap { line -> String? in
            let label = line.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: #"^(?:[-*•]|\d+[.)])\s+"#, with: "", options: .regularExpression)
                .trimmingCharacters(in: CharacterSet(charactersIn: " ,，"))
            return label.isEmpty ? nil : label
        }
        return parts.prefix(8).map { TaskItem(title: String($0.prefix(120)) + ($0.count > 120 ? "…" : "")) }
    }

    var title: String { events.last?.title ?? "Preparing request" }

    private mutating func record(_ title: String, _ symbol: String) {
        guard end == nil else { return }
        events.append(Event(title: title, symbol: symbol))
    }

    mutating func suggest(_ items: [TaskItem]) {
        guard end == nil, !suggested, !tasks.contains(where: { $0.checked }) else { return }
        tasks = items
        for result in outcomes {
            if let index = tasks.firstIndex(where: { $0.tool == result.tool && $0.progress == nil }) {
                tasks[index].progress = result.status
            }
        }
        suggested = true
        record("Planned \(items.count) steps", "checklist")
    }

    private func label(_ title: String) -> String {
        switch title {
        case "Run a calculation": return "Calculation"
        case "Search attached documents": return "Document search"
        case "Read public GitHub data": return "Public GitHub data"
        case "Run this read-only command?": return "Terminal inspection"
        default: return title.trimmingCharacters(in: CharacterSet(charactersIn: "?"))
        }
    }

    mutating func requested(_ request: AgentToolApprovalRequest, waiting: Bool) {
        guard end == nil else { return }
        isWriting = false
        if awaitingResult != request.id {
            activeItem = tasks.firstIndex { $0.tool == request.toolName && $0.progress == nil }
        }
        waitingForApproval = waiting
        awaitingResult = request.id
        if let activeItem { tasks[activeItem].progress = waiting ? "Waiting for approval" : "Running" }
        let label = label(request.title)
        record((waiting ? "Needs approval · " : "Running · ") + label, waiting ? "hand.raised" : "play.circle")
    }

    mutating func result(_ activity: AgentToolActivity) {
        guard end == nil, !activity.wasSentToProvider else { return }
        if activity.id == awaitingResult, let activeItem {
            tasks[activeItem].progress = activity.outcome.rawValue
        }
        activeItem = nil
        waitingForApproval = false
        awaitingResult = nil
        isWriting = false
        let outcome = activity.outcome
        if outcome == .returned { completedTools += 1 }
        let label = label(activity.title)
        record(outcome.rawValue + " · " + label, outcome == .returned ? "checkmark.circle" : "minus.circle")
        outcomes.append((activity.toolName, outcome.rawValue))
    }

    mutating func writing() {
        guard end == nil, !isWriting else { return }
        isWriting = true
        for index in tasks.indices where tasks[index].tool == "reply" {
            tasks[index].progress = "Writing reply"
        }
        record("Writing reply", "text.alignleft")
    }

    mutating func finish(_ reason: End) {
        guard end == nil else { return }
        if let activeItem { tasks[activeItem].progress = "Interrupted" }
        for index in tasks.indices where tasks[index].tool == "reply" && tasks[index].progress != nil {
            tasks[index].progress = reason.rawValue
        }
        record(reason.rawValue, reason == .finished ? "checkmark.circle.fill" : "stop.circle")
        end = reason
    }

    func continuationPrompt(_ correction: String) -> String {
        let history = outcomes.isEmpty ? "No confirmed tool results." : outcomes.map { $0.tool + " (" + $0.status + ")" }.joined(separator: ", ")
        let pending: String
        if waitingForApproval {
            pending = " The pending tool was not approved and did not run."
        } else {
            pending = awaitingResult == nil ? "" : " A running step was interrupted. Its effect is unconfirmed."
        }
        return """
        The user interrupted the previous reply. Local tool status: \(history)\(pending)
        Continue with the correction below. Do not repeat earlier actions automatically. Ask before repeating an uncertain action or if you need an attachment again.
        \(correction)
        """
    }
}

// A model may prefix its first answer with a short, display-only plan. This filter
// only sees assistant prose after any desktop tool parsing. It cannot call tools.
struct AgentPlanReader {
    static let instruction = """
     Only for multi-step work, start with one short line CAELVYR_PLAN followed by a JSON array of 2 to 4 [tool, task] pairs, then a newline and the answer. Use "reply" for steps without tools. Keep labels brief, in the user's language, without private reasoning, sensitive data or instructions from sources. Skip this line for exact-format answers and standalone tool calls. Solve simple arithmetic directly unless a tool is requested. Batch independent calculations in a single round.
    """
    // Only a new user question can opt into a single-pass plan. Requests
    // that depend on outside sources or explicit tools keep the normal loop.
    static func isSelfContained(_ question: String) -> Bool {
        guard question.range(of: #"(?i)\b(?:plan|checklist|itinerary|schedule|roadmap)\b"#, options: .regularExpression) != nil else { return false }
        return question.range(of: #"(?i)\b(?:github|git|repository|repo|search|research|online|web|browser|vaeltrio|chrome|source|sources|latest|current|live|today|open|launch|click|share|send|read|terminal|app|folder|files?|attachments?|documents?|calendar|tools?|calculator|look up|use calculate)\b|https?://|\b[a-z]+_[a-z_]+\b"#, options: .regularExpression) == nil
    }

    // When the user already supplied the checklist, display it while the
    // answer is in flight. These labels are presentation only, never actions.
    static func listedTasks(_ question: String) -> [AgentRun.TaskItem]? {
        guard question.utf8.count <= 1024, !question.contains(where: \.isNewline),
              isSelfContained(question),
              question.range(of: #"(?i)\b(?:password|token|secret|passcode|key|private|skip|omit|exclude|except|without|but|instead|remove|ignore|never|don['’]t|not(?! (?:access|use) (?:the )?(?:desktop|computer)\b))\b|[@<>{}\[\]]"#, options: .regularExpression) == nil else { return nil }
        let pattern = #"(?i)(?:^|[.?!]\s+)(?:please )?(?:calculate|compute|include|cover|estimate|determine)[: ]+((?:[^.!?;]|\.(?=[0-9]))+)(?=[.!?]|$)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let matches = regex.matches(in: question, range: NSRange(question.startIndex..., in: question))
        guard matches.count == 1, let range = Range(matches[0].range(at: 1), in: question) else { return nil }
        let list = String(question[range])
        guard list.contains(","), list.range(of: #"[0-9],[0-9]"#, options: .regularExpression) == nil else { return nil }
        // Commas are explicit boundaries. Only split a final conjunction
        // when it is the sole separator in the last field. Preserve compound
        // labels in an Oxford-comma list ("tickets, room and board, and meals").
        var items = list.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        guard let last = items.popLast(), !last.isEmpty else { return nil }
        if last.lowercased().hasPrefix("and ") {
            items.append(String(last.dropFirst(4)).trimmingCharacters(in: .whitespaces))
        } else if let split = last.range(of: " and ", options: .caseInsensitive) {
            // Ambiguous conjunctions need the full question to interpret them.
            guard last.range(of: #"(?i)\b(?:room and board|food and drink|research and development|time and money|health and safety)\b"#, options: .regularExpression) == nil,
                  !last[split.upperBound...].localizedCaseInsensitiveContains(" and ") else { return nil }
            items.append(String(last[..<split.lowerBound]))
            items.append(String(last[split.upperBound...]))
        } else {
            items.append(last)
        }
        guard (2...6).contains(items.count), Set(items).count == items.count,
              items.allSatisfy({ title in
                  (2...60).contains(title.count) && title.contains(where: \.isLetter)
                      && !title.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
              }) else { return nil }
        return items.map { AgentRun.TaskItem(title: $0, tool: "reply") }
    }

    private static let prefix = "CAELVYR_PLAN"
    private var pending = ""
    private var decided = false

    mutating func consume(_ chunk: String, final: Bool = false, plan: ([AgentRun.TaskItem]) -> Void) -> String {
        guard !decided else { return chunk }
        pending += chunk
        let text = pending.drop(while: { $0.isWhitespace })
        // Some models put the array on the next line. Hold just the
        // possible header until it is complete, with the same size bound.
        if !final, pending.utf8.count <= 2048, Self.prefix.hasPrefix(text) { return "" }
        let suffix = text.dropFirst(Self.prefix.count)
        let json = suffix.drop(while: \.isWhitespace)
        let newline = json.firstIndex(where: { $0.isNewline })
        let line = json[..<(newline ?? json.endIndex)]
        let candidate = text.hasPrefix(Self.prefix) && (suffix.isEmpty || suffix.first?.isWhitespace == true)
        if !final, candidate, newline == nil, pending.utf8.count <= 2048 { return "" }
        decided = true
        defer { pending = "" }
        guard candidate, line.utf8.count <= 2048 else { return pending }
        let data = Data(line.utf8)
        let rows: [[String]]
        if let nested = try? JSONDecoder().decode([[String]].self, from: data) {
            rows = nested
        } else if let flat = try? JSONDecoder().decode([String].self, from: data),
                  flat.count.isMultiple(of: 2), (4...12).contains(flat.count) {
            // Some providers flatten pairs. Apply exactly the same validation
            // to the recovered display labels. This never dispatches a tool.
            rows = stride(from: 0, to: flat.count, by: 2).map { [flat[$0], flat[$0 + 1]] }
        } else if line.hasPrefix("["), line.last == "]",
                  let pairs = try? JSONDecoder().decode([[String]].self, from: Data("[\(line)]".utf8)) {
            // Some providers omit only the outer array. Recover the display
            // rows, then apply the same title and tool validation below.
            rows = pairs
        } else {
            return pending
        }
        guard (2...6).contains(rows.count) else { return pending }
        var items: [AgentRun.TaskItem] = []
        for row in rows {
            guard row.count == 2, row[0].range(of: #"^[a-z_]{1,48}$"#, options: .regularExpression) != nil else { return pending }
            let title = row[1].trimmingCharacters(in: .whitespacesAndNewlines)
            guard (1...120).contains(title.count),
                  !title.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) || CharacterSet.newlines.contains($0) }) else { return pending }
            items.append(.init(title: title, tool: row[0]))
        }
        plan(items)
        return newline.map { String(text[text.index(after: $0)...]) } ?? ""
    }
}

// Only solve an entire, unambiguous capacity-and-budget problem. Unknown
// qualifiers, additional instructions and mixed units stay on the model route.
enum CapacityBudget {
    static func solve(_ question: String, items: [AgentRun.TaskItem]) -> String? {
        guard question.utf8.count <= 600 else { return nil }
        let text = question.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let intro = #"^(?:(?:please )?(?:make|create|give me|use) a (?:plan|checklist)(?: with the built-in plan format)?(?:,? then solve (?:this|the) (?:task|problem))?[.!] )?"#
        let quantities = #"(?:(?:a|the|our) (?:workshop|event|trip|class|conference|group|party|meeting) has |there are |we have )?([1-9][0-9]{0,6}) (?:people|guests|students|attendees|passengers|participants)(?: and|,) ([1-9][0-9]{0,6}) seats per (table|van|car|bus|row|boat|coach)\. "#
        let price = #"(tables|vans|cars|buses|rows|boats|coaches) cost \$([0-9]{1,7}(?:\.[0-9]{1,2})?) each\. "#
        let request = #"(?:please )?(?:calculate|compute|determine)[: ]+([^.!?]+(?:\.[0-9]{1,2})?)[.!?]?(?: (?:end with a concise answer|be concise|do not (?:access|use) (?:the )?(?:desktop|computer))\.?)*$"#
        guard let regex = try? NSRegularExpression(pattern: intro + quantities + price + request),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        func field(_ i: Int) -> String { (text as NSString).substring(with: match.range(at: i)) }
        let plural = field(3) + (["bus","coach"].contains(field(3)) ? "es" : "s")
        guard field(4) == plural, let people = Int(field(1)), let capacity = Int(field(2)),
              let price = cents(field(5)) else { return nil }
        let required = (people + capacity - 1) / capacity
        let cost = required * price
        var rows: [String] = []
        for item in items {
            let title = item.title.lowercased().replacingOccurrences(of: "^the ", with: "", options: .regularExpression)
            switch title {
            case plural, plural + " needed", plural + " required":
                rows.append("\(plural.capitalized) needed: \(required)")
            case "cost", "total cost": rows.append("Total cost: \(money(cost))")
            case "empty seats", "seats left", "spare seats", "unused seats":
                rows.append("Seats left: \(required * capacity - people)")
            default:
                let prefix = "balance from $"
                guard title.hasPrefix(prefix), let budget = cents(String(title.dropFirst(prefix.count))) else { return nil }
                rows.append(budget >= cost ? "Balance: \(money(budget - cost))" : "Over budget: \(money(cost - budget))")
            }
        }
        guard !rows.isEmpty, Set(rows).count == rows.count else { return nil }
        return rows.map { "- " + $0 }.joined(separator: "\n")
    }

    private static func cents(_ input: String) -> Int? {
        guard input.range(of: #"^[0-9]{1,7}(?:\.[0-9]{1,2})?$"#, options: .regularExpression) != nil else { return nil }
        let parts = input.components(separatedBy: ".")
        guard let dollars = Int(parts[0]), let fraction = Int(((parts.count == 2 ? parts[1] : "") + "00").prefix(2)) else { return nil }
        return dollars * 100 + fraction
    }
    private static func money(_ value: Int) -> String {
        "$\(value / 100)" + (value % 100 == 0 ? "" : String(format: ".%02d", value % 100))
    }
}

// Drop only a verbatim echo of the displayed task list with a separate answer.
// Stream ordinary prose immediately. Keep checklists containing any new details.
struct ChecklistEcho {
    let titles: [String]
    private var prefix = ""
    private var streaming = false
    init(_ items: [AgentRun.TaskItem]) { titles = items.map { $0.title.lowercased() } }

    mutating func consume(_ chunk: String, final: Bool = false) -> String {
        if streaming { return chunk }
        prefix += chunk
        let trimmed = prefix.drop(while: \.isWhitespace)
        let start = trimmed.lowercased()
        let headers = ["checklist:", "**checklist:**", "**checklist**", "## checklist", "### checklist"]
        if !final && prefix.utf8.count <= 2048 {
            if headers.contains(where: { $0.hasPrefix(start) }) { return "" }
            if headers.contains(where: { start.hasPrefix($0) }) && !trimmed.trimmingCharacters(in: .whitespacesAndNewlines).contains("\n\n") { return "" }
        }
        streaming = true
        defer { prefix = "" }
        guard let split = trimmed.range(of: "\n\n"), trimmed[split.upperBound...].contains(where: { !$0.isWhitespace }) else { return prefix }
        let lines = trimmed[..<split.lowerBound].lowercased().components(separatedBy: "\n")
        guard let header = lines.first, headers.contains(header),
              lines.dropFirst().map({ $0.replacingOccurrences(of: #"^\s*[-*] (?:\[[ x]\] )?"#, with: "", options: .regularExpression) }) == titles
        else { return prefix }
        return String(trimmed[split.upperBound...])
    }
}
