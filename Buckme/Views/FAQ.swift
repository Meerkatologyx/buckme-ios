import SwiftUI

/// "How do limits work?": a short brief that matches how the app actually behaves.
struct FAQScreen: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "FAQs") { m.back() }
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("How do limits work?")
                        .font(BM.font(24, .heavy))
                        .tracking(-0.3)
                        .foregroundColor(BM.ink)
                    Text("Every Buckme plan caps how much your Checking Account can hold. Family Savings has no cap, so you can buck in as much as you like.")
                        .font(BM.font(15))
                        .foregroundColor(BM.label)
                        .lineSpacing(3)

                    Text("Checking limits")
                        .font(BM.font(14, .semibold))
                        .foregroundColor(BM.label)
                        .padding(.top, 6)
                        .padding(.leading, 4)
                    VStack(spacing: 0) {
                        ForEach(Tier.allCases) { t in
                            if t != Tier.allCases.first { Rectangle().fill(BM.hair).frame(height: 1) }
                            tierRow(t)
                        }
                    }
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))

                    Text("Good to know")
                        .font(BM.font(14, .semibold))
                        .foregroundColor(BM.label)
                        .padding(.top, 6)
                        .padding(.leading, 4)
                    VStack(alignment: .leading, spacing: 16) {
                        point(Icons.card, "Adding money",
                              "Add Money tops up Checking until you reach your plan's limit. The amount picker won't let you go over.")
                        point(Icons.warn, "Max Balance Reached",
                              "When Checking is full, a red banner appears at the top and your card shows your limit. You can't add more until you make room.")
                        point(Icons.pig, "Making room",
                              "Buck money into Family Savings or pay someone to bring Checking back under the limit. Money never comes back out of Family Savings.")
                        point(Icons.check, "Savings goals",
                              "Family Savings goals are \(GOALS.map { Fmt.short($0) }.joined(separator: ", ")). Each goal you pass lights up a dot and levels up your buddy.")
                        point(Icons.person, "Switching plans",
                              "Tap the profile pictures at the top to switch plans. Each plan keeps its own balances and history.")
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))

                    Text("Buckme is just for fun. No real money ever moves.")
                        .font(BM.font(13))
                        .foregroundColor(BM.gray)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 24)
            }
        }
        .background(BM.sheetGray.ignoresSafeArea())
    }

    private func perksText(_ t: Tier) -> String {
        switch t {
        case .standard: return "No perks"
        case .silver: return "RydeMe perk"
        case .gold, .premium: return "RydeMe + Real Estate perks"
        }
    }

    private func tierRow(_ t: Tier) -> some View {
        HStack(spacing: 12) {
            CardThumb(tier: t, width: 40, height: 27, radius: 5, patternTile: 14)
            VStack(alignment: .leading, spacing: 2) {
                Text(t.title).font(BM.font(16, .semibold)).foregroundColor(BM.ink)
                Text(perksText(t)).font(BM.font(13)).foregroundColor(BM.gray)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(Fmt.short(t.limit)).font(BM.font(17, .bold)).foregroundColor(BM.purple)
                if t == m.tier {
                    Text("YOUR PLAN").font(BM.font(10, .bold)).tracking(1).foregroundColor(BM.purple.opacity(0.8))
                }
            }
        }
        .padding(14)
    }

    private func point(_ icon: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Icon(svg: icon, color: BM.purple, size: 17)
                .frame(width: 30, height: 30)
                .background(Circle().fill(Color(hex: "EFE8FD")))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(BM.font(15, .semibold)).foregroundColor(BM.ink)
                Text(body).font(BM.font(14)).foregroundColor(BM.label).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
