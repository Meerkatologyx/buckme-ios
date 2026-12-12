import SwiftUI

// MARK: - Family Savings

struct SavingsScreen: View {
    @EnvironmentObject var m: AppModel
    var active = true

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Family Savings") { m.back() }
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                MascotView(savings: m.account.savings, size: 150, active: active)
                VStack(spacing: 10) {
                    Text(Fmt.money(m.account.savings)).font(BM.font(26, .bold)).foregroundColor(BM.ink)
                    Text(m.level.name)
                        .font(BM.font(14, .medium))
                        .foregroundColor(BM.ink.opacity(0.75))
                        .padding(.horizontal, 12)
                        .frame(height: 26)
                        .overlay(Capsule().strokeBorder(BM.hair, lineWidth: 1.2))
                    HStack(spacing: 12) {
                        ForEach(0..<GOALS.count, id: \.self) { i in GoalDot(on: i < m.reached) }
                    }
                    .padding(.top, 2)
                    Text(m.fsNote).font(BM.font(14)).foregroundColor(BM.gray)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.85)))
                .padding(.top, 14)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 24)

            BottomSheet {
                Button("Buck Yourself") { m.startAmount(.save) }.buttonStyle(BMButtonStyle(primary: true))
                Button("View Transactions") { m.open(.transactions) }.buttonStyle(BMButtonStyle(primary: false))
            }
        }
        .background(BM.sheetGray.ignoresSafeArea())
    }
}

// MARK: - Checking Account

struct AccountScreen: View {
    @EnvironmentObject var m: AppModel
    let width: CGFloat
    var active = true

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Checking Account") { m.back() }
            ScrollView(showsIndicators: false) {
                BuckCard(tier: m.tier, width: width - 32, animate: active) {
                    Text(Fmt.money(m.account.checking))
                        .font(BM.font(BuckCard<EmptyView, EmptyView>.balanceFont(width - 28), .bold))
                        .tracking(-1.5)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .shadow(color: m.tier.textShadow, radius: 4, x: 0, y: 2)
                } bottom: {
                    CheckingPill()
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 20)
            }
            BottomSheet {
                Button("Pay Someone") { m.open(.payee) }.buttonStyle(BMButtonStyle(primary: true))
                Button("Add Money") { m.startAmount(.add) }.buttonStyle(BMButtonStyle(primary: false))
                Button("View Transactions") { m.open(.transactions) }.buttonStyle(BMButtonStyle(primary: false))
            }
        }
        .background(BM.sheetGray.ignoresSafeArea())
    }
}

// MARK: - Amount (Add Money / Buck Yourself / Pay Someone) — UI only, no real money

struct AmountScreen: View {
    @EnvironmentObject var m: AppModel
    let width: CGFloat
    var active = true
    @FocusState private var focused: Bool

    private var save: Bool { m.mode == .save }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: m.amountTitle) { focused = false; m.back() }
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    if save { whiteBox } else { purpleCard }
                    Text("Tap the amount to type any number")
                        .font(BM.font(13))
                        .foregroundColor(Color(hex: "5F5C66"))
                        .frame(maxWidth: .infinity)
                        .padding(.top, -2)
                    accounts
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.interactively)
            .contentShape(Rectangle())
            .onTapGesture { focused = false }

            BottomSheet {
                if !m.amountError.isEmpty {
                    Text(m.amountError)
                        .font(BM.font(13, .semibold))
                        .foregroundColor(Color(hex: "D7263D"))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, -2)
                }
                Button(m.amountButton) { focused = false; m.submitAmount() }
                    .buttonStyle(BMButtonStyle(primary: true))
                    .disabled(!m.canSubmit)
                Button("Cancel") { focused = false; m.back() }
                    .buttonStyle(BMButtonStyle(primary: false))
            }
        }
        .background(BM.sheetGray.ignoresSafeArea())
        .onChange(of: m.focusToken) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { focused = true }
        }
        .onChange(of: focused) { isFocused in
            if isFocused {
                m.beginTyping()
                // select the whole number so typing replaces it (like input.select() on the web)
                DispatchQueue.main.async {
                    UIApplication.shared.sendAction(#selector(UIResponder.selectAll(_:)), to: nil, from: nil, for: nil)
                }
            }
        }
        .onChange(of: active) { isActive in if !isActive { focused = false } }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focused = false }.font(BM.font(17, .semibold)).tint(BM.purple)
            }
        }
    }

    private var inputBinding: Binding<String> {
        Binding(get: { focused ? m.amountText : m.amountDisplay },
                set: { if focused { m.typed($0) } })
    }

    private func amountField(size: CGFloat, color: Color, align: TextAlignment, placeholder: Color) -> some View {
        TextField("", text: inputBinding, prompt: Text("$0").foregroundColor(placeholder))
            .keyboardType(.numberPad)
            .focused($focused)
            .font(BM.font(size, .bold))
            .multilineTextAlignment(align)
            .foregroundColor(color)
            .tint(color)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityLabel("Amount")
    }

    /// Add Money / Pay: the same purple card as the dashboard, showing the amount to move.
    private var purpleCard: some View {
        BuckCard(tier: m.tier, width: width - 32, animate: active) {
            amountField(size: BuckCard<EmptyView, EmptyView>.balanceFont(width - 28), color: .white, align: .trailing,
                        placeholder: .white.opacity(0.55))
                .tracking(-1.5)
                .padding(.bottom, 2)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Color.white.opacity(focused ? 0.7 : 0)).frame(height: 2)
                }
        } bottom: {
            stepper(light: true)
        }
    }

    /// Buck Yourself: plain white amount box (like the in-game screen).
    private var whiteBox: some View {
        VStack(spacing: 0) {
            amountField(size: 40, color: BM.purple, align: .center, placeholder: BM.purple.opacity(0.4))
                .tracking(-0.8)
                .padding(.bottom, 2)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(BM.purple.opacity(focused ? 0.4 : 0)).frame(height: 2)
                }
            stepper(light: false).padding(.top, 12)
        }
        .padding(EdgeInsets(top: 20, leading: 8, bottom: 6, trailing: 8))
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))
    }

    private func stepper(light: Bool) -> some View {
        let tint = light ? Color.white : BM.label
        return HStack {
            Button { focused = false; m.stepPrev() } label: {
                Icon(svg: Icons.chevronLeft, color: tint, lineWidth: 2.2, size: 18).frame(width: 40, height: 36).contentShape(Rectangle())
            }
            .opacity(m.prevVisible ? 1 : 0)
            .disabled(!m.prevVisible)
            .accessibilityLabel("Smaller amount")
            Spacer()
            Text(m.stepLabel)
            Spacer()
            Button { focused = false; m.stepNext() } label: {
                Icon(svg: Icons.chevronRight, color: tint, lineWidth: 2.2, size: 18).frame(width: 40, height: 36).contentShape(Rectangle())
            }
            .opacity(m.nextVisible ? 1 : 0)
            .disabled(!m.nextVisible)
            .accessibilityLabel("Larger amount")
        }
        .font(BM.font(light ? 17 : 16, .medium))
        .foregroundColor(tint)
        .padding(.horizontal, 8)
        .frame(height: 40)
        .background {
            if light {
                Capsule().fill(Color.white.opacity(0.06))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.9), lineWidth: 1.5))
            } else {
                VStack { Rectangle().fill(BM.hair).frame(height: 1); Spacer() }
            }
        }
    }

    private var accounts: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    CardThumb(tier: m.tier, width: 34, height: 23, radius: 5, patternTile: 13)
                    Text("Checking Account").font(BM.font(16, .medium)).foregroundColor(BM.ink)
                }
                Text(Fmt.money(m.account.checking)).font(BM.font(17, .bold)).foregroundColor(BM.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 14)

            if m.mode == .pay, let p = m.payee {
                Rectangle().fill(BM.hair).frame(height: 1)
                    .overlay(alignment: .trailing) {
                        Icon(svg: Icons.arrowDown, color: BM.gray, lineWidth: 2, size: 13)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.white))
                            .overlay(Circle().strokeBorder(BM.hair, lineWidth: 1))
                    }
                    .zIndex(1)
                HStack(spacing: 10) {
                    PersonPhoto(person: p, size: 38)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("To").font(BM.font(13)).foregroundColor(BM.gray)
                        Text(p.name).font(BM.font(17, .bold)).foregroundColor(BM.ink)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
            }

            if save {
                Rectangle().fill(BM.hair).frame(height: 1)
                    .overlay(alignment: .trailing) {
                        Icon(svg: Icons.arrowDown, color: BM.gray, lineWidth: 2, size: 13)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.white))
                            .overlay(Circle().strokeBorder(BM.hair, lineWidth: 1))
                    }
                    .zIndex(1)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Icon(svg: Icons.pig, color: BM.purple, size: 19)
                            .frame(width: 34, height: 26)
                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(BM.purple, lineWidth: 1.5))
                        Text("Family Savings").font(BM.font(16, .medium)).foregroundColor(BM.ink)
                    }
                    Text(Fmt.money(m.account.savings)).font(BM.font(17, .bold)).foregroundColor(BM.ink)
                    HStack(spacing: 6) {
                        let r = m.reached
                        GoalDot(on: r > 0, size: 18, iconSize: 11, lineWidth: 2.4)
                        Text("Goal \(Fmt.short(r > 0 ? GOALS[r - 1] : (m.nextGoal ?? GOALS[GOALS.count - 1])))")
                            .font(BM.font(14, .semibold))
                            .foregroundColor(BM.purple)
                    }
                    ProgressBar(progress: m.progress).padding(.top, 6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 14)
            }
        }
        .padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))
    }
}

// MARK: - Transactions

struct TransactionsScreen: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Transactions") { m.back() }
            ScrollView(showsIndicators: false) {
                let list = m.transactions
                VStack(spacing: 0) {
                    if list.isEmpty {
                        Text("No transactions yet.")
                            .font(BM.font(15))
                            .foregroundColor(BM.gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                            .padding(.horizontal, 16)
                    } else {
                        ForEach(Array(list.enumerated()), id: \.offset) { i, t in
                            if i > 0 { Rectangle().fill(BM.hair).frame(height: 1) }
                            TxRow(tx: t)
                        }
                    }
                }
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 24)
            }
        }
        .background(BM.sheetGray.ignoresSafeArea())
    }
}

struct TxRow: View {
    let tx: Tx
    private var plain: Bool { tx.kind == "pay" || tx.kind == "save" }
    private var icon: String { ["add": "+", "save": "↓", "pay": "↗", "buck": "↙"][tx.kind] ?? "•" }
    private var sign: String { ["add": "+", "save": "−", "pay": "−", "buck": "+"][tx.kind] ?? "" }

    var body: some View {
        HStack(spacing: 12) {
            if let p = PEOPLE.first(where: { $0.name == tx.to }) {
                PersonPhoto(person: p, size: 34)
            } else {
                Text(icon)
                    .font(BM.font(17, .bold))
                    .foregroundColor(plain ? BM.ink : BM.purple)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(plain ? Color(hex: "F3F2F6") : Color(hex: "EFE8FD")))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(tx.label).font(BM.font(15, .semibold)).foregroundColor(BM.ink)
                Text(Fmt.txDate(tx.at)).font(BM.font(13)).foregroundColor(BM.gray)
            }
            Spacer()
            Text(sign + Fmt.money(tx.amount))
                .font(BM.font(16, .bold))
                .foregroundColor(plain ? BM.ink : BM.purple)
        }
        .padding(14)
    }
}

// MARK: - Perks (per tier)

struct PerksScreen: View {
    @EnvironmentObject var m: AppModel
    let width: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Perks") { m.back() }
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    if m.tier.perks.isEmpty {
                        Text("No perks on this plan.")
                            .font(BM.font(15))
                            .foregroundColor(BM.gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    } else {
                        ForEach(m.tier.perks, id: \.self) { k in PerkCard(kind: k, width: width) }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
        .background(BM.sheetGray.ignoresSafeArea())
    }
}

struct PerkCard: View {
    let kind: String
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if kind == "ryde" { RydeArt(vw: width) } else { EstateArt(vw: width) }
            }
            .aspectRatio(2.05, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            HStack(alignment: .top, spacing: 8) {
                Icon(svg: Icons.badge, color: Color(hex: "6B6872"), lineWidth: 1.5, size: 22).padding(.top, -1)
                Text(kind == "ryde" ? "20% off all RydeMe journeys" : "20% off garage purchases")
                    .font(BM.font(16))
                    .foregroundColor(Color(hex: "55525C"))
                    .lineSpacing(3)
            }
            .padding(.top, 12)
            .padding(.horizontal, 6)
        }
        .padding(EdgeInsets(top: 12, leading: 12, bottom: 14, trailing: 12))
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(BM.hair, lineWidth: 1.5))
    }
}

/// Dark night-map card: lowercase wordmark on the left, big pink marker on the right.
struct RydeArt: View {
    let vw: CGFloat
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .topLeading) {
                CSSRadial.ellipse(stops([("2A2F8F", 0), ("191B4F", 0.45), ("0D0E24", 1)]), at: UnitPoint(x: 0.85, y: 0.6), rx: 1.2, ry: 1.4)
                    .background(Color(hex: "0D0E24"))
                SVGImage(svg: Icons.rydeMap, options: { var o = SVGRenderOptions(); o.stretch = true; return o }())
                Text("rydeme")
                    .font(BM.rounded(min(40, max(30, vw * 0.10)), .bold))
                    .tracking(-0.5)
                    .foregroundColor(Color(hex: "F6D4FF"))
                    .shadow(color: Color.rgba(220, 140, 255, 0.35), radius: 6, x: 0, y: 2)
                    .offset(x: w * 0.08, y: h * 0.28)
                SVGImage(svg: Icons.rydeMark)
                    .frame(width: h * 0.88 * 80 / 120, height: h * 0.88)
                    .offset(x: w - w * 0.07 - h * 0.88 * 80 / 120, y: h * 0.06)
            }
            .frame(width: w, height: h, alignment: .topLeading)
        }
    }
}

/// Purple card: pink line-art house over a stacked white wordmark, pink arcs on the right.
struct EstateArt: View {
    let vw: CGFloat
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .topLeading) {
                cssLinear(120, stops([("3A1C9A", 0), ("5326C4", 0.55), ("6C34DA", 1)]), aspect: 2.05)
                SVGImage(svg: Icons.estateArcs)
                    .frame(width: h * 140 / 150, height: h)
                    .offset(x: w - h * 140 / 150)
                VStack(spacing: 0) {
                    let iw = min(72, max(56, vw * 0.17))
                    Icon(svg: Icons.estateHouse, color: Color(hex: "F2A8FF"), lineWidth: 3.2, size: iw)
                        .frame(width: iw, height: iw * 52 / 64)
                    Text("VICE CITY")
                        .font(BM.font(min(28, max(22, vw * 0.07)), .heavy))
                        .tracking(0.5)
                        .padding(.top, 6)
                    Text("REAL ESTATE")
                        .font(BM.font(min(13, max(11, vw * 0.034)), .heavy))
                        .tracking(min(13, max(11, vw * 0.034)) * 0.12)
                        .padding(.top, 3)
                }
                .foregroundColor(.white)
                .frame(height: h)
                .offset(x: w * 0.09)
            }
            .frame(width: w, height: h, alignment: .topLeading)
        }
    }
}
