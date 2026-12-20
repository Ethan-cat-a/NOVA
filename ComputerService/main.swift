import AppKit
import ApplicationServices

// Agent controls never read or edit text. The shortcut uses its own connection
// with a single-use capability bound to the frontmost selection or insertion point.
private final class PointerService: NSObject, PointerProtocol {
    private let queue = DispatchQueue(label: "Caelvyr.Pointer")
    private var window: AXUIElement?
    private var targets: [String: (PointerControl, AXUIElement)] = [:]
    private var expiry: TimeInterval = 0
    private var pid: pid_t = 0
    private struct Edit {
        let window, field: AXUIElement
        let range: CFRange
        let original: String
        let inserted: String?
        let token = UUID().uuidString
        let expires = ProcessInfo.processInfo.systemUptime + 120
    }
    private var edit: Edit?

    func request(_ payload: Data, reply: @escaping (Data) -> Void) {
        queue.async { [self] in
            guard payload.count < 131072, let request = try? JSONDecoder().decode(PointerRequest.self, from: payload),
                  request.operation == .replaceSelection || payload.count < 1024 else {
                reply(Data()); return
            }
            let value = perform(request)
            reply((try? JSONEncoder().encode(value)) ?? Data())
        }
    }

    private func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success else { return nil }
        return value
    }

    private func element(_ item: AXUIElement, _ key: String) -> AXUIElement? {
        guard let ref = attribute(item, key), CFGetTypeID(ref) == AXUIElementGetTypeID() else { return nil }
        return (ref as! AXUIElement)
    }

    private func rect(_ item: AXUIElement) -> CGRect? {
        var point = CGPoint.zero, size = CGSize.zero
        guard let p = attribute(item, "AXPosition"), let s = attribute(item, "AXSize"),
              CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID(),
              AXValueGetValue(p as! AXValue, .cgPoint, &point),
              AXValueGetValue(s as! AXValue, .cgSize, &size),
              point.x.isFinite, point.y.isFinite, size.width > 0, size.height > 0,
              size.width < 40000, size.height < 40000 else { return nil }
        return CGRect(origin: point, size: size)
    }

    private func describe(_ item: AXUIElement, id: String, bounds: CGRect) -> PointerControl? {
        var owner: pid_t = 0
        guard AXUIElementGetPid(item, &owner) == .success, owner == pid,
              let role = attribute(item, "AXRole") as? String,
              ["AXButton","AXRadioButton","AXLink","AXCheckBox","AXPopUpButton","AXScrollArea"].contains(role),
              attribute(item,"AXEnabled") as? Bool != false,
              let frame = rect(item), bounds.contains(CGPoint(x: frame.midX, y: frame.midY)) else { return nil }
        let raw = (attribute(item,"AXTitle") as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (attribute(item,"AXDescription") as? String) ?? ""
        var name = String(raw.prefix(80)).components(separatedBy: .controlCharacters).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if role == "AXScrollArea" { name = "Scroll area" }
        guard !name.isEmpty, !name.unicodeScalars.contains(where: { $0.properties.generalCategory == .format }) else { return nil }
        // Only native tab selectors qualify for automatic navigation. A web
        // link with a convincing title still requires a separate click review.
        var kind = String(role.dropFirst(2))
        if role == "AXRadioButton", let parent = element(item,"AXParent"),
           attribute(parent,"AXRole") as? String == "AXTabGroup",
           attribute(item, "AXDOMIdentifier") == nil {
            kind = "Tab"
        }
        return PointerControl(id: id, role: kind, name: name, frame: frame)
    }

    private func selectedRange(_ field: AXUIElement) -> CFRange? {
        var range = CFRange()
        guard let value = attribute(field, "AXSelectedTextRange"), CFGetTypeID(value) == AXValueGetTypeID(),
              AXValueGetValue(value as! AXValue, .cfRange, &range), range.location >= 0,
              range.location < Int.max - 60000, (0...30000).contains(range.length) else { return nil }
        return range
    }

    private func quickEdit(_ request: PointerRequest, app: AXUIElement, front: AXUIElement) -> PointerResponse {
        let changed = PointerResponse(error: "Selection changed or unavailable. Copy the result instead.")
        let previous = edit
        edit = nil
        guard attribute(app, "AXFrontmost") as? Bool == true,
              let field = element(app, "AXFocusedUIElement"),
              let owner = element(field, "AXWindow"), CFEqual(front, owner),
              let role = attribute(field, "AXRole") as? String,
              ["AXTextField", "AXTextArea", "AXStaticText", "AXWebArea"].contains(role),
              attribute(field, "AXProtectedContent") as? Bool != true,
              !((attribute(field, "AXSubrole") as? String) ?? "").lowercased().contains("secure"),
              let range = selectedRange(field) else { return changed }
        var ownerPID: pid_t = 0
        guard AXUIElementGetPid(field, &ownerPID) == .success, ownerPID == request.pid else { return changed }
        var writable = DarwinBoolean(false)
        let canWrite = ["AXTextField","AXTextArea"].contains(role) &&
            AXUIElementIsAttributeSettable(field, "AXSelectedText" as CFString, &writable) == .success && writable.boolValue
        if request.operation == .prepareInsertion {
            // Never capture the contents of the destination, or overwrite a selection.
            guard canWrite, range.length == 0, attribute(field, "AXEnabled") as? Bool == true else { return changed }
            edit = Edit(window: front, field: field, range: range, original: "", inserted: nil)
            return PointerResponse(editToken: edit?.token)
        }
        if request.operation == .selection {
            guard (1...15000).contains(range.length), let selected = attribute(field, "AXSelectedText") as? String,
                  selected.utf16.count == range.length, !selected.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return changed }
            if canWrite {
                edit = Edit(window: front, field: field, range: range, original: selected, inserted: nil)
            }
            return PointerResponse(selection: selected, editToken: edit?.token)
        }
        guard canWrite, let old = previous, request.control == old.token,
              ProcessInfo.processInfo.systemUptime < old.expires, CFEqual(old.field, field), CFEqual(old.window, front) else { return changed }
        if old.original.isEmpty {
            guard attribute(field, "AXEnabled") as? Bool == true else { return changed }
        }
        var target = old.range
        let candidate: String
        let expected: String
        if request.operation == .undoSelection, let inserted = old.inserted {
            target.length = inserted.utf16.count
            // Only reselect if the caret is still where the insertion left it.
            if range.location != target.location || range.length != target.length {
                guard range.length == 0, range.location == target.location + target.length,
                      let value = AXValueCreate(.cfRange, &target) else { return changed }
                var substring: CFTypeRef?
                guard AXUIElementCopyParameterizedAttributeValue(field, "AXStringForRange" as CFString, value, &substring) == .success,
                      let current = substring as? String, current.utf8.elementsEqual(inserted.utf8),
                      AXUIElementSetAttributeValue(field, "AXSelectedTextRange" as CFString, value) == .success else { return changed }
            }
            expected = inserted
            candidate = old.original
        } else {
            guard request.operation == .replaceSelection, old.inserted == nil, let text = request.replacement,
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, text.utf16.count <= 30000 else { return changed }
            candidate = text
            expected = old.original
        }
        guard let current = selectedRange(field), current.location == target.location, current.length == target.length,
              (expected.isEmpty && current.length == 0) ||
              (attribute(field, "AXSelectedText") as? String)?.utf8.elementsEqual(expected.utf8) == true,
              let focused = element(app, "AXFocusedUIElement"), CFEqual(focused, field),
              attribute(app, "AXFrontmost") as? Bool == true else { return changed }
        guard AXUIElementSetAttributeValue(field, "AXSelectedText" as CFString, candidate as CFString) == .success else {
            return PointerResponse(error: "Check the original app. It did not confirm the edit.")
        }
        if request.operation == .replaceSelection {
            edit = Edit(window: front, field: field, range: target, original: old.original, inserted: candidate)
        }
        return PointerResponse(editToken: edit?.token)
    }

    private func perform(_ request: PointerRequest) -> PointerResponse {
        let denied = PointerResponse(error: "Allow Caelvyr in System Settings → Privacy & Security → Accessibility, then reconnect.")
        if request.operation == .prompt {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            return AXIsProcessTrustedWithOptions(options) ? PointerResponse() : denied
        }
        guard AXIsProcessTrusted() else { return denied }
        if request.operation == .status { return PointerResponse() }
        let changed = PointerResponse(error: "The window or control changed. Request fresh controls.")
        let app = AXUIElementCreateApplication(request.pid)
        AXUIElementSetMessagingTimeout(app, 0.25)
        guard request.pid > 0, let front = element(app,"AXFocusedWindow") ?? element(app,"AXMainWindow"),
              attribute(front,"AXMinimized") as? Bool != true, attribute(front,"AXModal") as? Bool != true,
              attribute(front,"AXSubrole") as? String == "AXStandardWindow",
              (attribute(front,"AXSheets") as? [AXUIElement] ?? []).isEmpty,
              let bounds = rect(front) else { return PointerResponse(error: "Open a regular window without dialogs and try again.") }

        switch request.operation {
        case .selection, .prepareInsertion, .replaceSelection, .undoSelection:
            return quickEdit(request, app: app, front: front)
        default: break
        }

        if request.operation == .controls {
            if let window, !CFEqual(window, front) || pid != request.pid { return changed }
            window = front
            pid = request.pid
            targets.removeAll()
            var list: [PointerControl] = []
            var queue = [front]
            var index = 0
            let deadline = ProcessInfo.processInfo.systemUptime + 3
            while index < queue.count, list.count < 44, ProcessInfo.processInfo.systemUptime < deadline {
                let item = queue[index]
                index += 1
                let role = attribute(item,"AXRole") as? String ?? ""
                if ["AXTextField","AXTextArea","AXSecureTextField","AXSheet","AXDialog","AXMenu","AXPasswordField"].contains(role) { continue }
                if let target = describe(item, id: String(UUID().uuidString.prefix(8)), bounds: bounds) {
                    targets[target.id] = (target, item)
                    list.append(target)
                }
                if queue.count < 240 {
                    var values: CFArray?
                    var count = 0
                    if AXUIElementGetAttributeValueCount(item, kAXChildrenAttribute as CFString, &count) == .success,
                       count > 0, AXUIElementCopyAttributeValues(item, kAXChildrenAttribute as CFString, 0,
                        min(count, 240 - queue.count), &values) == .success, let children = values as? [AXUIElement] {
                        queue += children
                    }
                }
            }
            expiry = ProcessInfo.processInfo.systemUptime + 90
            return PointerResponse(controls: list)
        }
        guard request.pid == pid, let window, CFEqual(window, front),
              ProcessInfo.processInfo.systemUptime < expiry,
              let (control, item) = targets[request.control],
              let owningWindow = element(item, "AXWindow"), CFEqual(window, owningWindow),
              describe(item, id: control.id, bounds: bounds) == control,
              attribute(app, "AXFrontmost") as? Bool == true else { return changed }
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(app, Float(control.frame.midX), Float(control.frame.midY), &hit) == .success else { return changed }
        for _ in 0..<18 {
            guard let child = hit, !CFEqual(child, item) else { break }
            hit = element(child, "AXParent")
        }
        guard let hit, CFEqual(hit, item) else { return changed }
        if request.operation == .validate { return PointerResponse(controls: [control]) }
        targets.removeAll()
        let result: AXError
        switch request.operation {
        case .click where control.role != "ScrollArea":
            result = AXUIElementPerformAction(item, kAXPressAction as CFString)
        case .scrollUp, .scrollDown:
            guard control.role == "ScrollArea", let bar = element(item,"AXVerticalScrollBar"),
                  let value = attribute(bar, "AXValue") as? Double, (0...1).contains(value) else {
                return PointerResponse(error: "This area does not expose a vertical scrollbar.")
            }
            let next = min(1, max(0, value + (request.operation == .scrollDown ? 0.15 : -0.15)))
            guard next != value else { return PointerResponse(error: "Already at the scroll limit.") }
            result = AXUIElementSetAttributeValue(bar, "AXValue" as CFString, NSNumber(value: next))
        default: return changed
        }
        return result == .success ? PointerResponse() : PointerResponse(error: "The app did not confirm the action. Check the window before continuing.")
    }
}

private final class Listener: NSObject, NSXPCListenerDelegate {
    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        let host = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        guard let caller = NSRunningApplication(processIdentifier: connection.processIdentifier),
              caller.bundleIdentifier == "com.novatechnologies.novacopilot",
              caller.bundleURL?.resolvingSymlinksInPath().path == host.resolvingSymlinksInPath().path,
              caller.executableURL?.resolvingSymlinksInPath().path == host.appendingPathComponent("Contents/MacOS/Caelvyr").resolvingSymlinksInPath().path else { return false }
        connection.exportedInterface = NSXPCInterface(with: PointerProtocol.self)
        connection.exportedObject = PointerService()
        connection.resume()
        return true
    }
}
private let delegate = Listener()
let listener = NSXPCListener.service()
listener.delegate = delegate
listener.resume()
