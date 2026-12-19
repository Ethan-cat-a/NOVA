import SwiftUI

enum CaelvyrTheme {
    static let canvas = Color.white
    static let ink = Color(white: 17 / 255)
    static let control = Color(.sRGB, red: 247 / 255, green: 245 / 255, blue: 255 / 255)
    static let violet = Color(.sRGB, red: 124 / 255, green: 58 / 255, blue: 237 / 255)
    static let lavender = Color(.sRGB, red: 237 / 255, green: 233 / 255, blue: 254 / 255)
    static let glow = Color(.sRGB, red: 168 / 255, green: 85 / 255, blue: 247 / 255)
    static let deepViolet = Color(.sRGB, red: 91 / 255, green: 33 / 255, blue: 182 / 255)
    static let secondaryInk = Color(.sRGB, red: 102 / 255, green: 96 / 255, blue: 122 / 255)
    static let rule = violet.opacity(0.16)
    static let action = LinearGradient(colors: [violet, deepViolet],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
    static let wash = LinearGradient(colors: [control, canvas, canvas],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)
}

extension View {
    // The selection panel's lavender edge, with a white interior for long text.
    func caelvyrCard(radius: CGFloat = 18, highlighted: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .circular)
        return background(CaelvyrTheme.wash, in: shape)
            .overlay(shape.strokeBorder(CaelvyrTheme.violet.opacity(highlighted ? 0.55 : 0.22)))
    }

    func caelvyrPanel() -> some View {
        tint(CaelvyrTheme.violet)
            .background(alignment: .top) {
                LinearGradient(colors: [CaelvyrTheme.lavender.opacity(0.82), CaelvyrTheme.canvas],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 108)
            }
            .background(CaelvyrTheme.canvas)
    }

    func caelvyrPill() -> some View {
        foregroundStyle(CaelvyrTheme.deepViolet)
            .background(CaelvyrTheme.lavender, in: Capsule())
            .contentShape(Capsule())
    }
}

struct LavenderButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 11)
            .frame(minHeight: 28)
            .caelvyrPill()
            .opacity(enabled ? (configuration.isPressed ? 0.72 : 1) : 0.52)
    }
}

struct CaelvyrRule: View {
    var body: some View {
        Rectangle().fill(CaelvyrTheme.rule).frame(height: 1).accessibilityHidden(true)
    }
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
        let pressed = contrast == .increased || configuration.isPressed
        return configuration.label
            .foregroundStyle(.white)
            .background {
                if stopping {
                    shape.fill(CaelvyrTheme.ink)
                } else if pressed {
                    shape.fill(CaelvyrTheme.deepViolet)
                } else {
                    shape.fill(CaelvyrTheme.action)
                }
            }
            .contentShape(shape)
            .shadow(color: active ? CaelvyrTheme.violet.opacity(0.22) : .clear, radius: 4, y: 2)
            .opacity(enabled ? (stopping && configuration.isPressed ? 0.7 : 1) : 0.42)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: active)
    }
}

struct ModeLabel: View {
    static let width: CGFloat = 190
    let mode: NovaMode
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: mode.symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 23, height: 23)
                .background(CaelvyrTheme.action, in: Circle())
            Text(mode.title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(CaelvyrTheme.deepViolet)
                .lineLimit(1)
                .fixedSize()
            Spacer(minLength: 0)
            Image(systemName: "chevron.down")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(CaelvyrTheme.deepViolet)
        }
        .padding(.leading, 6).padding(.trailing, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 35)
        .background(CaelvyrTheme.lavender.opacity(hovering ? 1 : 0.65), in: Capsule())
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
