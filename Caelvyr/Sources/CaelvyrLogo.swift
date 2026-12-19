import SwiftUI

// Artwork lives in a 100-point square. The menu template and Dock assets
// share the same silhouette as the live avatar.
struct CaelvyrMark: View {
    let size: CGFloat
    var monochrome = false
    var active = false
    var blinking = false

    private var comet: Path {
        var p = Path()
        p.move(to: CGPoint(x: 10, y: 81))
        p.addCurve(to: CGPoint(x: 20, y: 47), control1: CGPoint(x: 20, y: 68), control2: CGPoint(x: 17, y: 61))
        p.addCurve(to: CGPoint(x: 58, y: 19), control1: CGPoint(x: 24, y: 26), control2: CGPoint(x: 44, y: 17))
        p.addCurve(to: CGPoint(x: 77, y: 40), control1: CGPoint(x: 64, y: 20), control2: CGPoint(x: 58, y: 34))
        p.addQuadCurve(to: CGPoint(x: 81, y: 45), control: CGPoint(x: 81, y: 41))
        p.addCurve(to: CGPoint(x: 56, y: 79), control1: CGPoint(x: 83, y: 59), control2: CGPoint(x: 75, y: 75))
        p.addCurve(to: CGPoint(x: 12, y: 85), control1: CGPoint(x: 41, y: 82), control2: CGPoint(x: 33, y: 76))
        p.addQuadCurve(to: CGPoint(x: 10, y: 81), control: CGPoint(x: 7, y: 87))
        p.closeSubpath()
        return p.applying(CGAffineTransform(scaleX: size / 100, y: size / 100))
    }

    // Cut the eyes out of the template so the system can recolor the whole mark.
    private var template: Path {
        var p = comet
        let transform = CGAffineTransform(translationX: size * 0.528, y: size * 0.49)
            .rotated(by: -14 * .pi / 180)
            .scaledBy(x: size / 100, y: size / 100)
        for x: CGFloat in [-15, 4] {
            let eye = CGRect(x: x, y: -11, width: 11, height: 22)
            p.addPath(Capsule().path(in: eye), transform: transform)
        }
        return p
    }

    var body: some View {
        ZStack {
            if monochrome {
                template.fill(.white, style: FillStyle(eoFill: true))
            } else {
                comet.fill(LinearGradient(stops: [
                    .init(color: .white, location: 0.45),
                    .init(color: Color(red: 0.88, green: 0.82, blue: 1), location: 0.86),
                    .init(color: .white, location: 1)
                ], startPoint: .top, endPoint: .bottom))
                .shadow(color: .indigo.opacity(0.55), radius: size * 0.03, y: size * 0.035)
                HStack(spacing: size * 0.085) {
                    ForEach(0..<2, id: \.self) { _ in
                        Capsule().frame(width: size * 0.105, height: size * 0.21)
                    }
                }
                .foregroundStyle(active ? Color(red: 0.46, green: 0.11, blue: 1) : Color(red: 0.13, green: 0.03, blue: 0.34))
                .shadow(color: active ? .purple.opacity(0.65) : .clear, radius: size * 0.06)
                .scaleEffect(y: blinking ? 0.18 : 1)
                .rotationEffect(.degrees(-14))
                .offset(x: size * 0.028, y: -size * 0.01)
            }
            CometSpark()
                .fill(.white)
                .frame(width: size * 0.27, height: size * 0.29)
                .offset(x: size * 0.28, y: -size * 0.278)
        }
        .frame(width: size, height: size)
        .compositingGroup()
        .accessibilityHidden(true)
    }
}

struct CometSpark: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0.45, y: 0.05))
        for _ in 0..<4 {
            p.addQuadCurve(to: CGPoint(x: 0.55, y: 0.05), control: CGPoint(x: 0.5, y: -0.05))
            p.addCurve(to: CGPoint(x: 0.95, y: 0.45), control1: CGPoint(x: 0.62, y: 0.31), control2: CGPoint(x: 0.69, y: 0.38))
            p = p.applying(CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: 1))
        }
        p.closeSubpath()
        return p.applying(CGAffineTransform(a: rect.width, b: 0, c: 0, d: rect.height, tx: rect.minX, ty: rect.minY))
    }
}

struct CaelvyrLogo: View {
    let size: CGFloat
    var active = false
    var blinking = false

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
        ZStack {
            tile.fill(LinearGradient(colors: [
                Color(red: 0.63, green: 0.48, blue: 1),
                Color(red: 0.4, green: 0.09, blue: 0.98),
                Color(red: 0.1, green: 0.015, blue: 0.36)
            ], startPoint: .topLeading, endPoint: .bottomTrailing))
            tile.fill(RadialGradient(colors: [.pink.opacity(0.48), .clear],
                                     center: UnitPoint(x: 0.82, y: 0.12), startRadius: 0, endRadius: size * 0.53))
            tile.fill(RadialGradient(colors: [.cyan.opacity(0.68), .clear],
                                     center: UnitPoint(x: 0, y: 0.95), startRadius: 0, endRadius: size * 0.55))
            tile.strokeBorder(LinearGradient(colors: [.white.opacity(0.52), .white.opacity(0.04), .black.opacity(0.18)],
                                             startPoint: .top, endPoint: .bottom), lineWidth: size * 0.013)
            CaelvyrMark(size: size, active: active, blinking: blinking)
        }
        .frame(width: size, height: size)
    }
}
