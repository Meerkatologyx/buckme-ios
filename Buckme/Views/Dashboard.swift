import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var m: AppModel
    let width: CGFloat
    var active = true

    var body: some View {
        VStack(spacing: 0) {
            if m.atLimit { MaxBanner() }
            TopBar()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    Button { m.open(.account) } label: {
                        BuckCard(tier: m.tier, width: width - 28, animate: active) {
                            Text(Fmt.money(m.account.checking))
                                .font(BM.font(BuckCard<EmptyView, EmptyView>.balanceFont(width - 28), .bold))
                                .tracking(-1.5)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .shadow(color: m.tier.textShadow, radius: 4, x: 0, y: 2)
                        } bottom: {
                            CheckingPill()
                        }
                    }
                    .buttonStyle(PressScale(scale: 0.98))
                    .accessibilityLabel("Move money to Checking")

                    SavingsTile(active: active)

                    // Perks: Premium, Gold and Silver only (not the standard purple tier)
                    if m.tier != .standard { PerksRow() }

                    ATMTile()
                    FAQs()
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
        .background(BM.bg.ignoresSafeArea())
    }
}

/// Red "Max Balance Reached" bar when Checking is at the tier's limit.
struct MaxBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Icon(svg: Icons.warn, color: .white, lineWidth: 2, size: 17)
            Text("Max Balance Reached")
        }
        .font(BM.font(15, .bold))
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .padding(.horizontal, 16)
        .background(BM.red.ignoresSafeArea(edges: .top))
    }
}

struct TopBar: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        HStack {
            // Logo mark — long-press to cycle through every mascot level (dev)
            BMark(color: BM.purple)
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 0.6) { m.cycleDemo() }
                .accessibilityLabel("Buckme")
            Spacer()
            ProfileMenu()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .frame(height: 52)
        .background(Color.white.ignoresSafeArea(edges: .top))
    }
}

/// Tap the profile pictures: account plan switcher + Credits.
struct ProfileMenu: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        Menu {
            Section("Account Plan") {
                Picker("Account Plan", selection: Binding(get: { m.tier }, set: { m.setTier($0) })) {
                    ForEach(Tier.allCases) { t in Text(t.title).tag(t) }
                }
                .pickerStyle(.inline)
            }
            Section {
                Button { m.openCredits(first: false) } label: { Label("Credits", systemImage: "info.circle") }
            }
        } label: {
            HStack(spacing: 6) {
                Text(m.tier.title.uppercased())
                    .font(BM.font(9, .bold))
                    .tracking(9 * 0.15)
                    .foregroundColor(m.tier.pillText)
                    .padding(.horizontal, 7)
                    .frame(height: 20)
                    .background(Capsule().fill(m.tier.pillGradient))
                Avatars()
            }
            .contentShape(Rectangle())
        }
        .menuOrder(.fixed)
        .accessibilityLabel("Profile menu")
    }
}

/// Two overlapping profile pictures (the second sits on top, like the web app).
struct Avatars: View {
    var body: some View {
        HStack(spacing: -10) {
            Avatar(image: "AvatarMale")
            Avatar(image: "AvatarFemale").zIndex(1)
        }
    }
}

struct Avatar: View {
    var image: String? = nil
    var body: some View {
        ZStack {
            if let name = image, let ui = UIImage(named: name) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                placeholder
            }
        }
        .frame(width: 32, height: 32)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
    }

    /// The web app's default "no photo" person.
    private var placeholder: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "C9C7D1"), Color(hex: "AEABB8")], startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in
                let c = Color(hex: "F4F3F7")
                ctx.fill(Path(ellipseIn: CGRect(x: size.width / 2 - 5.5, y: 6, width: 11, height: 11)), with: .color(c))
                ctx.fill(Path(ellipseIn: CGRect(x: size.width / 2 - 11, y: size.height - 8, width: 22, height: 16)), with: .color(c))
            }
        }
        .frame(width: 32, height: 32)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
    }
}

struct SavingsTile: View {
    @EnvironmentObject var m: AppModel
    var active = true

    var body: some View {
        let level = m.level
        Button { m.open(.savings) } label: {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: level.well.0), Color(hex: level.well.1)], startPoint: .top, endPoint: .bottom))
                    MascotView(savings: m.account.savings, size: 112, active: active)
                }
                .frame(height: 150)

                Text(Fmt.money(m.account.savings))
                    .font(BM.font(26, .bold))
                    .foregroundColor(BM.purple)
                    .padding(.top, 2)
                ProgressBar(progress: m.progress).frame(width: 170)
                Text(m.nextText).font(BM.font(14)).foregroundColor(BM.gray)
                DarkPill {
                    Icon(svg: Icons.pig, color: BM.ink, size: 20)
                    Text("Family Savings")
                }
                .padding(.top, 2)
            }
            .padding(EdgeInsets(top: 10, leading: 10, bottom: 14, trailing: 10))
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(BM.purple.opacity(0.55), lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
    }
}

struct PerksRow: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        Button { m.open(.perks) } label: {
            HStack(spacing: 12) {
                CardThumb(tier: m.tier)
                Text("Perks").font(BM.font(16, .medium)).foregroundColor(BM.ink)
                Spacer()
                Icon(svg: Icons.chevronRight, color: BM.purple, lineWidth: 2, size: 20)
            }
            .padding(.horizontal, 12)
            .frame(height: 58)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
    }
}

/// ATM Finder: tap to open the map. The pill removes the current destination (or finds one if none is set).
struct ATMTile: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        VStack(spacing: 10) {
            Button { m.open(.atm) } label: {
                HStack(alignment: .bottom) {
                    Icon(svg: Icons.atm, color: BM.purple, lineWidth: 2, size: 52)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        if let d = m.destination {
                            Text(d.name)
                                .font(BM.font(13, .medium))
                                .foregroundColor(BM.gray)
                                .lineLimit(1)
                        }
                        Text("ATM Finder")
                            .font(BM.font(22, .heavy))
                            .tracking(-0.3)
                            .foregroundColor(BM.ink)
                    }
                    .padding(.bottom, 2)
                }
                .padding(.leading, 8).padding(.trailing, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())

            Button {
                if m.destination != nil { m.setDestination(nil) } else { m.open(.atm) }
            } label: {
                DarkPill {
                    Icon(svg: Icons.destination, color: BM.ink, size: 18)
                    Text(m.destination != nil ? "Remove Destination" : "Find an ATM")
                }
                .contentShape(Capsule())
            }
            .buttonStyle(PressScale())
        }
        .padding(EdgeInsets(top: 12, leading: 10, bottom: 12, trailing: 10))
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color(hex: "4A4458"), lineWidth: 2))
    }
}

struct FAQs: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("FAQs").font(BM.font(14, .semibold)).foregroundColor(BM.label).padding(.leading, 4)
            Button { m.open(.faq) } label: {
                HStack {
                    Text("How do limits work?").font(BM.font(15)).foregroundColor(BM.ink)
                    Spacer()
                    Icon(svg: Icons.chevronRight, color: BM.label, lineWidth: 2.2, size: 16)
                        .frame(width: 28, height: 28)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: "F1F0F4")))
                }
                .padding(.leading, 14).padding(.trailing, 10)
                .frame(height: 48)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
        }
        .padding(.top, 2)
    }
}
