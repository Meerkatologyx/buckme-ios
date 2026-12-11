import SwiftUI

/// `:active { transform: scale(.97) }`
struct PressScale: ButtonStyle {
    var scale: CGFloat = 0.97
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.timingCurve(0.3, 1.3, 0.5, 1, duration: 0.25), value: configuration.isPressed)
    }
}

/// .btn.primary / .btn.secondary
struct BMButtonStyle: ButtonStyle {
    var primary: Bool
    func makeBody(configuration: Configuration) -> some View {
        BMButtonBody(configuration: configuration, primary: primary)
    }

    private struct BMButtonBody: View {
        let configuration: ButtonStyleConfiguration
        let primary: Bool
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(BM.font(16, .semibold))
                .foregroundColor(primary ? .white : BM.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(primary ? BM.purple : Color.white))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(primary ? BM.purpleDeep : BM.hair, lineWidth: primary ? 1.5 : 1))
                .contentShape(Rectangle())
                .scaleEffect(configuration.isPressed ? 0.97 : 1)
                .animation(.easeOut(duration: 0.25), value: configuration.isPressed)
                .opacity(isEnabled ? 1 : 0.45)
        }
    }
}

struct TopRounded: Shape {
    var radius: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.minY), radius: radius)
        p.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.maxY), radius: radius)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// The bottom sheet with a grabber and the action buttons.
struct BottomSheet<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(spacing: 10) {
            Capsule().fill(BM.hair).frame(width: 40, height: 4).padding(.top, 8).padding(.bottom, 6)
            content()
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .background(
            TopRounded(radius: 22)
                .fill(BM.sheet)
                .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: -2)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

/// .fs-bar: back chevron + purple centered title.
struct ScreenHeader: View {
    let title: String
    let onBack: () -> Void
    var body: some View {
        ZStack {
            Text(title).font(BM.font(17, .semibold)).foregroundColor(BM.purple)
            HStack {
                Button(action: onBack) {
                    Icon(svg: Icons.chevronLeft, color: BM.purple, lineWidth: 2.4, size: 22)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Back")
                Spacer()
            }
            .padding(.leading, 6)
        }
        .frame(height: 52)
    }
}

/// .pill.light (on the card)
struct LightPill<Content: View>: View {
    var atLimit = false
    @ViewBuilder var content: () -> Content
    var body: some View {
        HStack(spacing: 8) { content() }
            .font(BM.font(17, atLimit ? .semibold : .medium))
            .foregroundColor(atLimit ? Color(hex: "2B2C33") : .white)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 40, maxHeight: 40, alignment: .leading)
            .background(Capsule().fill(atLimit ? Color.white.opacity(0.82) : Color.white.opacity(0.06)))
            .overlay(Capsule().strokeBorder(atLimit ? Color.clear : Color.white.opacity(0.9), lineWidth: 1.5))
    }
}

/// .pill.dark
struct DarkPill<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        HStack(spacing: 8) { content() }
            .font(BM.font(15, .medium))
            .foregroundColor(BM.ink)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 34, maxHeight: 34, alignment: .leading)
            .overlay(Capsule().strokeBorder(BM.hair, lineWidth: 1.2))
    }
}

struct ProgressBar: View {
    let progress: Double
    var height: CGFloat = 5
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(BM.track)
                Capsule().fill(BM.purple)
                    .frame(width: g.size.width * CGFloat(max(0.03, min(1, progress))))
                    .animation(.easeOut(duration: 0.4), value: progress)
            }
        }
        .frame(height: height)
        .clipShape(Capsule())
    }
}

/// "Checking Account" pill, or the "Limit $100K" warning once Checking reaches the tier limit.
struct CheckingPill: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        LightPill(atLimit: m.atLimit) {
            if m.atLimit {
                Icon(svg: Icons.warn, color: BM.red, size: 20)
                Text("Limit \(Fmt.short(m.tier.limit))")
            } else {
                Icon(svg: Icons.card, color: .white, size: 20)
                Text("Checking Account")
            }
        }
    }
}

/// Goal dot: check (reached) or lock.
struct GoalDot: View {
    let on: Bool
    var size: CGFloat = 26
    var iconSize: CGFloat = 13
    var lineWidth: CGFloat = 2
    var body: some View {
        ZStack {
            Circle().fill(on ? BM.purple : Color.clear)
            Circle().strokeBorder(on ? BM.purple : BM.purple.opacity(0.6), lineWidth: 1.5)
            Icon(svg: on ? Icons.check : Icons.lock, color: on ? .white : BM.purple.opacity(0.75), lineWidth: lineWidth, size: iconSize)
        }
        .frame(width: size, height: size)
    }
}
