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
}

@MainActor
final class NovaAPIClient {
    static let shared = NovaAPIClient()

    private let localGPUHealthURL = URL(string: "http://127.0.0.1:6006/health")!
    private let gatewayURLs = [
        URL(string: "https://nova-v8.vercel.app/api/chat")!,
        URL(string: "https://nova-copilot-gateway.vercel.app/api/chat")!
    ]
    // AutoDL stays private. A local SSH tunnel forwards the instance's port 6006 here.
    private let localGPUChatURL = URL(string: "http://127.0.0.1:6006/v1/chat/completions")!
    private let localGPUModelsURL = URL(string: "http://127.0.0.1:6006/v1/models")!
    private let defaultLocalGPUModel = "Qwen4-35B-A3B-GGUF"
    private var localGPUModel = "Qwen4-35B-A3B-GGUF"
    private var localGPUAvailable = false
    private(set) var lastProviderLabel = "Vercel/OpenRouter"

    private init() {}

    func healthCheck() async throws -> NovaHealthResponse {
        localGPUAvailable = false
        if NovaAccountStore.shared.isOwner {
            var localRequest = URLRequest(url: localGPUHealthURL)
            localRequest.httpMethod = "GET"
            localRequest.cachePolicy = .reloadIgnoringLocalCacheData
            localRequest.timeoutInterval = 3
            if let (_, response) = try? await NovaNetworkSession.shared.data(for: localRequest),
               let http = response as? HTTPURLResponse,
               (200..<300).contains(http.statusCode) {
                localGPUModel = await discoverLocalGPUModel() ?? defaultLocalGPUModel
                localGPUAvailable = true
                lastProviderLabel = "Local GPU"
                return NovaHealthResponse(ok: true, keyConfigured: true, model: localGPUModel, upstream: "Local GPU")
            }
        }

        lastProviderLabel = "Vercel/OpenRouter"
        var lastError: Error?
        for (index, url) in gatewayURLs.enumerated() {
            do {
                var request = URLRequest(url: url)
                request.httpMethod = "GET"
                request.cachePolicy = .reloadIgnoringLocalCacheData
                request.timeoutInterval = 12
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
                lastError = error
                guard index < gatewayURLs.count - 1, shouldRetryGateway(after: error) else {
                    throw error
                }
            }
        }
        throw lastError ?? NovaAPIError.invalidResponse
    }

    /// Uses the private local GPU for eligible owner requests, then the authenticated gateway as fallback.
    func stream(messages: [NovaAPIMessage], onText: @escaping @MainActor (String) -> Void) async throws {
        if shouldUseLocalGPU(messages: messages) {
            lastProviderLabel = "Local GPU"
            var localTextWasEmitted = false
            do {
                try await streamLocalGPU(messages: messages) { piece in
                    localTextWasEmitted = true
                    onText(piece)
                }
                return
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                if Task.isCancelled { throw CancellationError() }
                localGPUAvailable = false
                // A partial GPU reply cannot safely be retried through OpenRouter without
                // duplicating text. Fall back only if the local request failed pre-output.
                if localTextWasEmitted {
                    throw NovaAPIError.localGPUInterrupted
                }
            }
        }

        try await streamGateway(messages: messages, onText: onText)
    }

    private func streamGateway(messages: [NovaAPIMessage], onText: @escaping @MainActor (String) -> Void) async throws {
        lastProviderLabel = "Vercel/OpenRouter"
        let accessToken = try await NovaAccountStore.shared.accessTokenForRequest()
        var lastError: Error?
        for (index, url) in gatewayURLs.enumerated() {
            var emittedText = false
            do {
                try await streamGatewayAttempt(messages: messages, accessToken: accessToken, url: url) { piece in
                    if Self.containsVisibleText(piece) { emittedText = true }
                    onText(piece)
                }
                return
            } catch {
                if Task.isCancelled { throw CancellationError() }
                lastError = error
                guard !emittedText, index < gatewayURLs.count - 1, shouldRetryGateway(after: error) else {
                    throw error
                }
            }
        }
        throw lastError ?? NovaAPIError.invalidResponse
    }

    private func streamGatewayAttempt(
        messages: [NovaAPIMessage],
        accessToken: String,
        url: URL,
        onText: @escaping @MainActor (String) -> Void
    ) async throws {
        var request = URLRequest(url: url)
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
            let rawDetail = String(data: errorData, encoding: .utf8) ?? "The NOVA backend returned an error."
            let detail = (try? JSONDecoder().decode(GatewayErrorResponse.self, from: errorData).error) ?? rawDetail
            throw NovaAPIError.httpStatus(http.statusCode, detail)
        }

        // Flush small chunks for a responsive typing effect without splitting UTF-8 characters.
        var buffer = Data()
        var receivedVisibleText = false
        var leadingWhitespace = ""
        func emit(_ piece: String) {
            guard !piece.isEmpty else { return }
            if receivedVisibleText {
                onText(piece)
            } else if Self.containsVisibleText(piece) {
                receivedVisibleText = true
                onText(leadingWhitespace + piece)
                leadingWhitespace = ""
            } else {
                leadingWhitespace += piece
            }
        }

        for try await byte in bytes {
            try Task.checkCancellation()
            buffer.append(byte)
            if buffer.count >= 8 || byte == 10 {
                let safeCount = Self.completeUTF8PrefixLength(in: buffer)
                if safeCount > 0 {
                    let prefix = buffer.prefix(safeCount)
                    let piece = String(decoding: prefix, as: UTF8.self)
                    buffer.removeFirst(safeCount)
                    emit(piece)
                }
            }
        }
        if !buffer.isEmpty {
            emit(String(decoding: buffer, as: UTF8.self))
        }
        guard receivedVisibleText else { throw NovaAPIError.emptyResponse }
    }

    private func shouldRetryGateway(after error: Error) -> Bool {
        if let apiError = error as? NovaAPIError {
            switch apiError {
            case let .httpStatus(code, _):
                return code == 408 || code == 429 || code >= 500
            case .emptyResponse:
                return true
            case .invalidResponse, .localGPUInterrupted:
                return false
            }
        }
        guard let urlError = error as? URLError else { return false }
        return [
            .cannotFindHost,
            .dnsLookupFailed,
            .cannotConnectToHost,
            .networkConnectionLost,
            .notConnectedToInternet,
            .timedOut,
            .secureConnectionFailed,
            .cannotLoadFromNetwork
        ].contains(urlError.code)
    }

    private func shouldUseLocalGPU(messages: [NovaAPIMessage]) -> Bool {
        // Local inference is reserved for the owner account. Other accounts continue
        // through the authenticated gateway, which enforces NOVA's per-user limits.
        guard NovaAccountStore.shared.isOwner else { return false }
        guard localGPUAvailable else { return false }
        guard let mode = localResponseMode(messages: messages) else { return false }
        // CS Agent needs NOVA's server-side tools, so keep it on the hosted route.
        return mode == "fast" || mode == "thinker" || mode == "hardthinker"
    }

    private func discoverLocalGPUModel() async -> String? {
        var request = URLRequest(url: localGPUModelsURL)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 3
        guard let (data, response) = try? await NovaNetworkSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let models = try? JSONDecoder().decode(LocalGPUModelsResponse.self, from: data),
              let model = models.data?.first?.id?.trimmingCharacters(in: .whitespacesAndNewlines),
              !model.isEmpty else { return nil }
        return model
    }

    private func localResponseMode(messages: [NovaAPIMessage]) -> String? {
        let instructions = messages.first(where: { $0.role == "assistant" || $0.role == "system" })?.content ?? ""
        guard let match = instructions.range(of: #"Active response mode\s*\(([^)]+)\)"#, options: .regularExpression) else { return nil }
        return String(instructions[match])
            .replacingOccurrences(of: #"^Active response mode\s*\("#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\)$"#, with: "", options: .regularExpression)
            .lowercased()
            .filter { $0.isLetter }
    }

    private func streamLocalGPU(messages: [NovaAPIMessage], onText: @escaping @MainActor (String) -> Void) async throws {
        let mode = localResponseMode(messages: messages) ?? "fast"
        let normalizedMessages = messages.enumerated().map { index, message in
            NovaAPIMessage(role: index == 0 && message.role == "assistant" ? "system" : message.role, content: message.content)
        }
        var request = URLRequest(url: localGPUChatURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 60
        request.httpBody = try JSONEncoder().encode(LocalGPUChatRequest(
            model: localGPUModel,
            messages: normalizedMessages,
            stream: true,
            chatTemplateKwargs: ["enable_thinking": mode != "fast"]
        ))

        let (bytes, response) = try await NovaNetworkSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw NovaAPIError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            var errorData = Data()
            for try await byte in bytes {
                try Task.checkCancellation()
                errorData.append(byte)
                if errorData.count >= 8192 { break }
            }
            let detail = String(data: errorData, encoding: .utf8) ?? "Local GPU returned an error."
            throw NovaAPIError.httpStatus(http.statusCode, detail)
        }

        lastProviderLabel = "Local GPU"
        var receivedContent = false
        var completed = false
        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard line.hasPrefix("data:") else { continue }
            let dataText = String(line.dropFirst("data:".count)).trimmingCharacters(in: .whitespacesAndNewlines)
            if dataText == "[DONE]" {
                completed = true
                break
            }
            guard let data = dataText.data(using: .utf8),
                  let event = try? JSONDecoder().decode(LocalGPUChatChunk.self, from: data),
                  let text = event.choices?.first?.delta?.content,
                  !text.isEmpty else { continue }
            receivedContent = true
            onText(text)
        }
        guard receivedContent && completed else {
            throw NovaAPIError.invalidResponse
        }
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

    private static func containsVisibleText(_ text: String) -> Bool {
        text.unicodeScalars.contains { !CharacterSet.whitespacesAndNewlines.contains($0) }
    }
}

private struct NovaChatRequest: Encodable {
    let messages: [NovaAPIMessage]
}

private struct LocalGPUChatRequest: Encodable {
    let model: String
    let messages: [NovaAPIMessage]
    let stream: Bool
    let chatTemplateKwargs: [String: Bool]

    enum CodingKeys: String, CodingKey {
        case model, messages, stream
        case chatTemplateKwargs = "chat_template_kwargs"
    }
}

private struct LocalGPUChatChunk: Decodable {
    struct Choice: Decodable {
        struct Delta: Decodable {
            let content: String?
        }
        let delta: Delta?
    }
    let choices: [Choice]?
}

private struct LocalGPUModelsResponse: Decodable {
    struct Model: Decodable {
        let id: String?
    }
    let data: [Model]?
}

private struct GatewayErrorResponse: Decodable {
    let error: String?
}

enum NovaAPIError: LocalizedError {
    case invalidResponse
    case emptyResponse
    case localGPUInterrupted
    case httpStatus(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Nova V8 returned an invalid response."
        case .emptyResponse:
            return "Nova V8 returned no reply text from either gateway. Please try again shortly."
        case .localGPUInterrupted:
            return "The local NOVA GPU connection stopped mid-reply. Retry once the GPU server is available."
        case let .httpStatus(code, detail):
            let trimmed = detail.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Nova V8 request failed (HTTP \(code))." : "Nova V8 request failed (HTTP \(code)): \(trimmed.prefix(450))"
        }
    }
}
