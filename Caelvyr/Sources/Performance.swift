import SwiftUI
import Darwin

// One timer per burst. A slow stream shouldn't wait another full interval
// after the provider has already kept us waiting.
@MainActor
final class StreamBatch {
    private(set) var pending = ""
    private var timer: Task<Void, Never>?
    private var lastPublication: UInt64?

    static func wait(bytes: Int, elapsed: UInt64) -> UInt64 {
        let interval: UInt64 = bytes < 2_000 ? 16_000_000 : bytes < 8_000 ? 32_000_000 : 48_000_000
        return interval > elapsed ? interval - elapsed : 0
    }

    func append(_ chunk: String, bytes: Int, publish: @escaping @MainActor (String) -> Void) {
        guard !chunk.isEmpty else { return }
        pending.append(chunk)
        guard timer == nil else { return }
        let now = DispatchTime.now().uptimeNanoseconds
        let delay = lastPublication.map { Self.wait(bytes: bytes, elapsed: now - $0) } ?? 0
        if delay == 0 {
            publish(drain())
            return
        }
        timer = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: delay) } catch { return }
            guard let self, !Task.isCancelled else { return }
            publish(self.drain())
        }
    }

    func drain() -> String {
        timer?.cancel()
        timer = nil
        if !pending.isEmpty { lastPublication = DispatchTime.now().uptimeNanoseconds }
        defer { pending = "" }
        return pending
    }

    func reset() {
        _ = drain()
        lastPublication = nil
    }
}

@MainActor
final class PerformanceStats: ObservableObject {
    static let shared = PerformanceStats()
    struct Transport {
        let reused: Bool
        let tlsMS: Int?
        let firstByteMS: Int?
    }

    @Published private(set) var firstTextMS: Int?
    @Published var transport: Transport?

    func timed(_ deliver: @escaping @MainActor (String) -> Void) -> @MainActor (String) -> Void {
        let start = DispatchTime.now().uptimeNanoseconds
        var awaitingText = true
        return { [weak self] text in
            if awaitingText && !text.isEmpty {
                awaitingText = false
                self?.firstTextMS = Int((DispatchTime.now().uptimeNanoseconds - start) / 1_000_000)
            }
            deliver(text)
        }
    }

    static func memoryMB() -> Int? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return Int(info.phys_footprint / 1_000_000)
    }
}

struct PerformanceDetails: View {
    @ObservedObject var stats: PerformanceStats
    @State private var expanded = false
    @State private var memory: Int?

    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            VStack(alignment: .leading, spacing: 7) {
                LabeledContent("First reply text", value: duration(stats.firstTextMS))
                LabeledContent("First network byte", value: duration(stats.transport?.firstByteMS))
                LabeledContent("TLS handshake", value: stats.transport?.reused == true ? "Reused connection" : duration(stats.transport?.tlsMS))
                HStack {
                    Text("App memory")
                    Spacer()
                    Text(memory.map { "\($0) MB" } ?? "—")
                    Button { memory = PerformanceStats.memoryMB() } label: {
                        Image(systemName: "arrow.clockwise")
                    }.accessibilityLabel("Refresh memory usage")
                }
                Text("First text measures the most recent reply from request start. Network times cover the last completed chat connection. These measurements stay on this Mac for this session.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.callout).monospacedDigit()
            .padding(.vertical, 5)
        } label: {
            Label("Performance", systemImage: "gauge.with.dots.needle.50percent")
        }
        .onChange(of: expanded) { if $0 { memory = PerformanceStats.memoryMB() } }
    }

    private func duration(_ value: Int?) -> String {
        value.map { $0 == 0 ? "<1 ms" : "\($0) ms" } ?? "—"
    }
}

enum InterruptedReply {
    static let instruction = "Continue the interrupted answer from the exact point where it ends. Output only the remaining text, including any needed spacing. Do not repeat the answer or use tools."
}
