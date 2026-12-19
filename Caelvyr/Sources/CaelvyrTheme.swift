import SwiftUI

enum CaelvyrTheme {
    static let canvas = Color.white
    static let ink = Color(white: 17 / 255)
    static let control = Color(white: 0.96)
    static let violet = Color(.sRGB, red: 124 / 255, green: 58 / 255, blue: 237 / 255)
    static let lavender = Color(.sRGB, red: 237 / 255, green: 233 / 255, blue: 254 / 255)
    static let glow = Color(.sRGB, red: 168 / 255, green: 85 / 255, blue: 247 / 255)
    static let deepViolet = Color(.sRGB, red: 91 / 255, green: 33 / 255, blue: 182 / 255)
}

// Keep the same shape and hit area as the original control, even when disabled.
struct SendActionStyle<S: Shape>: ButtonStyle {
    let shape: S
    var stopping = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    func makeBody(configuration: Configuration) -> some View {
        let active = enabled && !stopping
        let color = contrast == .increased || configuration.isPressed ? CaelvyrTheme.deepViolet : CaelvyrTheme.violet
        return configuration.label
            .foregroundStyle(.white)
            .background(active ? color : CaelvyrTheme.ink, in: shape)
            .contentShape(shape)
            .shadow(color: active ? CaelvyrTheme.violet.opacity(0.22) : .clear, radius: 4, y: 2)
            .opacity(enabled ? (stopping && configuration.isPressed ? 0.7 : 1) : 0.42)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: active)
    }
}

struct ModeLabel: View {
    let mode: NovaMode
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: mode.symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 23, height: 23)
                .background(CaelvyrTheme.violet, in: RoundedRectangle(cornerRadius: 7))
            Text(mode.title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(CaelvyrTheme.ink)
                .lineLimit(1)
            Spacer(minLength: 8)
            Image(systemName: "chevron.down")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(CaelvyrTheme.deepViolet)
        }
        .padding(.horizontal, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 35)
        .background(CaelvyrTheme.lavender.opacity(hovering ? 1 : 0.65), in: RoundedRectangle(cornerRadius: 9))
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
    }
}

// Animate only the halo. The symbol and its accessible label stay legible at every phase.
struct AgentActivityMark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false

    var body: some View {
        ZStack {
            Circle()
                .fill(CaelvyrTheme.glow.opacity(reduceMotion ? 0.15 : (expanded ? 0.06 : 0.28)))
                .scaleEffect(reduceMotion ? 1 : (expanded ? 1.15 : 0.74))
            Circle().fill(CaelvyrTheme.violet).frame(width: 7, height: 7)
        }
        .frame(width: 15, height: 15)
        .accessibilityHidden(true)
        .task(id: reduceMotion) {
            expanded = false
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                expanded = true
            }
        }
    }
}

struct VioletThinkingDots: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var raised = false

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(CaelvyrTheme.violet)
                    .frame(width: 4, height: 4)
                    .opacity(raised || reduceMotion ? 1 : 0.45)
                    .offset(y: raised && !reduceMotion ? -2 : 0)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.42)
                        .repeatForever(autoreverses: true).delay(Double(index) * 0.11), value: raised)
            }
        }
        .onAppear { raised = !reduceMotion }
        .onChange(of: reduceMotion) { raised = !$0 }
        .accessibilityLabel("Caelvyr is thinking")
    }
}
