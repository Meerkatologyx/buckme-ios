import SwiftUI

// MARK: - Logo mark

/// The app's "b" mark, used everywhere the web app masked its img/logo.png (top bar mark, metal card "b",
/// pattern, splash, credits). Drawn from the vector outline in LogoPath.swift (from branding/favicon.svg).
/// If a "Logo" image is in the asset catalog (added at build time from branding/logo.png), that image wins.
struct BMark: View {
    static let stem = Path(roundedRect: CGRect(x: 14, y: 4, width: 30, height: 92), cornerRadius: 15)
    static let bowl = Path(ellipseIn: CGRect(x: 26, y: 28, width: 68, height: 68))
    static let hole = Path(ellipseIn: CGRect(x: 46, y: 48, width: 28, height: 28))
    static let custom: UIImage? = UIImage(named: "Logo")

    var color: Color = .white

    var body: some View {
        if let img = BMark.custom {
            Rectangle().fill(color).mask(Image(uiImage: img).resizable().scaledToFit())
        } else {
            placeholder
        }
    }

    static let logo: Path = SVGPathParser.parse(LogoPath.d)

    /// The branding "b" outline, fitted into the view (square, centered), even-odd filled.
    private var placeholder: some View {
        Canvas { ctx, size in
            let vb = LogoPath.viewBox
            let s = min(size.width / vb.width, size.height / vb.height)
            var c = ctx
            c.translateBy(x: (size.width - vb.width * s) / 2, y: (size.height - vb.height * s) / 2)
            c.scaleBy(x: s, y: s)
            c.translateBy(x: -vb.minX, y: -vb.minY)
            c.fill(BMark.logo, with: .color(color), style: FillStyle(eoFill: true, antialiased: true))
        }
    }

    /// Simple code-drawn fallback (unused while LogoPath is present).
    private var simpleMark: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height) / 100
            ctx.drawLayer { l in
                l.translateBy(x: (size.width - 100 * s) / 2, y: (size.height - 100 * s) / 2)
                l.scaleBy(x: s, y: s)
                l.fill(BMark.stem, with: .color(color))
                l.fill(BMark.bowl, with: .color(color))
                l.blendMode = .destinationOut
                l.fill(BMark.hole, with: .color(.white))
            }
        }
    }
}

/// White logo with the soft purple drop shadow (splash / credits).
struct LogoBadge: View {
    let size: CGFloat
    var body: some View {
        BMark(color: Color(hex: "F4F3EF"))
            .frame(width: size, height: size)
            .shadow(color: Color.rgba(58, 14, 140, 0.35), radius: 5, x: 0, y: 5)
    }
}

// MARK: - Shared purple surfaces

/// Tiled logo pattern (the web app's img/pattern.png at 72px, low opacity).
struct PatternView: View {
    var tile: CGFloat = 72
    var opacity: Double = 0.09

    var body: some View {
        Canvas { ctx, size in
            guard let mark = ctx.resolveSymbol(id: 0) else { return }
            var y: CGFloat = 0
            while y < size.height + tile {
                var x: CGFloat = 0
                while x < size.width + tile {
                    ctx.draw(mark, at: CGPoint(x: x + tile * 0.25, y: y + tile * 0.25), anchor: .center)
                    ctx.draw(mark, at: CGPoint(x: x + tile * 0.75, y: y + tile * 0.75), anchor: .center)
                    x += tile
                }
                y += tile
            }
        } symbols: {
            BMark().frame(width: tile * 0.32, height: tile * 0.32).tag(0)
        }
        .opacity(opacity)
        .allowsHitTesting(false)
    }
}

/// CSS radial-gradient with an elliptical size given as a fraction of the box (or any custom size).
struct CSSRadial: View {
    let stops: [Gradient.Stop]
    let center: UnitPoint
    let radius: (CGSize) -> CGSize

    var body: some View {
        Canvas { ctx, size in
            let r = radius(size)
            guard r.width > 0, r.height > 0 else { return }
            var c = ctx
            c.translateBy(x: center.x * size.width, y: center.y * size.height)
            c.scaleBy(x: r.width, y: r.height)
            let big = CGRect(x: -50, y: -50, width: 100, height: 100)
            c.fill(Path(big), with: .radialGradient(Gradient(stops: stops), center: .zero, startRadius: 0, endRadius: 1))
        }
        .allowsHitTesting(false)
    }

    static func ellipse(_ stops: [Gradient.Stop], at center: UnitPoint, rx: CGFloat, ry: CGFloat) -> CSSRadial {
        CSSRadial(stops: stops, center: center) { CGSize(width: $0.width * rx, height: $0.height * ry) }
    }
}

/// The glossy "shine" layer (mix-blend-mode: screen).
struct ShineView: View {
    var aspect: CGFloat = 1
    var body: some View {
        ZStack {
            LinearGradient(stops: [.init(color: .white.opacity(0.22), location: 0), .init(color: .white.opacity(0), location: 0.5)],
                           startPoint: .top, endPoint: .bottom)
            cssLinear(135, [.init(color: .white.opacity(0), location: 0.25),
                            .init(color: .white.opacity(0.16), location: 0.42),
                            .init(color: .white.opacity(0), location: 0.58)], aspect: aspect)
            CSSRadial(stops: [.init(color: Color.rgba(196, 140, 255, 0.45), location: 0),
                              .init(color: Color.rgba(196, 140, 255, 0), location: 0.6)],
                      center: .center) { s in
                let r = sqrt(s.width * s.width + s.height * s.height) / 2
                return CGSize(width: r, height: r)
            }
        }
        .compositingGroup()
        .blendMode(.screen)
        .allowsHitTesting(false)
    }
}

// MARK: - Tier styling

extension Tier {
    var metal: [Gradient.Stop] {
        let c: [String]
        switch self {
        case .standard: c = ["FBF2FF", "DDB2FF", "9B55F0", "5C21C4", "F1E2FF", "B784F7", "6C2EDB", "D2AEFB"]
        case .premium:  c = ["9A9AA8", "5B5B68", "24242B", "0E0E12", "7D7D8C", "3A3A45", "16161B", "5E5E6C"]
        case .gold:     c = ["FFF8DC", "FFD45A", "C9800E", "7A4300", "FFE89A", "E6A52A", "9A5A05", "FFD978"]
        case .silver:   c = ["FFFFFF", "D6D9E0", "7C818D", "3E424C", "F4F5F8", "A7ACB7", "555A65", "DCDEE4"]
        }
        let at: [CGFloat] = [0, 0.14, 0.30, 0.40, 0.52, 0.63, 0.80, 1]
        return zip(c, at).map { Gradient.Stop(color: Color(hex: $0.0), location: $0.1) }
    }
    var gloss: Double { self == .premium ? 0.35 : 0.55 }
    var streak: Double { self == .premium ? 0.55 : 0.85 }

    @ViewBuilder func cardFill(aspect: CGFloat) -> some View {
        switch self {
        case .standard:
            cssLinear(135, stops([("B070F8", 0), ("8A45EE", 0.5), ("6E2FE0", 1)]), aspect: aspect)
        case .premium:
            CSSRadial.ellipse(stops([("2C2C33", 0), ("151519", 0.55), ("0D0D10", 1)]), at: UnitPoint(x: 0.35, y: 1.15), rx: 1.2, ry: 0.95)
                .background(Color(hex: "0D0D10"))
        case .gold:
            cssLinear(135, stops([("FFDF7A", 0), ("F4B533", 0.4), ("DB8A16", 0.75), ("B9650C", 1)]), aspect: aspect)
        case .silver:
            cssLinear(135, stops([("F1F2F5", 0), ("C9CCD4", 0.4), ("A4A8B3", 0.75), ("8A8E9A", 1)]), aspect: aspect)
        }
    }

    var cardBorder: Color {
        switch self {
        case .standard: return Color.rgba(91, 34, 201, 0.45)
        case .premium: return .black
        case .gold: return Color.rgba(140, 70, 0, 0.45)
        case .silver: return Color.rgba(70, 72, 85, 0.35)
        }
    }
    var cardShadow: (Color, CGFloat, CGFloat) {
        switch self {
        case .standard: return (Color.rgba(91, 34, 201, 0.22), 9, 6)
        case .premium: return (Color.rgba(0, 0, 0, 0.32), 10, 8)
        case .gold: return (Color.rgba(185, 101, 12, 0.28), 10, 8)
        case .silver: return (Color.rgba(60, 62, 75, 0.22), 10, 8)
        }
    }
    var bShadow: Color {
        switch self {
        case .standard: return Color.rgba(40, 6, 110, 0.5)
        case .premium: return Color.rgba(0, 0, 0, 0.6)
        case .gold: return Color.rgba(110, 55, 0, 0.55)
        case .silver: return Color.rgba(40, 42, 55, 0.5)
        }
    }
    var bHighlight: Color {
        switch self {
        case .standard: return .white.opacity(0.55)
        case .premium: return .white.opacity(0.28)
        case .gold: return Color.rgba(255, 250, 220, 0.8)
        case .silver: return .white.opacity(0.9)
        }
    }
    var textShadow: Color {
        switch self {
        case .standard, .premium: return Color.rgba(60, 10, 140, 0.25)
        case .gold: return Color.rgba(120, 60, 0, 0.35)
        case .silver: return Color.rgba(50, 52, 64, 0.35)
        }
    }
    var patternOpacity: Double { self == .premium ? 0.06 : 0.09 }
    var shineOpacity: Double { self == .premium ? 0.35 : 0.8 }

    var pillGradient: LinearGradient {
        switch self {
        case .standard: return cssLinear(90, stops([("8A45EE", 0), ("6E2FE0", 1)]), aspect: 3)
        case .premium: return cssLinear(90, stops([("16121F", 0), ("2A1B4A", 0.55), ("6A33D6", 1)]), aspect: 3)
        case .gold: return cssLinear(90, stops([("FFD86A", 0), ("E8A021", 1)]), aspect: 3)
        case .silver: return cssLinear(90, stops([("EEEFF3", 0), ("B9BCC6", 1)]), aspect: 3)
        }
    }
    var pillText: Color {
        switch self {
        case .gold: return Color(hex: "3B2300")
        case .silver: return Color(hex: "2B2C33")
        default: return .white
        }
    }
}

// MARK: - Polished-metal "b"

/// Banded chrome base + bright top gloss + a light streak that glides across every 5s.
struct MetalB: View {
    let tier: Tier
    let size: CGFloat
    var animate = true
    var streak = true

    var body: some View {
        ZStack {
            cssLinear(165, tier.metal)
            CSSRadial.ellipse([.init(color: .white.opacity(tier.gloss), location: 0), .init(color: .white.opacity(0), location: 0.7)],
                              at: UnitPoint(x: 0.35, y: 0.16), rx: 0.7, ry: 0.4)
            if streak { StreakView(color: .white.opacity(tier.streak), animate: animate) }
        }
        .frame(width: size, height: size)
        .mask(BMark())
        .compositingGroup()
        .shadow(color: tier.bShadow, radius: size > 60 ? 4.5 : 0.8, x: 0, y: size > 60 ? 6 : 1)
        .shadow(color: size > 60 ? tier.bHighlight : .clear, radius: 0, x: 0, y: -1)
    }
}

/// linear-gradient(112deg, transparent 40%, streak 48%, transparent 56%) 260% wide, swept with gloss-sweep 5s.
struct StreakView: View {
    let color: Color
    var animate = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: !animate || reduceMotion)) { tl in
            Canvas { ctx, size in
                let t = (animate && !reduceMotion) ? tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 5) : 4
                let pos: Double = t < 2.75 ? 150 - 210 * CubicBezier.easeInOut.y(t / 2.75) : -60
                let w = size.width * 2.6
                let x = (size.width - w) * pos / 100
                let rect = CGRect(x: x, y: 0, width: w, height: size.height)
                let (s, e) = cssPoints(112, in: rect)
                let g = Gradient(stops: [.init(color: color.opacity(0), location: 0.40), .init(color: color, location: 0.48), .init(color: color.opacity(0), location: 0.56)])
                ctx.fill(Path(rect), with: .linearGradient(g, startPoint: s, endPoint: e))
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Balance card

struct CardBackground: View {
    let tier: Tier
    var animate = true

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .topLeading) {
                tier.cardFill(aspect: w / max(h, 1))
                PatternView(opacity: tier.patternOpacity)
                MetalB(tier: tier, size: w * 0.78, animate: animate)
                    .offset(x: -0.06 * w, y: 0.12 * h)
                ShineView(aspect: w / max(h, 1)).opacity(tier.shineOpacity)
            }
            .frame(width: w, height: h, alignment: .topLeading)
        }
    }
}

/// The purple (or Premium / Gold / Silver) Buckme card, ~1.62:1.
struct BuckCard<Balance: View, Bottom: View>: View {
    let tier: Tier
    let width: CGFloat
    var animate = true
    @ViewBuilder var balance: () -> Balance
    @ViewBuilder var bottom: () -> Bottom

    var height: CGFloat { max(200, width / 1.62) }

    var body: some View {
        let shadow = tier.cardShadow
        VStack(alignment: .leading, spacing: 0) {
            Text("buckme")
                .font(BM.rounded(24, .semibold))
                .tracking(-0.3)
                .opacity(0.85)
                .shadow(color: tier == .silver ? tier.textShadow : .clear, radius: 4, x: 0, y: 2)
            if tier == .premium {
                Text("PREMIUM")
                    .font(BM.font(12, .semibold))
                    .tracking(12 * 0.34)
                    .opacity(0.72)
                    .padding(.top, 3)
            }
            Spacer(minLength: 0)
            balance()
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.bottom, 14)
            bottom()
        }
        .foregroundColor(.white)
        .padding(EdgeInsets(top: 18, leading: 18, bottom: 16, trailing: 18))
        .frame(width: width, height: height)
        .background(CardBackground(tier: tier, animate: animate))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(tier.cardBorder, lineWidth: 1.5))
        .shadow(color: shadow.0, radius: shadow.1, x: 0, y: shadow.2)
    }

    static func balanceFont(_ width: CGFloat) -> CGFloat { min(60, max(44, (width + 28) * 0.15)) }
}

/// Small card thumbnail (Perks row, account rows).
struct CardThumb: View {
    let tier: Tier
    var width: CGFloat = 48
    var height: CGFloat = 32
    var radius: CGFloat = 6
    var patternTile: CGFloat = 18

    var body: some View {
        ZStack(alignment: .topLeading) {
            tier.cardFill(aspect: width / height)
            PatternView(tile: patternTile, opacity: 0.14)
            MetalB(tier: tier, size: width * 0.92, animate: false, streak: false)
                .offset(x: -0.10 * width, y: 0.06 * height)
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.black.opacity(0.12), lineWidth: 1))
    }
}
