import Foundation

@objc(CaelvyrPointerProtocol) protocol PointerProtocol {
    func request(_ payload: Data, reply: @escaping (Data) -> Void)
}

struct PointerRequest: Codable {
    enum Operation: String, Codable { case status, prompt, controls, validate, click, scrollUp, scrollDown, selection, prepareInsertion, replaceSelection, undoSelection }
    let operation: Operation
    let pid: Int32
    var control: String = ""
    var replacement: String?
}

struct PointerControl: Codable, Equatable {
    let id: String
    let role: String
    let name: String
    let frame: CGRect
    var description: String { "\(id) · \(role) · \(name)" }
}

struct PointerResponse: Codable {
    var controls: [PointerControl] = []
    var error: String?
    var selection: String?
    var editToken: String?
}
