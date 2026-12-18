import Foundation
import OSLog

enum NovaNetworkSession {
    private static let metricsDelegate = NovaNetworkMetricsDelegate()

    /// Keep one URLSession and its per-host connection pool alive for the life of the app.
    /// Limiting fan-out avoids unnecessary sockets while leaving room for a health check
    /// and a chat request to overlap; HTTP/2 can multiplex them on the same connection.
    static let shared: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.httpMaximumConnectionsPerHost = 2
        return URLSession(configuration: configuration, delegate: metricsDelegate, delegateQueue: nil)
    }()
}

private final class NovaNetworkMetricsDelegate: NSObject, URLSessionTaskDelegate {
    private let logger = Logger(subsystem: "com.novatechnologies.novacopilot", category: "Network")

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        if let oldRequest = task.currentRequest,
           Self.origin(oldRequest.url) != Self.origin(request.url) {
            completionHandler(nil)
            return
        }
        completionHandler(request)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics) {
        guard let transaction = metrics.transactionMetrics.last else { return }
        let tlsMilliseconds = Self.milliseconds(from: transaction.secureConnectionStartDate, to: transaction.secureConnectionEndDate)
        let dnsMilliseconds = Self.milliseconds(from: transaction.domainLookupStartDate, to: transaction.domainLookupEndDate)
        let tcpMilliseconds = Self.milliseconds(from: transaction.connectStartDate, to: transaction.connectEndDate)
        let responseMilliseconds = Self.milliseconds(from: transaction.fetchStartDate, to: transaction.responseStartDate)
        let tls = tlsMilliseconds.map(String.init) ?? (transaction.isReusedConnection ? "reused" : "n/a")
        let path = task.currentRequest?.url?.path ?? "/"

        logger.info("request path=\(path, privacy: .public) protocol=\(transaction.networkProtocolName ?? "unknown", privacy: .public) reused=\(transaction.isReusedConnection, privacy: .public) dns_ms=\(dnsMilliseconds ?? -1, privacy: .public) tcp_ms=\(tcpMilliseconds ?? -1, privacy: .public) tls_ms=\(tls, privacy: .public) first_byte_ms=\(responseMilliseconds ?? -1, privacy: .public)")
    }

    private static func milliseconds(from start: Date?, to end: Date?) -> Int? {
        guard let start, let end else { return nil }
        return max(0, Int((end.timeIntervalSince(start) * 1_000).rounded()))
    }

    private static func origin(_ url: URL?) -> String? {
        guard let url, let scheme = url.scheme?.lowercased(), let host = url.host?.lowercased() else { return nil }
        let port = url.port ?? (scheme == "https" ? 443 : 80)
        return "\(scheme)://\(host):\(port)"
    }
}

@MainActor
final class NovaAPIClient {
    static let shared = NovaAPIClient()

    private let apiURL = URL(string: "https://nova-v8.vercel.app/api/chat")!

    private init() {}

    func healthCheck() async throws -> NovaHealthResponse {
        var request = URLRequest(url: apiURL)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 12
        do {
            let (data, response) = try await NovaNetworkSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw NovaAPIError.invalidResponse
            }
            guard (200..<300).contains(http.statusCode) else {
                throw NovaAPIError.httpStatus(http.statusCode, String(data: data, encoding: .utf8) ?? "")
            }
            return try JSONDecoder().decode(NovaHealthResponse.self, from: data)
        } catch {
            if Task.isCancelled { throw CancellationError() }
            if Self.isConnectivityFailure(error) { throw NovaAPIError.connectionUnavailable }
            throw error
        }
    }

    /// Streams from NOVA V8; the authenticated gateway owns usage reservation and settlement.
    func stream(
        messages: [NovaAPIMessage],
        accessToken: String?,
        configuration: AIProviderConfiguration,
        mode: NovaMode = .fast,
        onText: @escaping @MainActor (String) -> Void
    ) async throws {
        guard configuration.provider != .caelvyrCloud else {
            guard let accessToken, !accessToken.isEmpty else {
                throw NovaAPIError.providerConfiguration("Sign in to use Caelvyr Cloud.")
            }
            try await streamV8(messages: messages, accessToken: accessToken, onText: onText)
            return
        }
        try await streamOpenAICompatible(messages: messages, configuration: configuration, mode: mode, onText: onText)
    }

    func testDirectProviderConnection() async throws -> String {
        let configuration = NovaAccountStore.shared.aiProviderConfiguration
        guard configuration.provider != .caelvyrCloud else {
            throw NovaAPIError.providerConfiguration("Select a direct provider first.")
        }
        if configuration.provider == .ollama {
            let models = try await fetchOllamaModels(configuration: configuration)
            return models.isEmpty
                ? "Connected to Ollama. No models are installed yet."
                : "Connected to Ollama. Found \(models.count) local model\(models.count == 1 ? "" : "s")."
        }
        let url = try providerEndpoint(configuration, suffix: "models")
        let key = try NovaAccountStore.shared.providerAPIKey(for: configuration.provider)
        if configuration.provider.requiresAPIKey && (key?.isEmpty ?? true) {
            throw NovaAPIError.providerConfiguration("Add an API key in Preferences first.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Caelvyr/2", forHTTPHeaderField: "User-Agent")
        if let key, !key.isEmpty { request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        request.timeoutInterval = 12
        let (data, response) = try await NovaNetworkSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw NovaAPIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let detail = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])
                .flatMap { ($0["error"] as? [String: Any])?["message"] as? String ?? $0["error"] as? String }
                ?? String(data: data, encoding: .utf8)
                ?? "The provider returned an error."
            throw NovaAPIError.httpStatus(http.statusCode, detail)
        }
        return "Connected to \(configuration.provider.title)."
    }

    func fetchOllamaModels(configuration: AIProviderConfiguration) async throws -> [String] {
        guard configuration.provider == .ollama else {
            throw NovaAPIError.providerConfiguration("Select Ollama to discover local models.")
        }
        let url = try ollamaModelsEndpoint(configuration)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Caelvyr/2", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 8

        let (data, response) = try await NovaNetworkSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw NovaAPIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let detail = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])
                .flatMap { ($0["error"] as? [String: Any])?["message"] as? String ?? $0["error"] as? String }
                ?? String(data: data, encoding: .utf8)
                ?? "Ollama returned an error."
            throw NovaAPIError.httpStatus(http.statusCode, detail)
        }
        guard let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let entries = payload["models"] as? [[String: Any]] else {
            throw NovaAPIError.providerConfiguration("Ollama returned an invalid model list.")
        }
        let names = entries.compactMap { entry in
            let name = (entry["name"] as? String ?? entry["model"] as? String ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return name.isEmpty ? nil : name
        }
        return Array(Set(names)).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private func streamOpenAICompatible(
        messages: [NovaAPIMessage],
        configuration: AIProviderConfiguration,
        mode: NovaMode,
        onText: @escaping @MainActor (String) -> Void
    ) async throws {
        let model = configuration.modelOverride(for: mode)
        guard !model.isEmpty else {
            throw NovaAPIError.providerConfiguration("Choose a model ID in Preferences before chatting with this provider.")
        }
        let key = try NovaAccountStore.shared.providerAPIKey(for: configuration.provider)
        if configuration.provider.requiresAPIKey && (key?.isEmpty ?? true) {
            throw NovaAPIError.providerConfiguration("Add an API key in Preferences before chatting with this provider.")
        }

        let url = try providerEndpoint(configuration, suffix: "chat/completions")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.setValue("Caelvyr/2", forHTTPHeaderField: "User-Agent")
        if let key, !key.isEmpty { request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        request.timeoutInterval = 180
        let openAIMessages = messages.enumerated().map { index, message in
            NovaAPIMessage(role: index == 0 && message.role == "assistant" ? "system" : message.role, content: message.content)
        }
        request.httpBody = try JSONEncoder().encode(OpenAICompatibleChatRequest(model: model, messages: openAIMessages))

        let (bytes, response) = try await NovaNetworkSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else { throw NovaAPIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            var errorData = Data()
            for try await byte in bytes {
                errorData.append(byte)
                if errorData.count >= 8192 { break }
            }
            let object = try? JSONSerialization.jsonObject(with: errorData) as? [String: Any]
            let nestedError = object?["error"] as? [String: Any]
            let detail = nestedError?["message"] as? String
                ?? object?["error"] as? String
                ?? String(data: errorData, encoding: .utf8)
                ?? "The provider returned an error."
            throw NovaAPIError.httpStatus(http.statusCode, detail)
        }

        var line = Data()
        for try await byte in bytes {
            try Task.checkCancellation()
            if byte == 10 {
                if try consumeOpenAIEventLine(line, onText: onText) { return }
                line.removeAll(keepingCapacity: true)
            } else {
                line.append(byte)
            }
        }
        if !line.isEmpty { _ = try consumeOpenAIEventLine(line, onText: onText) }
    }

    private func consumeOpenAIEventLine(
        _ data: Data,
        onText: @escaping @MainActor (String) -> Void
    ) throws -> Bool {
        var line = data
        if line.last == 13 { line.removeLast() }
        guard let text = String(data: line, encoding: .utf8), text.hasPrefix("data:") else { return false }
        let payload = text.dropFirst(5).trimmingCharacters(in: .whitespaces)
        if payload == "[DONE]" { return true }
        guard let json = payload.data(using: .utf8) else { return false }
        if let object = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
           let errorValue = object["error"] {
            let nested = errorValue as? [String: Any]
            let message = nested?["message"] as? String ?? errorValue as? String ?? "The provider reported a streaming error."
            throw NovaAPIError.providerConfiguration(message)
        }
        guard let chunk = try? JSONDecoder().decode(OpenAICompatibleStreamChunk.self, from: json),
              let content = chunk.choices?.first?.delta?.content,
              !content.isEmpty else { return false }
        onText(content)
        return false
    }

    private func providerEndpoint(_ configuration: AIProviderConfiguration, suffix: String) throws -> URL {
        let base = configuration.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let components = URLComponents(string: base),
              let scheme = components.scheme?.lowercased(),
              let host = components.host?.lowercased(),
              components.user == nil, components.password == nil,
              components.query == nil, components.fragment == nil else {
            throw NovaAPIError.providerConfiguration("Enter a valid provider base URL in Preferences.")
        }
        let isLocalhost = ["localhost", "127.0.0.1", "::1"].contains(host)
        guard scheme == "https" || (scheme == "http" && isLocalhost),
              let url = URL(string: base + "/" + suffix) else {
            throw NovaAPIError.providerConfiguration("Provider URLs must use HTTPS. HTTP is allowed only for localhost Ollama.")
        }
        return url
    }

    private func ollamaModelsEndpoint(_ configuration: AIProviderConfiguration) throws -> URL {
        let modelsURL = try providerEndpoint(configuration, suffix: "models")
        guard var components = URLComponents(url: modelsURL, resolvingAgainstBaseURL: false) else {
            throw NovaAPIError.providerConfiguration("Enter a valid local Ollama URL in Preferences.")
        }
        var path = components.path
        if path.hasSuffix("/models") { path.removeLast("/models".count) }
        if path.lowercased().hasSuffix("/v1") { path.removeLast("/v1".count) }
        components.path = path.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/api/tags"
        guard let url = components.url else {
            throw NovaAPIError.providerConfiguration("Enter a valid local Ollama URL in Preferences.")
        }
        return url
    }

    private func streamV8(
        messages: [NovaAPIMessage],
        accessToken: String,
        onText: @escaping @MainActor (String) -> Void
    ) async throws {
        var request = URLRequest(url: apiURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 180
        request.httpBody = try JSONEncoder().encode(NovaChatRequest(messages: messages))

        let (bytes, response) = try await NovaNetworkSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw NovaAPIError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            var errorData = Data()
            for try await byte in bytes {
                errorData.append(byte)
                if errorData.count >= 8192 { break }
            }
            let rawDetail = String(data: errorData, encoding: .utf8) ?? "The NOVA V8 API returned an error."
            let detail = (try? JSONDecoder().decode(GatewayErrorResponse.self, from: errorData).error) ?? rawDetail
            throw NovaAPIError.httpStatus(http.statusCode, detail)
        }

        // Flush small chunks for a responsive typing effect without splitting UTF-8 characters.
        var buffer = Data()
        for try await byte in bytes {
            try Task.checkCancellation()
            buffer.append(byte)
            if buffer.count >= 8 || byte == 10 {
                let safeCount = Self.completeUTF8PrefixLength(in: buffer)
                if safeCount > 0 {
                    let prefix = buffer.prefix(safeCount)
                    let piece = String(decoding: prefix, as: UTF8.self)
                    buffer.removeFirst(safeCount)
                    if !piece.isEmpty { onText(piece) }
                }
            }
        }
        if !buffer.isEmpty {
            onText(String(decoding: buffer, as: UTF8.self))
        }
    }

    private static func isConnectivityFailure(_ error: Error) -> Bool {
        let urlError = error as NSError
        return urlError.domain == NSURLErrorDomain
            && [
                NSURLErrorCannotFindHost,
                NSURLErrorDNSLookupFailed,
                NSURLErrorCannotConnectToHost,
                NSURLErrorNetworkConnectionLost,
                NSURLErrorTimedOut,
                NSURLErrorNotConnectedToInternet,
                NSURLErrorSecureConnectionFailed,
            ].contains(urlError.code)
    }

    private static func completeUTF8PrefixLength(in data: Data) -> Int {
        guard !data.isEmpty else { return 0 }
        let bytes = [UInt8](data)
        var leadIndex = bytes.count - 1
        while leadIndex > 0 && (bytes[leadIndex] & 0xC0) == 0x80 {
            leadIndex -= 1
        }
        let lead = bytes[leadIndex]
        let expectedLength: Int
        if lead < 0x80 { expectedLength = 1 }
        else if (lead & 0xE0) == 0xC0 { expectedLength = 2 }
        else if (lead & 0xF0) == 0xE0 { expectedLength = 3 }
        else if (lead & 0xF8) == 0xF0 { expectedLength = 4 }
        else { expectedLength = 1 }
        let availableFromLead = bytes.count - leadIndex
        if availableFromLead < expectedLength { return leadIndex }
        return bytes.count
    }
}

private struct NovaChatRequest: Encodable {
    let messages: [NovaAPIMessage]
}

private struct OpenAICompatibleChatRequest: Encodable {
    let model: String
    let messages: [NovaAPIMessage]
    let stream = true
}

private struct OpenAICompatibleStreamChunk: Decodable {
    struct Choice: Decodable {
        struct Delta: Decodable { let content: String? }
        let delta: Delta?
    }
    let choices: [Choice]?
}

private struct GatewayErrorResponse: Decodable {
    let error: String?
}

enum NovaAPIError: LocalizedError {
    case invalidResponse
    case connectionUnavailable
    case providerConfiguration(String)
    case httpStatus(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Caelvyr received an invalid response."
        case .connectionUnavailable:
            return "Couldn’t reach the Caelvyr servers. Check your internet connection and try again."
        case let .providerConfiguration(message):
            return message
        case let .httpStatus(code, detail):
            let trimmed = detail.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Caelvyr request failed (HTTP \(code))." : "Caelvyr request failed (HTTP \(code)): \(trimmed.prefix(450))"
        }
    }
}
