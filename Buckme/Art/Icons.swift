import SwiftUI

/// Inline SVG icons from the web app's markup.
enum Icons {
    static let card = ##"<svg viewBox="0 0 24 24"><rect x="3" y="5.5" width="18" height="13" rx="2.5"/><path d="M3 10h18M6.5 14.5h4"/></svg>"##
    static let warn = ##"<svg viewBox="0 0 24 24"><path d="M12 3.5 22 20.5H2z"/><path d="M12 10v4.5M12 17.4v.1"/></svg>"##
    static let pig = ##"<svg viewBox="0 0 24 24"><path d="M4 12.5c0-3.6 3.3-6 7.6-6 3.1 0 5.4 1.2 6.6 3.2h1.8v4.2h-1.6c-.6 1.2-1.6 2.1-2.9 2.7V19h-2.6v-1.7h-3V19H7.3v-2.3C5.3 15.7 4 14.3 4 12.5z"/><path d="M12.5 6.6l1.6-2.6 1 3.3"/><circle cx="16.3" cy="11" r=".6" fill="currentColor"/></svg>"##
    static let destination = ##"<svg viewBox="0 0 24 24"><rect x="3.5" y="6" width="17" height="12" rx="2"/><path d="M9 12h6M7 9.5v5M17 9.5v5"/></svg>"##
    static let chevronRight = ##"<svg viewBox="0 0 24 24"><path d="M9 5l7 7-7 7"/></svg>"##
    static let chevronLeft = ##"<svg viewBox="0 0 24 24"><path d="M15 5l-7 7 7 7"/></svg>"##
    static let chevronDown = ##"<svg viewBox="0 0 24 24"><path d="M7 10l5 5 5-5"/></svg>"##
    static let lock = ##"<svg viewBox="0 0 24 24"><rect x="6" y="11" width="12" height="9" rx="2"/><path d="M8.5 11V8a3.5 3.5 0 0 1 7 0v3"/></svg>"##
    static let check = ##"<svg viewBox="0 0 24 24"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>"##
    static let arrowDown = ##"<svg viewBox="0 0 24 24"><path d="M12 6v12M7 13l5 5 5-5"/></svg>"##
    static let atm = ##"<svg viewBox="0 0 98 98"><path d="M60.5 64V13Q60.5 8 55.5 8H21Q16 8 16 13V62Q16 67 21 67H49"/><rect x="29" y="8" width="4" height="59" fill="currentColor"/><circle cx="47" cy="21.5" r="3" fill="currentColor"/><path d="M60.5 34.3L81 49.8Q83 51.3 82.8 54L80.2 76L80.6 83Q80.6 87 76.5 87H59.5Q56.5 87 55.2 83.5L43.3 53.5Q42.3 48 46.5 46.3Q52 45 56 49.5L61.5 63"/></svg>"##
    static let badge = ##"<svg viewBox="0 0 24 24"><path d="M12 2.5l2.2 1.6 2.7-.2.9 2.6 2.3 1.4-.6 2.6 1.1 2.5-2 1.8-.3 2.7-2.6.6-1.6 2.2-2.4-1.1-2.4 1.1-1.6-2.2-2.6-.6-.3-2.7-2-1.8 1.1-2.5-.6-2.6 2.3-1.4.9-2.6 2.7.2z"/><path d="M9.5 14.5l5-5"/><circle cx="9.7" cy="9.7" r=".9"/><circle cx="14.3" cy="14.3" r=".9"/></svg>"##

    static let person = ##"<svg viewBox="0 0 24 24"><circle cx="12" cy="8" r="3.5"/><path d="M5 20c.8-3.6 3.6-5.5 7-5.5s6.2 1.9 7 5.5"/></svg>"##

    // Perk card art
    static let rydeMap = ##"<svg viewBox="0 0 320 150"><path fill="none" stroke="rgba(110,120,255,.28)" stroke-width="7" stroke-linecap="round" d="M-10 120 L120 40 L330 70 M60 160 L150 -10 M190 160 L250 -10 M-10 60 L90 90 L330 20 M200 150 L330 110"/></svg>"##
    static let rydeMark = ##"<svg viewBox="0 0 80 120"><path fill="none" stroke="#F2B6FF" stroke-width="13" stroke-linecap="round" d="M14 30 C14 12 66 10 66 34 C66 52 40 54 40 78"/><circle cx="40" cy="102" r="14" fill="#F2B6FF"/></svg>"##
    static let estateArcs = ##"<svg viewBox="0 0 140 150"><g fill="none" stroke="#E68BFF" stroke-width="14" opacity=".85"><path d="M140 150 A118 118 0 0 0 22 32"/><path d="M140 150 A92 92 0 0 0 48 58"/><path d="M140 150 A66 66 0 0 0 74 84"/></g></svg>"##
    static let estateHouse = ##"<svg viewBox="0 0 64 52"><path d="M8 50V24L32 6l24 18v26"/><path d="M16 50V28L32 16l16 12v22"/><path d="M24 50V33l8-6 8 6v17"/></svg>"##
}

struct Icon: View {
    let svg: String
    var color: Color = BM.ink
    var lineWidth: CGFloat = 1.7
    var size: CGFloat = 18

    var body: some View {
        SVGImage(svg: svg, options: .stroke(color, lineWidth))
            .frame(width: size, height: size)
    }
}
