import SwiftUI

// A small SVG renderer (subset) so the web app's inline SVG art — the mascot, icons and perk cards —
// can be drawn natively with SwiftUI Canvas, including the CSS keyframe animations.

// MARK: - Model

final class SVGNode {
    let name: String
    let attrs: [String: String]
    var children: [SVGNode] = []
    let classes: [String]
    let transform: CGAffineTransform?
    let path: Path?
    let animationDelay: Double
    private var cachedBBox: CGRect?

    init(name: String, attrs: [String: String]) {
        self.name = name
        self.attrs = attrs
        classes = (attrs["class"] ?? "").split(separator: " ").map(String.init)
        transform = attrs["transform"].map(SVGParse.transform)
        path = SVGNode.makePath(name, attrs)
        animationDelay = SVGParse.animationDelay(attrs["style"])
    }

    static func makePath(_ name: String, _ a: [String: String]) -> Path? {
        func n(_ k: String) -> CGFloat { SVGParse.number(a[k]) }
        switch name {
        case "rect":
            let r = CGRect(x: n("x"), y: n("y"), width: n("width"), height: n("height"))
            var rx = a["rx"] != nil ? n("rx") : n("ry")
            var ry = a["ry"] != nil ? n("ry") : rx
            rx = min(rx, r.width / 2); ry = min(ry, r.height / 2)
            if rx > 0 || ry > 0 { return Path(roundedRect: r, cornerSize: CGSize(width: rx, height: ry)) }
            return Path(r)
        case "circle":
            let r = n("r")
            return Path(ellipseIn: CGRect(x: n("cx") - r, y: n("cy") - r, width: 2 * r, height: 2 * r))
        case "ellipse":
            let rx = n("rx"), ry = n("ry")
            return Path(ellipseIn: CGRect(x: n("cx") - rx, y: n("cy") - ry, width: 2 * rx, height: 2 * ry))
        case "line":
            var p = Path()
            p.move(to: CGPoint(x: n("x1"), y: n("y1")))
            p.addLine(to: CGPoint(x: n("x2"), y: n("y2")))
            return p
        case "path":
            return SVGPathParser.parse(a["d"] ?? "")
        default:
            return nil
        }
    }

    /// Bounding box of the element's geometry in its own user space (CSS `transform-box: fill-box`).
    var bbox: CGRect {
        if let b = cachedBBox { return b }
        var r: CGRect = .null
        if let p = path { r = p.boundingRect }
        for c in children where c.name != "defs" && c.name != "linearGradient" {
            var cb = c.bbox
            if let t = c.transform, !cb.isNull { cb = cb.applying(t) }
            r = r.union(cb)
        }
        cachedBBox = r
        return r
    }
}

struct SVGGradient {
    var x1: CGFloat = 0, y1: CGFloat = 0, x2: CGFloat = 1, y2: CGFloat = 0
    var stops: [Gradient.Stop] = []
}

final class SVGDocument {
    let root: SVGNode
    let viewBox: CGRect
    let gradients: [String: SVGGradient]

    init(root: SVGNode, viewBox: CGRect, gradients: [String: SVGGradient]) {
        self.root = root; self.viewBox = viewBox; self.gradients = gradients
    }

    private static var cache: [String: SVGDocument] = [:]

    static func load(_ source: String) -> SVGDocument {
        if let d = cache[source] { return d }
        let d = parse(source)
        cache[source] = d
        return d
    }

    private static func parse(_ source: String) -> SVGDocument {
        let builder = SVGBuilder()
        let parser = XMLParser(data: Data(source.utf8))
        parser.delegate = builder
        parser.parse()
        let root = builder.root ?? SVGNode(name: "svg", attrs: [:])
        let vb = SVGParse.numbers(root.attrs["viewBox"] ?? "0 0 100 100")
        let rect = vb.count == 4 ? CGRect(x: vb[0], y: vb[1], width: vb[2], height: vb[3]) : CGRect(x: 0, y: 0, width: 100, height: 100)
        return SVGDocument(root: root, viewBox: rect, gradients: builder.gradients)
    }
}

private final class SVGBuilder: NSObject, XMLParserDelegate {
    var stack: [SVGNode] = []
    var root: SVGNode?
    var gradients: [String: SVGGradient] = [:]
    var current: (id: String, g: SVGGradient)?

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        let node = SVGNode(name: elementName, attrs: attributeDict)
        if let parent = stack.last { parent.children.append(node) } else { root = node }
        stack.append(node)
        if elementName == "linearGradient" {
            var g = SVGGradient()
            if let v = attributeDict["x1"] { g.x1 = SVGParse.fraction(v) }
            if let v = attributeDict["y1"] { g.y1 = SVGParse.fraction(v) }
            if let v = attributeDict["x2"] { g.x2 = SVGParse.fraction(v) }
            if let v = attributeDict["y2"] { g.y2 = SVGParse.fraction(v) }
            current = (attributeDict["id"] ?? "", g)
        } else if elementName == "stop", current != nil {
            let off = SVGParse.fraction(attributeDict["offset"] ?? "0")
            var color = SVGParse.color(attributeDict["stop-color"] ?? "#000")
            if let o = attributeDict["stop-opacity"], let d = Double(o) { color = color.opacity(d) }
            current?.g.stops.append(Gradient.Stop(color: color, location: off))
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        _ = stack.popLast()
        if elementName == "linearGradient", let c = current {
            gradients[c.id] = c.g
            current = nil
        }
    }
}

// MARK: - Parsing helpers

enum SVGParse {
    static func number(_ s: String?) -> CGFloat {
        guard let s = s else { return 0 }
        return CGFloat(Double(s.trimmingCharacters(in: .whitespaces)) ?? 0)
    }

    static func fraction(_ s: String) -> CGFloat {
        let t = s.trimmingCharacters(in: .whitespaces)
        if t.hasSuffix("%") { return CGFloat(Double(t.dropLast()) ?? 0) / 100 }
        return CGFloat(Double(t) ?? 0)
    }

    static func numbers(_ s: String) -> [CGFloat] {
        SVGPathParser.tokenize(s).compactMap { if case .num(let v) = $0 { return v } else { return nil } }
    }

    static func animationDelay(_ style: String?) -> Double {
        guard let style = style else { return 0 }
        for decl in style.split(separator: ";") {
            let kv = decl.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if kv.count == 2, kv[0] == "animation-delay" {
                let v = kv[1].hasSuffix("ms") ? (Double(kv[1].dropLast(2)) ?? 0) / 1000 : Double(kv[1].replacingOccurrences(of: "s", with: "")) ?? 0
                return v
            }
        }
        return 0
    }

    static func transform(_ s: String) -> CGAffineTransform {
        var m = CGAffineTransform.identity
        for part in s.split(separator: ")") {
            let comps = part.split(separator: "(")
            guard comps.count == 2 else { continue }
            let name = comps[0].trimmingCharacters(in: CharacterSet(charactersIn: " ,\n\t"))
            let v = numbers(String(comps[1]))
            guard !v.isEmpty else { continue }
            let f: CGAffineTransform
            switch name {
            case "translate":
                f = CGAffineTransform(translationX: v[0], y: v.count > 1 ? v[1] : 0)
            case "scale":
                f = CGAffineTransform(scaleX: v[0], y: v.count > 1 ? v[1] : v[0])
            case "rotate":
                let a = v[0] * .pi / 180
                if v.count >= 3 {
                    f = CGAffineTransform(translationX: -v[1], y: -v[2])
                        .concatenating(CGAffineTransform(rotationAngle: a))
                        .concatenating(CGAffineTransform(translationX: v[1], y: v[2]))
                } else {
                    f = CGAffineTransform(rotationAngle: a)
                }
            case "matrix":
                guard v.count == 6 else { continue }
                f = CGAffineTransform(a: v[0], b: v[1], c: v[2], d: v[3], tx: v[4], ty: v[5])
            default:
                continue
            }
            // transform="A B" applies B first, then A.
            m = f.concatenating(m)
        }
        return m
    }

    static func color(_ raw: String) -> Color {
        let s = raw.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { return Color(hex: s) }
        if s.hasPrefix("rgb") {
            let inside = s.drop { $0 != "(" }.dropFirst().prefix { $0 != ")" }
            let v = inside.split(separator: ",").map { Double($0.trimmingCharacters(in: .whitespaces)) ?? 0 }
            if v.count >= 3 { return Color(.sRGB, red: v[0] / 255, green: v[1] / 255, blue: v[2] / 255, opacity: v.count > 3 ? v[3] : 1) }
        }
        switch s {
        case "white": return .white
        case "black": return .black
        default: return .black
        }
    }
}

// MARK: - Path data

enum SVGPathParser {
    enum Tok { case cmd(Character), num(CGFloat) }

    static func tokenize(_ d: String) -> [Tok] {
        var out: [Tok] = []
        let chars = Array(d)
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c.isLetter && c != "e" && c != "E" {
                out.append(.cmd(c)); i += 1; continue
            }
            if c == "-" || c == "+" || c == "." || c.isNumber {
                var s = ""
                var seenDot = false, seenExp = false
                if c == "-" || c == "+" { s.append(c); i += 1 }
                while i < chars.count {
                    let ch = chars[i]
                    if ch.isNumber {
                        s.append(ch); i += 1
                    } else if ch == "." && !seenDot && !seenExp {
                        seenDot = true; s.append(ch); i += 1
                    } else if (ch == "e" || ch == "E") && !seenExp {
                        seenExp = true; s.append(ch); i += 1
                        if i < chars.count && (chars[i] == "-" || chars[i] == "+") { s.append(chars[i]); i += 1 }
                    } else {
                        break
                    }
                }
                if s.hasPrefix(".") { s = "0" + s }
                if s.hasPrefix("-.") { s = "-0" + s.dropFirst() }
                if s.hasPrefix("+.") { s = "0" + s.dropFirst() }
                if let v = Double(s) { out.append(.num(CGFloat(v))) }
                continue
            }
            i += 1
        }
        return out
    }

    static func parse(_ d: String) -> Path {
        let t = tokenize(d)
        var p = Path()
        var i = 0
        var cur = CGPoint.zero, start = CGPoint.zero
        var lastC2: CGPoint? = nil
        var lastQ: CGPoint? = nil

        func isNum(_ k: Int) -> Bool {
            if k < t.count, case .num = t[k] { return true }
            return false
        }
        func n() -> CGFloat {
            if i < t.count, case .num(let v) = t[i] { i += 1; return v }
            return 0
        }

        while i < t.count {
            guard case .cmd(var c) = t[i] else { i += 1; continue }
            i += 1
            repeat {
                let rel = c.isLowercase
                let up = Character(c.uppercased())
                let ox: CGFloat = rel ? cur.x : 0
                let oy: CGFloat = rel ? cur.y : 0
                switch up {
                case "M":
                    let x = ox + n(); let y = oy + n()
                    let pt = CGPoint(x: x, y: y)
                    p.move(to: pt); cur = pt; start = pt; lastC2 = nil; lastQ = nil
                case "L":
                    let x = ox + n(); let y = oy + n()
                    cur = CGPoint(x: x, y: y); p.addLine(to: cur); lastC2 = nil; lastQ = nil
                case "H":
                    let x = ox + n()
                    cur = CGPoint(x: x, y: cur.y); p.addLine(to: cur); lastC2 = nil; lastQ = nil
                case "V":
                    let y = oy + n()
                    cur = CGPoint(x: cur.x, y: y); p.addLine(to: cur); lastC2 = nil; lastQ = nil
                case "C":
                    let x1 = ox + n(); let y1 = oy + n()
                    let x2 = ox + n(); let y2 = oy + n()
                    let x = ox + n(); let y = oy + n()
                    let c2 = CGPoint(x: x2, y: y2), e = CGPoint(x: x, y: y)
                    p.addCurve(to: e, control1: CGPoint(x: x1, y: y1), control2: c2)
                    cur = e; lastC2 = c2; lastQ = nil
                case "S":
                    let c1 = lastC2.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                    let x2 = ox + n(); let y2 = oy + n()
                    let x = ox + n(); let y = oy + n()
                    let c2 = CGPoint(x: x2, y: y2), e = CGPoint(x: x, y: y)
                    p.addCurve(to: e, control1: c1, control2: c2)
                    cur = e; lastC2 = c2; lastQ = nil
                case "Q":
                    let qx = ox + n(); let qy = oy + n()
                    let x = ox + n(); let y = oy + n()
                    let q = CGPoint(x: qx, y: qy), e = CGPoint(x: x, y: y)
                    p.addQuadCurve(to: e, control: q)
                    cur = e; lastQ = q; lastC2 = nil
                case "T":
                    let q = lastQ.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                    let x = ox + n(); let y = oy + n()
                    let e = CGPoint(x: x, y: y)
                    p.addQuadCurve(to: e, control: q)
                    cur = e; lastQ = q; lastC2 = nil
                case "A":
                    let rx = n(), ry = n(), rot = n()
                    let large = n() != 0, sweep = n() != 0
                    let x = ox + n(); let y = oy + n()
                    let e = CGPoint(x: x, y: y)
                    addArc(&p, from: cur, rx: rx, ry: ry, rotation: rot, largeArc: large, sweep: sweep, to: e)
                    cur = e; lastC2 = nil; lastQ = nil
                case "Z":
                    p.closeSubpath(); cur = start; lastC2 = nil; lastQ = nil
                default:
                    while isNum(i) { i += 1 }
                }
                if up == "M" { c = rel ? "l" : "L" }
            } while c != "Z" && c != "z" && isNum(i)
        }
        return p
    }

    /// SVG elliptical arc (endpoint parameterization) converted to cubic Béziers.
    static func addArc(_ path: inout Path, from p0: CGPoint, rx rxIn: CGFloat, ry ryIn: CGFloat, rotation deg: CGFloat,
                       largeArc: Bool, sweep: Bool, to p1: CGPoint) {
        if p0 == p1 { return }
        var rx = abs(rxIn), ry = abs(ryIn)
        if rx == 0 || ry == 0 { path.addLine(to: p1); return }
        let phi = deg * .pi / 180
        let cosP = cos(phi), sinP = sin(phi)
        let dx2 = (p0.x - p1.x) / 2, dy2 = (p0.y - p1.y) / 2
        let x1p = cosP * dx2 + sinP * dy2
        let y1p = -sinP * dx2 + cosP * dy2
        let lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry)
        if lambda > 1 { rx *= sqrt(lambda); ry *= sqrt(lambda) }
        let num = rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p
        let den = rx * rx * y1p * y1p + ry * ry * x1p * x1p
        var coef = den == 0 ? 0 : sqrt(max(0, num / den))
        if largeArc == sweep { coef = -coef }
        let cxp = coef * rx * y1p / ry
        let cyp = -coef * ry * x1p / rx
        let cx = cosP * cxp - sinP * cyp + (p0.x + p1.x) / 2
        let cy = sinP * cxp + cosP * cyp + (p0.y + p1.y) / 2

        func angle(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            atan2(ux * vy - uy * vx, ux * vx + uy * vy)
        }
        let theta1 = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
        var dTheta = angle((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
        if !sweep && dTheta > 0 { dTheta -= 2 * .pi } else if sweep && dTheta < 0 { dTheta += 2 * .pi }

        let segs = max(1, Int(ceil(abs(dTheta) / (.pi / 2))))
        let delta = dTheta / CGFloat(segs)
        let k = 4.0 / 3.0 * tan(delta / 4)
        func map(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: cx + rx * x * cosP - ry * y * sinP, y: cy + rx * x * sinP + ry * y * cosP)
        }
        var th = theta1
        for _ in 0..<segs {
            let c1 = cos(th), s1 = sin(th)
            let th2 = th + delta
            let c2 = cos(th2), s2 = sin(th2)
            path.addCurve(to: map(c2, s2), control1: map(c1 - k * s1, s1 + k * c1), control2: map(c2 + k * s2, s2 - k * c2))
            th = th2
        }
    }
}

// MARK: - Styles & animation

enum SVGPaint { case none, color(Color), current, url(String) }

struct SVGStyle {
    var fill: SVGPaint = .color(.black)
    var stroke: SVGPaint = .none
    var strokeWidth: CGFloat = 1
    var cap: CGLineCap = .butt
    var join: CGLineJoin = .miter
    var fillOpacity: Double = 1
    var strokeOpacity: Double = 1
}

struct CubicBezier {
    let x1: Double, y1: Double, x2: Double, y2: Double
    init(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) { self.x1 = x1; self.y1 = y1; self.x2 = x2; self.y2 = y2 }
    static let linear = CubicBezier(0, 0, 1, 1)
    static let ease = CubicBezier(0.25, 0.1, 0.25, 1)
    static let easeIn = CubicBezier(0.42, 0, 1, 1)
    static let easeOut = CubicBezier(0, 0, 0.58, 1)
    static let easeInOut = CubicBezier(0.42, 0, 0.58, 1)

    private func bez(_ t: Double, _ a: Double, _ b: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t
    }
    func y(_ x: Double) -> Double {
        if x1 == 0 && y1 == 0 && x2 == 1 && y2 == 1 { return x }
        var lo = 0.0, hi = 1.0, t = x
        for _ in 0..<24 {
            let v = bez(t, x1, x2)
            if abs(v - x) < 1e-5 { break }
            if v < x { lo = t } else { hi = t }
            t = (lo + hi) / 2
        }
        return bez(t, y1, y2)
    }
}

struct SVGKeyframe {
    let at: Double
    let v: [Double]
    init(_ at: Double, _ v: [Double]) { self.at = at; self.v = v }
}

/// One CSS @keyframes animation. Transform values are [translateX, translateY, rotateDeg, scaleX, scaleY].
struct SVGAnim {
    var duration: Double
    var easing: CubicBezier = .ease
    var delay: Double = 0
    var alternate = false
    var origin = CGPoint(x: 0.5, y: 0.5)
    var transform: [SVGKeyframe] = []
    var opacity: [SVGKeyframe] = []
    var baseOpacity: Double = 1

    static func tf(tx: Double = 0, ty: Double = 0, r: Double = 0, sx: Double = 1, sy: Double = 1) -> [Double] { [tx, ty, r, sx, sy] }

    private func interp(_ kfs: [SVGKeyframe], _ p: Double) -> [Double] {
        guard let first = kfs.first else { return [] }
        if p <= first.at { return first.v }
        for k in 0..<(kfs.count - 1) {
            let a = kfs[k], b = kfs[k + 1]
            if p >= a.at && p <= b.at {
                let span = b.at - a.at
                let f = span > 0 ? easing.y((p - a.at) / span) : 1
                return zip(a.v, b.v).map { $0 + ($1 - $0) * f }
            }
        }
        return kfs.last!.v
    }

    func sample(time: Double, extraDelay: Double, bbox: CGRect) -> (CGAffineTransform, Double) {
        let local = time - delay - extraDelay
        if local < 0 { return (.identity, baseOpacity) }
        var p = local / duration
        let cycle = floor(p)
        p -= cycle
        if alternate && Int(cycle) % 2 == 1 { p = 1 - p }

        var m = CGAffineTransform.identity
        if !transform.isEmpty {
            let v = interp(transform, p)
            let b = bbox.isNull ? .zero : bbox
            let o = CGPoint(x: b.minX + origin.x * b.width, y: b.minY + origin.y * b.height)
            m = CGAffineTransform(translationX: -o.x, y: -o.y)
                .concatenating(CGAffineTransform(scaleX: v[3], y: v[4]))
                .concatenating(CGAffineTransform(rotationAngle: v[2] * .pi / 180))
                .concatenating(CGAffineTransform(translationX: v[0], y: v[1]))
                .concatenating(CGAffineTransform(translationX: o.x, y: o.y))
        }
        let op = opacity.isEmpty ? 1 : interp(opacity, p).first ?? 1
        return (m, op)
    }
}

struct SVGRenderOptions {
    var currentColor: Color = .black
    var base = SVGStyle()
    var classFill: [String: Color] = [:]
    var stretch = false
    var animations: [String: SVGAnim] = [:]

    /// Icon defaults used by the site's CSS: fill none, stroke currentColor, round caps and joins.
    static func stroke(_ color: Color, _ width: CGFloat) -> SVGRenderOptions {
        var o = SVGRenderOptions()
        o.currentColor = color
        o.base.fill = .none
        o.base.stroke = .current
        o.base.strokeWidth = width
        o.base.cap = .round
        o.base.join = .round
        return o
    }
}

// MARK: - Rendering

enum SVGRenderer {
    static func draw(_ doc: SVGDocument, in context: GraphicsContext, size: CGSize, options: SVGRenderOptions, time: Double) {
        var ctx = context
        let vb = doc.viewBox
        guard vb.width > 0, vb.height > 0 else { return }
        if options.stretch {
            ctx.scaleBy(x: size.width / vb.width, y: size.height / vb.height)
        } else {
            let s = min(size.width / vb.width, size.height / vb.height)
            ctx.translateBy(x: (size.width - vb.width * s) / 2, y: (size.height - vb.height * s) / 2)
            ctx.scaleBy(x: s, y: s)
        }
        ctx.translateBy(x: -vb.minX, y: -vb.minY)
        var st = options.base
        apply(doc.root.attrs, &st)
        for c in doc.root.children { drawNode(c, ctx, st, doc, options, time) }
    }

    private static func drawNode(_ n: SVGNode, _ context: GraphicsContext, _ inherited: SVGStyle,
                                 _ doc: SVGDocument, _ o: SVGRenderOptions, _ t: Double) {
        switch n.name {
        case "defs", "linearGradient", "radialGradient", "stop", "title", "desc": return
        default: break
        }
        var ctx = context
        var st = inherited
        apply(n.attrs, &st)
        for c in n.classes { if let f = o.classFill[c] { st.fill = .color(f) } }
        if let tr = n.transform { ctx.concatenate(tr) }
        if let op = n.attrs["opacity"], let d = Double(op) { ctx.opacity *= d }
        if let anim = n.classes.reversed().compactMap({ o.animations[$0] }).first {
            let (m, op) = anim.sample(time: t, extraDelay: n.animationDelay, bbox: n.bbox)
            ctx.concatenate(m)
            ctx.opacity *= op
        }
        if let p = n.path {
            let box = p.boundingRect
            if let sh = shading(st.fill, st.fillOpacity, box, doc, o) { ctx.fill(p, with: sh) }
            if let sh = shading(st.stroke, st.strokeOpacity, box, doc, o) {
                ctx.stroke(p, with: sh, style: StrokeStyle(lineWidth: st.strokeWidth, lineCap: st.cap, lineJoin: st.join))
            }
        }
        for c in n.children { drawNode(c, ctx, st, doc, o, t) }
    }

    private static func shading(_ p: SVGPaint, _ opacity: Double, _ box: CGRect, _ doc: SVGDocument,
                                _ o: SVGRenderOptions) -> GraphicsContext.Shading? {
        switch p {
        case .none: return nil
        case .color(let c): return .color(opacity < 1 ? c.opacity(opacity) : c)
        case .current: return .color(opacity < 1 ? o.currentColor.opacity(opacity) : o.currentColor)
        case .url(let id):
            guard let g = doc.gradients[id], !box.isNull else { return nil }
            let s = CGPoint(x: box.minX + g.x1 * box.width, y: box.minY + g.y1 * box.height)
            let e = CGPoint(x: box.minX + g.x2 * box.width, y: box.minY + g.y2 * box.height)
            return .linearGradient(Gradient(stops: g.stops), startPoint: s, endPoint: e)
        }
    }

    static func apply(_ a: [String: String], _ st: inout SVGStyle) {
        if let v = a["fill"] { st.fill = paint(v) }
        if let v = a["stroke"] { st.stroke = paint(v) }
        if let v = a["stroke-width"], let d = Double(v) { st.strokeWidth = CGFloat(d) }
        if let v = a["stroke-linecap"] { st.cap = v == "round" ? .round : v == "square" ? .square : .butt }
        if let v = a["stroke-linejoin"] { st.join = v == "round" ? .round : v == "bevel" ? .bevel : .miter }
        if let v = a["fill-opacity"], let d = Double(v) { st.fillOpacity = d }
        if let v = a["stroke-opacity"], let d = Double(v) { st.strokeOpacity = d }
    }

    private static func paint(_ v: String) -> SVGPaint {
        let s = v.trimmingCharacters(in: .whitespaces)
        if s == "none" { return .none }
        if s == "currentColor" { return .current }
        if s.hasPrefix("url(#") { return .url(String(s.dropFirst(5).dropLast())) }
        return .color(SVGParse.color(s))
    }
}

/// Draws an SVG string. When `animated`, CSS-style keyframe animations in `options.animations` run.
struct SVGImage: View {
    let svg: String
    var options = SVGRenderOptions()
    var animated = false

    var body: some View {
        let doc = SVGDocument.load(svg)
        let opts = options
        TimelineView(.animation(minimumInterval: nil, paused: !animated)) { timeline in
            Canvas { ctx, size in
                let t = animated ? timeline.date.timeIntervalSinceReferenceDate : 0
                SVGRenderer.draw(doc, in: ctx, size: size, options: opts, time: t)
            }
        }
    }
}
