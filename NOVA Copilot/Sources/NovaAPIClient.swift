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

    // Prefer the original NOVA V8 API address. Keep the Caelvyr gateway as a
    // fallback so existing chats continue to work if the original host is down.
    private let gatewayURLs = [
        URL(string: "https://nova-v8.vercel.app/api/chat")!,
        URL(string: "https://nova-copilot-gateway.vercel.app/api/chat")!
    ]

    private init() {}

    func healthCheck() async throws -> NovaHealthResponse {
        for (index, url) in gatewayURLs.enumerated() {
            var request = URLRequest(url: url)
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
                guard Self.shouldTryNextGateway(after: error) else { throw error }
                if index == gatewayURLs.count - 1 {
                    if Self.isConnectivityFailure(error) { throw NovaAPIError.connectionUnavailable }
                    throw error
                }
            }
        }
        throw NovaAPIError.connectionUnavailable
    }

    /// Streams through the authenticated original NOVA V8 API, with the Caelvyr gateway as backup.
    /// The model credential remains on the server.
    func stream(messages: [NovaAPIMessage], onText: @escaping @MainActor (String) -> Void) async throws {
        let accessToken = try await NovaAccountStore.shared.accessTokenForRequest()
        for (index, url) in gatewayURLs.enumerated() {
            var emittedText = false
            do {
                try await streamGatewayAttempt(messages: messages, accessToken: accessToken, url: url) { piece in
                    emittedText = true
                    onText(piece)
                }
                return
            } catch {
                if Task.isCancelled { throw CancellationError() }
                guard !emittedText, Self.shouldTryNextGateway(after: error) else { throw error }
                if index == gatewayURLs.count - 1 {
                    if Self.isConnectivityFailure(error) { throw NovaAPIError.connectionUnavailable }
                    throw error
                }
            }
        }
        throw NovaAPIError.connectionUnavailable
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
            let rawDetail = String(data: errorData, encoding: .utf8) ?? "The Caelvyr backend returned an error."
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

    private static func shouldTryNextGateway(after error: Error) -> Bool {
        if let apiError = error as? NovaAPIError {
            if case let .httpStatus(status, _) = apiError {
                return status == 404 || (500...599).contains(status)
            }
        }
        return isConnectivityFailure(error)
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

private struct GatewayErrorResponse: Decodable {
    let error: String?
}

enum NovaAPIError: LocalizedError {
    case invalidResponse
    case connectionUnavailable
    case httpStatus(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Caelvyr received an invalid response."
        case .connectionUnavailable:
            return "Couldn’t reach the Caelvyr servers. Check your internet connection and try again."
        case let .httpStatus(code, detail):
            let trimmed = detail.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Caelvyr request failed (HTTP \(code))." : "Caelvyr request failed (HTTP \(code)): \(trimmed.prefix(450))"
        }
    }
}
