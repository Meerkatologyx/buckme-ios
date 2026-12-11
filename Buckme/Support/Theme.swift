import SwiftUI

extension Color {
    init(hex: String, alpha: Double = 1) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        let v = UInt64(s, radix: 16) ?? 0
        self.init(.sRGB,
                  red: Double((v >> 16) & 0xFF) / 255,
                  green: Double((v >> 8) & 0xFF) / 255,
                  blue: Double(v & 0xFF) / 255,
                  opacity: alpha)
    }

    static func rgba(_ r: Double, _ g: Double, _ b: Double, _ a: Double) -> Color {
        Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255, opacity: a)
    }
}

/// Design tokens copied from the web app's :root variables.
enum BM {
    static let purple = Color(hex: "7A3CE6")
    static let purpleDeep = Color(hex: "5B22C9")
    static let bg = Color(hex: "F4F3F7")
    static let panel = Color.white
    static let well = Color(hex: "E3E2E8")
    static let track = Color(hex: "E4E2EA")
    static let ink = Color(hex: "1E1C24")
    static let gray = Color(hex: "8D8B95")
    static let hair = Color(hex: "CFCDD6")
    static let hairSoft = Color.rgba(207, 205, 214, 0.7)
    static let sheetGray = Color(hex: "E7E6EA")
    static let sheet = Color(hex: "F7F6F9")
    static let label = Color(hex: "4A4752")
    static let red = Color(hex: "E5322D")

    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    /// linear-gradient(180deg,#9A4BF2,#7A34E8 55%,#6A28DE) — splash / credits background
    static let purpleScreen = LinearGradient(stops: [
        .init(color: Color(hex: "9A4BF2"), location: 0),
        .init(color: Color(hex: "7A34E8"), location: 0.55),
        .init(color: Color(hex: "6A28DE"), location: 1),
    ], startPoint: .top, endPoint: .bottom)

    static let navAnimation = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.35)
}

func stops(_ list: [(String, CGFloat)]) -> [Gradient.Stop] {
    list.map { Gradient.Stop(color: Color(hex: $0.0), location: $0.1) }
}

/// Unit start/end points for a CSS `linear-gradient(<deg>, ...)` in a box of the given width/height aspect.
func cssPoints(_ deg: Double, aspect a: CGFloat = 1) -> (UnitPoint, UnitPoint) {
    let r = deg * .pi / 180
    let s = CGFloat(sin(r)), c = CGFloat(cos(r))
    let hx = (abs(s) + abs(c) / a) / 2
    let hy = (a * abs(s) + abs(c)) / 2
    return (UnitPoint(x: 0.5 - s * hx, y: 0.5 + c * hy), UnitPoint(x: 0.5 + s * hx, y: 0.5 - c * hy))
}

func cssLinear(_ deg: Double, _ s: [Gradient.Stop], aspect: CGFloat = 1) -> LinearGradient {
    let (a, b) = cssPoints(deg, aspect: aspect)
    return LinearGradient(stops: s, startPoint: a, endPoint: b)
}

/// Start/end points of a CSS linear gradient inside a rect (for Canvas drawing).
func cssPoints(_ deg: Double, in rect: CGRect) -> (CGPoint, CGPoint) {
    let r = deg * .pi / 180
    let s = CGFloat(sin(r)), c = CGFloat(cos(r))
    let len = rect.width * abs(s) + rect.height * abs(c)
    let cx = rect.midX, cy = rect.midY
    return (CGPoint(x: cx - s * len / 2, y: cy + c * len / 2), CGPoint(x: cx + s * len / 2, y: cy - c * len / 2))
}

// MARK: - Money formatting (same output as the web app)

enum Fmt {
    private static let grouped: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US")
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        return f
    }()

    static func num(_ n: Double) -> String { grouped.string(from: NSNumber(value: n)) ?? "\(n)" }

    /// "$" + n.toLocaleString("en-US")
    static func money(_ n: Int) -> String { "$" + num(Double(n)) }

    private static func js(_ d: Double) -> String {
        d == d.rounded() ? String(Int(d)) : String(d)
    }

    /// $2M / $500K / $950
    static func short(_ n: Int) -> String {
        if n >= 1_000_000 { return "$" + js(Double(n) / 1e6) + "M" }
        if n >= 1_000 { return "$" + js(Double(n) / 1e3) + "K" }
        return money(n)
    }

    /// $10K for round thousands, otherwise $1,250
    static func fmtShort(_ n: Int) -> String {
        n >= 1000 && n % 1000 == 0 ? "$" + num(Double(n / 1000)) + "K" : money(n)
    }

    private static let txFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale.current
        f.setLocalizedDateFormatFromTemplate("MMMdjmm")
        return f
    }()

    static func txDate(_ ms: Double) -> String { txFormatter.string(from: Date(timeIntervalSince1970: ms / 1000)) }
}
