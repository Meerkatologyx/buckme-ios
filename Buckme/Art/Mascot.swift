import SwiftUI

// The stubby "b" mascot, ported from the web app's mascotSVG(). It is generated as SVG and drawn
// with SVGImage, so every level keeps its little animations (blink, wobble, tear, flies, smoke...).

struct MascotLevel {
    let min: Int
    let mood: String
    let name: String
    let well: (String, String)
    let skin: (String, String)
    let side: String
}

let MASCOT_LEVELS: [MascotLevel] = [
    MascotLevel(min: 0,         mood: "cry",  name: "Buckin' Broke",  well: ("#A9A7B8", "#9794A8"), skin: ("#DEDBE8", "#C4C0D5"), side: "#4A37C6"),
    MascotLevel(min: 500,       mood: "meh",  name: "Buckin' Broke",  well: ("#A9A7B8", "#9794A8"), skin: ("#DEDBE8", "#C4C0D5"), side: "#4A37C6"),
    MascotLevel(min: 5_000,     mood: "dry",  name: "Bucked Dry",     well: ("#D5D0D2", "#C6C1C4"), skin: ("#D8C4EC", "#C2A8DE"), side: "#5631AF"),
    MascotLevel(min: 50_000,    mood: "big",  name: "Big Bucks",      well: ("#F1E6EB", "#E4D5DE"), skin: ("#F3CFEF", "#E6B5E7"), side: "#7444C2"),
    MascotLevel(min: 300_000,   mood: "wild", name: "Buck Wild",      well: ("#F1D5ED", "#DCAED8"), skin: ("#F0C6F2", "#D08ADE"), side: "#6434BE"),
    MascotLevel(min: 1_000_000, mood: "king", name: "Buckin' Loaded", well: ("#F8EDCB", "#EEDCA8"), skin: ("#EAD0FB", "#CCA9F4"), side: "#7A3CE6"),
]

func mascotLevel(for savings: Int) -> MascotLevel {
    MASCOT_LEVELS.last { savings >= $0.min } ?? MASCOT_LEVELS[0]
}

enum MascotArt {
    static let INK = "#3B2A9E"

    private static func f(_ d: Double) -> String { d == d.rounded() ? String(Int(d)) : String(d) }

    static func sparkle(_ x: Double, _ y: Double, _ s: Double = 1, _ d: Double = 0) -> String {
        ##"<g transform="translate(\##(f(x)) \##(f(y))) scale(\##(f(s)))"><path class="spark" style="animation-delay:\##(f(d))s" d="M0 -5 C.6 -1.2 1.2 -.6 5 0 C1.2 .6 .6 1.2 0 5 C-.6 1.2 -1.2 .6 -5 0 C-1.2 -.6 -.6 -1.2 0 -5Z"/></g>"##
    }

    static func coin(_ x: Double, _ y: Double) -> String {
        ##"<g transform="translate(\##(f(x)) \##(f(y)))"><ellipse cy="1.4" rx="6" ry="2.8" fill="#C38B3A"/><ellipse rx="6" ry="2.8" fill="#EEC45C"/><ellipse cx="-1" cy="-.5" rx="2.6" ry="1" fill="#FBE59A"/></g>"##
    }

    static func stack(_ x: Double, _ y: Double, _ n: Int) -> String {
        (0..<n).map { coin(x, y - Double($0) * 2.6) }.joined()
    }

    static func bill(_ x: Double, _ y: Double, _ r: Double) -> String {
        ##"<g transform="translate(\##(f(x)) \##(f(y))) rotate(\##(f(r)))"><rect x="-13" y="-6" width="26" height="14" rx="1.5" fill="#3E8B54"/><rect x="-13" y="-8" width="26" height="14" rx="1.5" fill="#5DB071"/><rect x="-10.5" y="-5.8" width="21" height="9.6" rx="1" fill="none" stroke="#C9EBD0" stroke-width=".8"/><circle cy="-1" r="2.6" fill="#C9EBD0"/></g>"##
    }

    /// Shared "beat up" face pieces for the two broke levels.
    static func brokeTop(_ lid: String) -> String {
        let freckles = [(45.0, 73.0), (48, 75.5), (43, 77), (63, 74), (66, 76.5), (61, 78)]
            .map { ##"<circle cx="\##(f($0.0))" cy="\##(f($0.1))" r=".55"/>"## }.joined()
        return ##"""
        <g stroke="#6B5A86" stroke-width="1.3" stroke-linecap="round" fill="none">
          <path d="M38 37 q9 -3 17 1"/><path d="M41 33.5 l-1 6 M45.5 32.6 l-.6 6 M50 33 l0 6"/>
        </g>
        <g class="eyes">
          <ellipse cx="48" cy="60" rx="5" ry="4" fill="#fff"/><ellipse cx="62" cy="60" rx="5" ry="4" fill="#fff"/>
          <circle cx="49" cy="61.4" r="1.5" fill="#2A1E3D"/><circle cx="61" cy="61.4" r="1.5" fill="#2A1E3D"/>
          <path d="M42.6 59.6 q5.4 -6.8 10.8 0z M56.6 59.6 q5.4 -6.8 10.8 0z" fill="\##(lid)" stroke="#6B5A86" stroke-width="1"/>
        </g>
        <path d="M44 66 q4 2 8 0 M58 66 q4 2 8 0" fill="none" stroke="#A79CBC" stroke-width="1" stroke-linecap="round"/>
        <g fill="#8C82A3">\##(freckles)</g>
        """##
    }

    static let flies: String = [("fly1", 34.0, 8.0), ("fly2", 60, 4)].map { c, x, y in
        ##"""
        <g transform="translate(\##(f(x)) \##(f(y)))"><g class="fly \##(c)">
          <ellipse class="wing" cx="-1.6" cy="-1.6" rx="1.8" ry="1.1" fill="#fff" fill-opacity=".8"/>
          <ellipse class="wing" cx="1.6" cy="-1.6" rx="1.8" ry="1.1" fill="#fff" fill-opacity=".8"/>
          <circle r="1.6" fill="#2A1E3D"/>
        </g></g>
        """##
    }.joined()

    private static var cache: [String: String] = [:]

    static func svg(_ t: MascotLevel) -> String {
        if let s = cache[t.mood] { return s }
        let s = build(t)
        cache[t.mood] = s
        return s
    }

    private static func build(_ t: MascotLevel) -> String {
        let lid = t.skin.1
        var back = "", face = "", front = "", crown = ""
        switch t.mood {
        case "cry":
            face = brokeTop(lid) + ##"""
              <path d="M50 72.5 q5 -3.5 10 0 q-1 3.4 -5 3.4 q-4 0 -5 -3.4z" fill="#4A2A5E"/>
              <path d="M52.6 75 q2.4 -1.6 4.8 0 q-.4 1.6 -2.4 1.6 q-2 0 -2.4 -1.6z" fill="#E77A9A"/>
              <g transform="translate(66 63)"><path class="tear" d="M0 0 q-2.6 4.4 0 6.4 q2.6 -2 0 -6.4z" fill="#EEF2FF" stroke="#C9CFEA" stroke-width=".5"/></g>
            """##
            front = flies
        case "meh":
            face = brokeTop(lid) + ##"<path d="M51 73 h9" stroke="#4A2A5E" stroke-width="1.8" stroke-linecap="round"/>"##
        case "dry":
            face = ##"""
              <path d="M43 52.5 l7.5 -2.2 M60 50.3 l7.5 2.2" stroke="\##(INK)" stroke-width="1.9" stroke-linecap="round"/>
              <g class="eyes">
                <path d="M43.5 57 h9 q-.6 5.6 -4.5 5.6 q-3.9 0 -4.5 -5.6z M58 57 h9 q-.6 5.6 -4.5 5.6 q-3.9 0 -4.5 -5.6z" fill="#F4F0F8"/>
                <circle cx="48.6" cy="59.6" r="1.9" fill="\##(INK)"/><circle cx="62.4" cy="59.6" r="1.9" fill="\##(INK)"/>
              </g>
              <path d="M44 65 q4 1.6 8 0 M58.5 65 q4 1.6 8 0" fill="none" stroke="#9B7BCB" stroke-width=".9" stroke-linecap="round"/>
              <path d="M50.5 73.5 q5 -5.5 10 0" fill="none" stroke="\##(INK)" stroke-width="2" stroke-linecap="round"/>
            """##
            front = coin(81, 95) + sparkle(88, 87, 0.6)
        case "big":
            face = ##"""
              <g class="eyes">
                <circle cx="48" cy="58" r="5.2" fill="#fff"/><circle cx="62" cy="58" r="5.2" fill="#fff"/>
                <circle cx="49" cy="59" r="2.5" fill="\##(INK)"/><circle cx="63" cy="59" r="2.5" fill="\##(INK)"/>
                <circle cx="49.9" cy="58" r=".9" fill="#fff"/><circle cx="63.9" cy="58" r=".9" fill="#fff"/>
              </g>
              <ellipse cx="42" cy="66" rx="3.6" ry="2" fill="#F2A3D6"/><ellipse cx="69" cy="66" rx="3.6" ry="2" fill="#F2A3D6"/>
              <path d="M49 67.5 q6.5 6 13 0" fill="none" stroke="\##(INK)" stroke-width="2" stroke-linecap="round"/>
            """##
            front = stack(85, 95, 6) + coin(75, 97) + sparkle(78, 22, 1) + sparkle(87, 31, 0.6, 0.7)
        case "wild":
            back = bill(20, 62, -10) + bill(87, 58, 12)
            face = ##"""
              <path d="M24 57 L44 57" stroke="#1B1830" stroke-width="1.8" stroke-linecap="round"/>
              <rect x="43.5" y="52.5" width="11.5" height="8.5" rx="3" fill="#1B1830"/>
              <rect x="58.5" y="52.5" width="11.5" height="8.5" rx="3" fill="#1B1830"/>
              <path d="M55 55.5 h3.5" stroke="#1B1830" stroke-width="1.6"/>
              <path d="M46 55 h3 M61 55 h3" stroke="#8E8AA0" stroke-width="1" stroke-linecap="round"/>
              <ellipse cx="46" cy="66.5" rx="3.2" ry="1.8" fill="#F2A3D6"/>
              <path d="M51 69.5 q6 4 12 -1.2" fill="none" stroke="\##(INK)" stroke-width="2" stroke-linecap="round"/>
            """##
            front = stack(30, 96, 3) + coin(23, 98) + coin(82, 96) + sparkle(28, 32, 0.8) + sparkle(76, 20, 1, 0.5) + sparkle(89, 44, 0.6, 1)
        default: // king
            back = bill(18, 72, -18) + bill(88, 68, 16) + bill(26, 82, 8)
            face = ##"""
              <path d="M44 59 q4 -3.6 8 0 M58 59 q4 -3.6 8 0" fill="none" stroke="\##(INK)" stroke-width="1.9" stroke-linecap="round"/>
              <ellipse cx="43" cy="65.5" rx="3.2" ry="1.8" fill="#F2A3D6"/>
              <path d="M50 68.5 q5 3.4 10 0" fill="none" stroke="\##(INK)" stroke-width="1.9" stroke-linecap="round"/>
              <g transform="translate(59 69) rotate(-12)">
                <rect width="15" height="3.4" rx="1.2" fill="#7B4A26"/><rect x="3" width="2" height="3.4" fill="#D9A441"/>
                <rect x="14" width="1.6" height="3.4" rx=".6" fill="#FF7A3D"/>
              </g>
              <g transform="translate(75 63)"><circle class="smoke" r="1.8" fill="#fff"/></g>
              <g transform="translate(75 63)"><circle class="smoke s2" r="1.4" fill="#fff"/></g>
            """##
            crown = ##"""
              <g transform="translate(37 9)">
                <path d="M-14 6 L-12 -6 L-6 0 L0 -9 L6 0 L12 -6 L14 6Z" fill="#F4C430" stroke="#C98A1A" stroke-width=".8" stroke-linejoin="round"/>
                <circle cx="0" cy="1.5" r="1.6" fill="#E2453C"/><circle cx="-7" cy="3" r="1.1" fill="#4FA3E8"/><circle cx="7" cy="3" r="1.1" fill="#4FA3E8"/>
              </g>
            """##
            front = stack(20, 97, 4) + stack(86, 97, 7) + coin(72, 99) + coin(30, 99) + sparkle(76, 16, 0.9) + sparkle(14, 50, 0.7, 0.8)
        }

        let id = "lg" + t.mood
        func b(_ dx: Double) -> String {
            ##"<rect x="\##(f(20 + dx))" y="10" width="34" height="62" rx="17"/><circle cx="\##(f(53 + dx))" cy="63" r="33"/>"##
        }
        return ##"""
        <svg viewBox="0 0 100 100" class="mascot m-\##(t.mood)">
          <defs><linearGradient id="\##(id)" x1="0" y1="0" x2="1" y2="1">
            <stop offset="0" stop-color="\##(t.skin.0)"/><stop offset="1" stop-color="\##(t.skin.1)"/></linearGradient></defs>
          \##(back)
          <ellipse class="shadow" cx="52" cy="97" rx="26" ry="2.6" fill="#000" fill-opacity=".12"/>
          <g class="body">
            <g fill="\##(t.side)">\##(b(-5))</g>
            <g fill="url(#\##(id))">\##(b(0))</g>
            \##(face)
            \##(crown)
          </g>\##(front)</svg>
        """##
    }

    // MARK: Animations (the web app's CSS @keyframes)

    static func options(_ t: MascotLevel) -> SVGRenderOptions {
        var o = SVGRenderOptions()
        // sparkles: white, lavender on Big Bucks, gold on the top level
        o.classFill["spark"] = t.mood == "big" ? Color(hex: "8E6BE0") : t.mood == "king" ? Color(hex: "FFE07A") : .white
        o.animations = animations(t.mood)
        return o
    }

    private static func tf(tx: Double = 0, ty: Double = 0, r: Double = 0, sx: Double = 1, sy: Double = 1) -> [Double] {
        [tx, ty, r, sx, sy]
    }

    static let twinkle = SVGAnim(duration: 1.8, easing: .easeInOut,
        transform: [SVGKeyframe(0, tf(sx: 0.55, sy: 0.55)), SVGKeyframe(0.5, tf(r: 20)), SVGKeyframe(1, tf(sx: 0.55, sy: 0.55))],
        opacity: [SVGKeyframe(0, [0.3]), SVGKeyframe(0.5, [1]), SVGKeyframe(1, [0.3])])

    static let wobble = SVGAnim(duration: 3.8, easing: .easeInOut, origin: CGPoint(x: 0.5, y: 1),
        transform: [SVGKeyframe(0, tf(r: -2.5)), SVGKeyframe(0.5, tf(ty: 1, r: 2)), SVGKeyframe(1, tf(r: -2.5))])

    static let tiredBlink = SVGAnim(duration: 5, easing: .easeInOut,
        transform: [SVGKeyframe(0, tf()), SVGKeyframe(0.8, tf()), SVGKeyframe(0.86, tf(sy: 0.15)), SVGKeyframe(0.92, tf(sy: 0.15)), SVGKeyframe(1, tf())])

    static let tear = SVGAnim(duration: 2.4, easing: .easeIn, origin: CGPoint(x: 0.5, y: 0),
        transform: [SVGKeyframe(0, tf(sx: 0.3, sy: 0.3)), SVGKeyframe(0.2, tf()), SVGKeyframe(0.85, tf(ty: 7)), SVGKeyframe(1, tf(ty: 9))],
        opacity: [SVGKeyframe(0, [0]), SVGKeyframe(0.2, [1]), SVGKeyframe(0.85, [1]), SVGKeyframe(1, [0])])

    static let buzz1 = SVGAnim(duration: 2.4, easing: .linear, origin: .zero,
        transform: [(0, 0, 0), (0.15, 6, -3), (0.3, 11, 2), (0.45, 5, 6), (0.6, -3, 3), (0.75, -6, -2), (1, 0, 0)].map { (k: (Double, Double, Double)) in SVGKeyframe(k.0, tf(tx: k.1, ty: k.2)) })

    static let buzz2 = SVGAnim(duration: 3.1, easing: .linear, origin: .zero,
        transform: [(0, 0, 0), (0.2, -5, 4), (0.4, -10, 0), (0.55, -4, -4), (0.75, 4, -1), (0.9, 2, 3), (1, 0, 0)].map { (k: (Double, Double, Double)) in SVGKeyframe(k.0, tf(tx: k.1, ty: k.2)) })

    static let flap = SVGAnim(duration: 0.08, easing: .linear, alternate: true, origin: CGPoint(x: 0.5, y: 1),
        transform: [SVGKeyframe(0, tf()), SVGKeyframe(1, tf(sy: 0.3))])

    static let sigh = SVGAnim(duration: 4, easing: .easeInOut, origin: CGPoint(x: 0.5, y: 1),
        transform: [SVGKeyframe(0, tf()), SVGKeyframe(0.5, tf(ty: 1.5, sx: 1.02, sy: 0.965)), SVGKeyframe(1, tf())])

    static func blink(_ d: Double) -> SVGAnim {
        SVGAnim(duration: d, easing: .ease,
                transform: [SVGKeyframe(0, tf()), SVGKeyframe(0.9, tf()), SVGKeyframe(0.94, tf(sy: 0.1)), SVGKeyframe(1, tf())])
    }

    static func bob(_ d: Double) -> SVGAnim {
        SVGAnim(duration: d, easing: .easeInOut, origin: CGPoint(x: 0.5, y: 1),
                transform: [SVGKeyframe(0, tf()), SVGKeyframe(0.45, tf(ty: -3, sx: 0.985, sy: 1.015)), SVGKeyframe(0.55, tf(ty: -3, sx: 0.985, sy: 1.015)), SVGKeyframe(1, tf())])
    }

    static func shadowBob(_ d: Double) -> SVGAnim {
        SVGAnim(duration: d, easing: .easeInOut,
                transform: [SVGKeyframe(0, tf()), SVGKeyframe(0.5, tf(sx: 0.85)), SVGKeyframe(1, tf())],
                opacity: [SVGKeyframe(0, [1]), SVGKeyframe(0.5, [0.7]), SVGKeyframe(1, [1])])
    }

    static let groove = SVGAnim(duration: 1.6, easing: .easeInOut, origin: CGPoint(x: 0.5, y: 1),
        transform: [SVGKeyframe(0, tf(r: -3)), SVGKeyframe(0.25, tf(ty: -2)), SVGKeyframe(0.5, tf(r: 3)), SVGKeyframe(0.75, tf(ty: -2)), SVGKeyframe(1, tf(r: -3))])

    static func smoke(_ delay: Double) -> SVGAnim {
        SVGAnim(duration: 2.6, easing: .easeOut, delay: delay,
                transform: [SVGKeyframe(0, tf(sx: 0.5, sy: 0.5)), SVGKeyframe(1, tf(tx: 4, ty: -14, sx: 1.8, sy: 1.8))],
                opacity: [SVGKeyframe(0, [0]), SVGKeyframe(0.2, [0.7]), SVGKeyframe(1, [0])], baseOpacity: 0)
    }

    static func animations(_ mood: String) -> [String: SVGAnim] {
        var a: [String: SVGAnim] = ["spark": twinkle]
        switch mood {
        case "cry":
            a["body"] = wobble; a["eyes"] = tiredBlink; a["tear"] = tear
            a["fly1"] = buzz1; a["fly2"] = buzz2; a["wing"] = flap
        case "meh":
            a["body"] = wobble; a["eyes"] = tiredBlink
        case "dry":
            a["body"] = sigh; a["eyes"] = blink(6)
        case "big":
            a["body"] = bob(2.4); a["shadow"] = shadowBob(2.4); a["eyes"] = blink(4.2)
        case "wild":
            a["body"] = groove
        default:
            a["body"] = bob(3.2); a["shadow"] = shadowBob(3.2)
            a["smoke"] = smoke(0); a["s2"] = smoke(1.3)
        }
        return a
    }
}

struct MascotView: View {
    let savings: Int
    let size: CGFloat
    var active = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let level = mascotLevel(for: savings)
        SVGImage(svg: MascotArt.svg(level), options: MascotArt.options(level), animated: active && !reduceMotion)
            .frame(width: size, height: size)
            .id(level.mood)
    }
}
