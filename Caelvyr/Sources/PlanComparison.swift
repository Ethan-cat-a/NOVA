import SwiftUI

struct PlansButton: View {
    let compact: Bool
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: compact ? 3 : 6) {
                Image(systemName: "sparkles")
                    .rotationEffect(.degrees(hovered && !reduceMotion ? 16 : 0))
                Text(compact ? "Plans" : "Plans & billing")
            }
            .font(.system(size: compact ? 10 : 12, weight: .semibold))
            .fixedSize()
            .foregroundStyle(.white)
            .padding(.horizontal, compact ? 7 : 12)
            .frame(height: 29)
            .background(LinearGradient(colors: [CaelvyrTheme.deepViolet, CaelvyrTheme.violet,
                                                Color(red: 0.63, green: 0.25, blue: 0.92)],
                                       startPoint: .leading, endPoint: .trailing), in: Capsule())
            .overlay {
                if !reduceMotion {
                    GeometryReader { geo in
                        LinearGradient(colors: [.clear, .white.opacity(0.36), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: 30).rotationEffect(.degrees(18))
                            .offset(x: hovered ? geo.size.width + 6 : -36)
                            .animation(hovered ? .easeOut(duration: 0.46) : nil, value: hovered)
                    }
                    .clipShape(Capsule()).allowsHitTesting(false)
                }
            }
            .contentShape(Capsule())
            .shadow(color: CaelvyrTheme.violet.opacity(hovered ? 0.4 : 0.19),
                    radius: hovered ? 7 : 3, y: 2)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: hovered)
        .accessibilityLabel("Plans and billing")
        .help("Compare Free, Plus and Pro or check a payment")
    }
}

struct PlanComparison: View {
    let compact: Bool
    let audience: BillingAudience
    let catalog: CloudStorefront?
    let busy: Bool
    let activated: CloudPlan?
    var animateEntrance = true
    let select: (CloudPlan) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var layout: AnyLayout {
        compact ? AnyLayout(VStackLayout(spacing: 9)) : AnyLayout(HStackLayout(spacing: 16))
    }

    var body: some View {
        VStack(spacing: compact ? 14 : 28) {
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    if activated != nil {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(CaelvyrTheme.violet)
                            .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
                    }
                    Text(activated.map { "You’re on \($0.title)" } ?? "Choose your plan").tracking(-0.7)
                }
                .font(.system(size: compact ? 24 : 34, weight: .bold, design: .rounded))
                .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.72), value: activated)
                Text(activated == nil ? "One calendar month · Alipay · No auto-renewal" : "Access verified · No auto-renewal")
                    .font(.system(size: compact ? 12 : 14))
                    .foregroundStyle(CaelvyrTheme.secondaryInk)
            }
            .frame(maxWidth: .infinity)
            .background {
                if !compact { PlanOrbits(appeared: appeared || reduceMotion) }
            }
            layout {
                ForEach(Array(CloudPlan.allCases.enumerated()), id: \.element) { index, plan in
                    let visible = !animateEntrance || reduceMotion || appeared
                    PlanCard(plan: plan, offer: audience.offer(for: plan, catalog: catalog),
                             compact: compact, busy: busy) { select(plan) }
                        .opacity(visible ? 1 : 0)
                        .offset(y: visible ? 0 : 18)
                        .animation(reduceMotion ? nil : .spring(response: 0.46, dampingFraction: 0.84)
                            .delay(0.055 * Double(index)), value: appeared)
                }
            }
            .padding(.horizontal, compact ? 16 : 30)
            .frame(height: compact ? 430 : 338)
        }
        .onAppear { appeared = true }
    }
}

private struct PlanCard: View {
    let plan: CloudPlan
    let offer: PlanOffer
    let compact: Bool
    let busy: Bool
    let select: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovered = false

    private var pro: Bool { plan == .pro }
    private var plus: Bool { plan == .plus }
    private var moving: Bool { hovered && !reduceMotion }
    private var ink: Color { pro ? .white : CaelvyrTheme.ink }
    private var accent: Color { pro ? Color(red: 0.83, green: 0.77, blue: 1) : CaelvyrTheme.deepViolet }
    private var muted: Color { pro ? .white.opacity(0.8) : CaelvyrTheme.secondaryInk }
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: compact ? 17 : 23, style: .continuous) }

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 9 : 0) {
            if compact {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        title
                        price
                    }
                    .frame(width: 98, alignment: .leading)
                    .overlay(alignment: .trailing) {
                        PlanPlanet(plan: plan, lifted: moving)
                            .scaleEffect(0.35).frame(width: 35, height: 40)
                    }
                    features
                }
                .frame(maxHeight: .infinity)
            } else {
                title
                price.padding(.top, 14)
                Rectangle().fill(pro ? Color.white.opacity(0.18) : CaelvyrTheme.rule)
                    .frame(height: 1).padding(.vertical, 20)
                features
                Spacer(minLength: 8)
            }
            planAction
        }
        .padding(compact ? 13 : 21)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(ink)
        .background(alignment: .topTrailing) {
            if !compact {
                PlanPlanet(plan: plan, lifted: moving)
                    .offset(x: 3, y: -4)
            }
        }
        .background {
            if pro {
                LinearGradient(colors: [Color(red: 0.19, green: 0.13, blue: 0.34),
                                        Color(red: 0.085, green: 0.06, blue: 0.16)],
                               startPoint: .topTrailing, endPoint: .bottomLeading)
            } else if plus {
                LinearGradient(colors: [CaelvyrTheme.lavender, CaelvyrTheme.control, .white],
                               startPoint: .topTrailing, endPoint: .bottom)
            } else {
                Color.white
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(plus ? CaelvyrTheme.violet.opacity(0.75) : CaelvyrTheme.rule,
                                    lineWidth: plus ? 1.5 : 1))
        .shadow(color: (plus ? CaelvyrTheme.violet : CaelvyrTheme.ink)
            .opacity(hovered ? 0.17 : (plus ? 0.1 : 0.05)), radius: compact ? 5 : 13, y: 5)
        .offset(y: moving && !compact ? -4 : 0)
        .onHover { hovered = $0 }
        .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.8), value: hovered)
    }

    @State private var details = false
    private var title: some View {
        HStack(spacing: 4) {
            Text(plan.title).font(.system(size: compact ? 16 : 21, weight: .bold, design: .rounded))
                .foregroundStyle(plus ? CaelvyrTheme.deepViolet : ink)
            if plus || pro {
                Button { details = true } label: { Image(systemName: "info.circle").font(.caption) }
                    .buttonStyle(.plain).accessibilityLabel("Show all " + plan.title + " perks")
                    .popover(isPresented: $details) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(plan.title + " on Mac").font(.headline)
                            Text("Personalities, chat folders, icons, themes, backgrounds and an animated usage bar.")
                            if pro { Text("Also includes Prismatic, custom Agents, Deep Research and batch documents in Orbit.") }
                            Text("Open Preferences → Personalization to get started.").foregroundStyle(.secondary)
                        }.font(.callout).frame(width: 240, alignment: .leading).padding(16).foregroundStyle(.primary)
                    }
            }
        }
    }

    private var price: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text("¥\(plan.priceFen / 100)")
                .font(.system(size: compact ? 23 : 37, weight: .bold, design: .rounded))
                .tracking(-0.8)
            if !compact {
                Text(plan == .free ? "CNY" : "/ month")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(muted)
            }
        }
        .fixedSize()
        .accessibilityElement(children: .ignore).accessibilityLabel(plan.price)
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: compact ? 3 : 12) {
            ForEach(plan.benefits, id: \.self) { benefit in
                HStack(alignment: .firstTextBaseline, spacing: compact ? 6 : 9) {
                    Image(systemName: "checkmark")
                        .font(.system(size: compact ? 9 : 11, weight: .bold))
                        .foregroundStyle(accent).accessibilityHidden(true)
                    Text(benefit).font(.system(size: compact ? 11 : 13))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder private var planAction: some View {
        switch offer {
        case .unknown:
            status(busy ? "Checking…" : "Status unavailable")
        case .status(let text):
            status(text)
        case .current:
            status("Current plan")
        case .stayFree, .signIn, .resume, .buy:
            Button(action: select) {
                HStack(spacing: 7) {
                    Text(actionTitle)
                    if plan != .free {
                        Image(systemName: "arrow.right")
                            .offset(x: moving ? 2 : 0).accessibilityHidden(true)
                    }
                }
                .font(.system(size: compact ? 12 : 13, weight: .semibold))
                .frame(maxWidth: .infinity).frame(height: compact ? 31 : 39)
                .foregroundStyle(plus ? Color.white : CaelvyrTheme.ink)
                .background {
                    if plus { CaelvyrTheme.action }
                    else { Color.white }
                }
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(plan == .free ? CaelvyrTheme.rule : .clear))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain).disabled(busy)
            .opacity(busy ? 0.65 : 1)
        }
    }

    private var actionTitle: String {
        switch offer {
        case .signIn: return "Sign in for \(plan.title)"
        case .resume: return "Resume \(plan.title) checkout"
        case .buy: return "Get \(plan.title) with Alipay"
        default: return "Continue free"
        }
    }

    private func status(_ title: String) -> some View {
        HStack(spacing: 6) {
            if offer == .current { Image(systemName: "checkmark.circle.fill") }
            Text(title)
        }
        .font(.system(size: compact ? 12 : 13, weight: .semibold))
        .foregroundStyle(offer == .current ? accent : muted)
        .frame(maxWidth: .infinity).frame(height: compact ? 31 : 39)
        .background(ink.opacity(0.055), in: Capsule())
    }
}

// Open once with the sheet. No display link or repeating work while comparing plans.
private struct PlanOrbits: View {
    let appeared: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            arc
            Spacer()
            arc.scaleEffect(x: -1, y: 1)
        }
        .opacity(appeared ? 1 : 0)
        .scaleEffect(appeared ? 1 : 1.14)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.55), value: appeared)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var arc: some View {
        ZStack {
            ForEach(0..<3) { i in
                Ellipse()
                    .stroke(CaelvyrTheme.violet.opacity(0.16 - Double(i) * 0.035), lineWidth: 1)
                    .frame(width: 450, height: 70 + 26 * CGFloat(i))
                    .rotationEffect(.degrees(-12 + 5 * Double(i)))
                    .offset(x: -132, y: 30)
            }
            CometSpark().fill(CaelvyrTheme.glow).frame(width: 12, height: 12).offset(x: 62, y: -10)
            CometSpark().fill(CaelvyrTheme.violet.opacity(0.55)).frame(width: 7, height: 7).offset(x: 88, y: 9)
        }
        .frame(width: 250, height: 100)
        .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .leading, endPoint: .trailing))
        .mask(LinearGradient(colors: [.clear, .black, .black, .clear], startPoint: .top, endPoint: .bottom))
    }
}

// A moon, a ringed planet and an eclipse, drawn at display resolution.
private struct PlanPlanet: View {
    let plan: CloudPlan
    let lifted: Bool

    private var size: CGFloat { plan == .free ? 45 : 56 }
    private var palette: [Color] {
        switch plan {
        case .free: return [.white, Color(red: 0.8, green: 0.82, blue: 0.98), .indigo.opacity(0.65)]
        case .plus: return [.white, Color(red: 0.74, green: 0.52, blue: 1), CaelvyrTheme.violet, CaelvyrTheme.deepViolet]
        case .pro: return [CaelvyrTheme.violet, Color(red: 0.17, green: 0.1, blue: 0.32), Color(red: 0.06, green: 0.03, blue: 0.13)]
        }
    }

    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [CaelvyrTheme.glow.opacity(plan == .pro ? 0.95 : 0.25), .clear],
                                         center: .center, startRadius: plan == .pro ? 24 : 6, endRadius: 63))
                .frame(width: 126, height: 126)
            ZStack {
                if plan == .plus { ring }
                Circle().fill(RadialGradient(colors: palette, center: .topLeading,
                                              startRadius: 0, endRadius: size))
                    .frame(width: size, height: size)
                    .overlay {
                        if plan == .pro {
                            Circle().strokeBorder(LinearGradient(colors: [.white, .pink.opacity(0.65), .clear],
                                                                startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
                        }
                    }
                if plan == .plus {
                    ring.mask(Rectangle().offset(y: 12))
                }
            }
            .rotationEffect(.degrees(lifted ? -12 : -25))
            .offset(y: lifted ? -3 : 0)
            CometSpark().frame(width: 11, height: 11).offset(x: -36, y: -22)
            CometSpark().frame(width: 6, height: 6).offset(x: 31, y: 25)
            Circle().frame(width: 3, height: 3).offset(x: 27, y: -30)
            Circle().frame(width: 3, height: 3).offset(x: -32, y: 21)
        }
        .foregroundStyle(plan == .pro ? Color.white : CaelvyrTheme.violet.opacity(0.6))
        .frame(width: 118, height: 115)
        .allowsHitTesting(false).accessibilityHidden(true)
    }

    private var ring: some View {
        Ellipse().stroke(LinearGradient(colors: [CaelvyrTheme.violet, .white, CaelvyrTheme.violet],
                                        startPoint: .leading, endPoint: .trailing), lineWidth: 3)
            .frame(width: 88, height: 24)
    }
}
