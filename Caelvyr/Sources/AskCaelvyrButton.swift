import SwiftUI

struct AskCaelvyrButton: View {
    var compact = false
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @State private var hovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: compact ? 9 : 15, style: .continuous)
        let charged = hovered && !reduceMotion
        Button(action: action) {
            Group {
                if compact {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 16, weight: .bold))
                        .rotationEffect(.degrees(charged ? 10 : 0))
                        .frame(width: 29, height: 29)
                } else {
                    HStack(spacing: 9) {
                        CaelvyrMark(size: 40, monochrome: true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Ask Caelvyr")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                            Text("Explain copied text")
                                .font(.system(size: 11, weight: .medium))
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .bold))
                            .frame(width: 28, height: 28)
                            .background(.white.opacity(0.17), in: Circle())
                            .overlay(Circle().strokeBorder(.white.opacity(0.38)))
                            .offset(x: charged ? 1 : 0, y: charged ? -1 : 0)
                    }
                    .padding(.leading, 10)
                    .padding(.trailing, 15)
                    .padding(.vertical, 12)
                }
            }
            .foregroundStyle(.white)
            .background {
                ZStack(alignment: .trailing) {
                    LinearGradient(colors: [Color(red: 0.21, green: 0.045, blue: 0.55),
                                            CaelvyrTheme.deepViolet, CaelvyrTheme.violet, CaelvyrTheme.glow],
                                   startPoint: .leading, endPoint: .trailing)
                    if !compact {
                        GeometryReader { space in
                            if space.size.width >= 260 {
                                AskLightning(charged: charged)
                                    .frame(width: 148)
                                    .offset(x: space.size.width - 148)
                                    .frame(width: space.size.width, alignment: .leading)
                                    .mask {
                                        LinearGradient(colors: [.clear, .white],
                                                       startPoint: UnitPoint(x: 164 / space.size.width, y: 0),
                                                       endPoint: UnitPoint(x: 190 / space.size.width, y: 0))
                                    }
                            }
                        }
                    }
                    if contrast == .increased { Color.black.opacity(0.25) }
                }
                .clipShape(shape)
            }
            .overlay(shape.strokeBorder(.white.opacity(0.24)))
            .contentShape(shape)
            .shadow(color: CaelvyrTheme.violet.opacity(hovered ? 0.46 : 0.24),
                    radius: compact ? 4 : 8, y: compact ? 1 : 3)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: hovered)
        .accessibilityLabel("Ask Caelvyr about copied text")
        .help("Ask Caelvyr about copied text in a streaming answer bubble")
    }
}

// A short surge on hover keeps the idle view static, even in the drawer.
private struct AskLightning: View {
    let charged: Bool

    var body: some View {
        ZStack {
            RadialGradient(colors: [.pink.opacity(0.56), .clear],
                           center: UnitPoint(x: charged ? 0.78 : 0.50, y: 1), startRadius: 0, endRadius: 69)
            Path { p in
                p.move(to: CGPoint(x: 0, y: 68))
                p.addLine(to: CGPoint(x: 67, y: 41))
                p.addLine(to: CGPoint(x: 53, y: 39))
                p.addLine(to: CGPoint(x: 93, y: 19))
                p.addLine(to: CGPoint(x: 84, y: 17))
                p.addLine(to: CGPoint(x: 134, y: -4))
            }
            .stroke(LinearGradient(colors: [.clear, .white, .white.opacity(0.3)],
                                   startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: charged ? 2 : 1.3, lineJoin: .round))
            .shadow(color: .white, radius: charged ? 5 : 2)
            .offset(x: charged ? 8 : 0)
            CometSpark().fill(.white).frame(width: 11, height: 12)
                .scaleEffect(charged ? 1.35 : 1)
                .offset(x: -17, y: -15)
            CometSpark().fill(.white.opacity(0.82)).frame(width: 7, height: 8)
                .offset(x: 11, y: 11)
        }
        .accessibilityHidden(true)
    }
}
