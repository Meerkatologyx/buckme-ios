import SwiftUI

// Mock data — UI only, no real money. Ported from the web app's app.js.

/// Goal ladder: the top goal is $2M.
let GOALS = [5_000, 50_000, 300_000, 1_000_000, 2_000_000]

struct Account: Codable, Equatable {
    var checking: Int
    var savings: Int
}

struct Tx: Codable {
    var kind: String
    var amount: Int
    var label: String
    var at: Double
    /// Who was paid (Pay Someone), by name.
    var to: String? = nil
}

enum Screen: String, CaseIterable, Identifiable {
    case savings, account, payee, amount, transactions, perks, atm, faq
    var id: String { rawValue }
}

/// The ATM picked in ATM Finder (saved on the phone).
struct Destination: Codable, Equatable {
    var name: String
    var address: String
    var lat: Double
    var lon: Double
}

enum AmountMode { case add, save, pay }

enum CreditsMode { case first, later }

struct Preset: Equatable {
    var value: Int
    var label: String
}

enum Tier: String, CaseIterable, Identifiable {
    case standard, silver, gold, premium
    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    /// Checking-account limits by tier.
    var limit: Int {
        switch self {
        case .standard, .silver: return 100_000
        case .gold: return 500_000
        case .premium: return 2_000_000
        }
    }

    var perks: [String] {
        switch self {
        case .standard: return []
        case .silver: return ["ryde"]
        case .gold, .premium: return ["ryde", "estate"]
        }
    }
}

final class AppModel: ObservableObject {
    @Published private(set) var tier: Tier
    @Published var account: Account
    @Published private(set) var navStack: [Screen] = []
    @Published private(set) var zOrder: [Screen: Double] = [.savings: 1, .amount: 2]

    // Amount screen
    @Published private(set) var mode: AmountMode = .add
    @Published private(set) var preset = 0
    @Published private(set) var amount = 0
    @Published var amountText = ""
    @Published private(set) var focusToken = 0

    // Toast
    @Published private(set) var toastText = ""
    @Published private(set) var toastShown = false
    private var toastWork: DispatchWorkItem?

    // Launch flow
    @Published private(set) var splashVisible = true
    @Published private(set) var splashFading = false
    @Published private(set) var credits: CreditsMode? = nil
    @Published private(set) var introVisible = false
    private var launched = false

    @Published private(set) var txVersion = 0
    private var demo = 0
    private let store = UserDefaults.standard

    /// Demo amounts (long-press the logo to cycle). First one matches the purple dashboard screenshot.
    private let demoStates = [1650, 0, 500, 5000, 50000, 300000, 1330800].map { Account(checking: 950, savings: $0) }

    @Published private(set) var destination: Destination?

    init() {
        let t = Tier(rawValue: UserDefaults.standard.string(forKey: "buckme.tier") ?? "") ?? .standard
        tier = t
        account = AppModel.loadAccount(t)
        if let s = UserDefaults.standard.string(forKey: "buckme.destination") {
            destination = try? JSONDecoder().decode(Destination.self, from: Data(s.utf8))
        }
    }

    // MARK: ATM Finder destination

    func setDestination(_ d: Destination?) {
        withAnimation(.easeOut(duration: 0.25)) { destination = d }
        if let d = d, let data = try? JSONEncoder().encode(d), let s = String(data: data, encoding: .utf8) {
            store.set(s, forKey: "buckme.destination")
            showToast("Destination set: \(d.name)")
        } else {
            store.removeObject(forKey: "buckme.destination")
            showToast("Destination removed")
        }
    }

    // MARK: Persistence (same keys as the web app's localStorage)

    private static func loadAccount(_ t: Tier) -> Account {
        if let s = UserDefaults.standard.string(forKey: "buckme.bal.\(t.rawValue)"),
           let a = try? JSONDecoder().decode(Account.self, from: Data(s.utf8)) {
            return a
        }
        return Account(checking: 0, savings: 0)
    }

    private func saveMoney() {
        if let d = try? JSONEncoder().encode(account), let s = String(data: d, encoding: .utf8) {
            store.set(s, forKey: "buckme.bal.\(tier.rawValue)")
        }
    }

    var transactions: [Tx] {
        _ = txVersion
        guard let s = store.string(forKey: "buckme.tx.\(tier.rawValue)"),
              let list = try? JSONDecoder().decode([Tx].self, from: Data(s.utf8)) else { return [] }
        return list
    }

    private func addTx(_ kind: String, _ amount: Int, _ label: String, to: String? = nil) {
        var list = transactions
        list.insert(Tx(kind: kind, amount: amount, label: label, at: Date().timeIntervalSince1970 * 1000, to: to), at: 0)
        if let d = try? JSONEncoder().encode(Array(list.prefix(100))), let s = String(data: d, encoding: .utf8) {
            store.set(s, forKey: "buckme.tx.\(tier.rawValue)")
        }
        txVersion += 1
    }

    func setTier(_ t: Tier) {
        tier = t
        account = AppModel.loadAccount(t)
        store.set(t.rawValue, forKey: "buckme.tier")
        txVersion += 1
    }

    // MARK: Goals

    var reached: Int { GOALS.filter { account.savings >= $0 }.count }
    var nextGoal: Int? { GOALS.first { account.savings < $0 } }
    var toNext: Int { (nextGoal ?? account.savings) - account.savings }
    var progress: Double { nextGoal.map { Double(account.savings) / Double($0) } ?? 1 }
    var nextText: String { nextGoal != nil ? "\(Fmt.money(toNext)) to next goal" : "All goals reached!" }
    var fsNote: String { GOALS.contains(account.savings) ? "Available goal reached!" : nextText }
    var level: MascotLevel { mascotLevel(for: account.savings) }

    /// "Max Balance Reached" only when Checking is at the tier's limit.
    var atLimit: Bool { account.checking >= tier.limit }

    // MARK: Navigation (screen stack)

    func open(_ s: Screen) {
        withAnimation(BM.navAnimation) {
            navStack.append(s)
            zOrder[s] = Double(10 + navStack.count - 1)
        }
    }

    func back() {
        guard !navStack.isEmpty else { return }
        withAnimation(BM.navAnimation) { _ = navStack.popLast() }
    }

    /// Pop screens until `s` is on top (nothing happens if `s` isn't open).
    func back(to s: Screen) {
        guard let i = navStack.lastIndex(of: s) else { return }
        withAnimation(BM.navAnimation) { navStack.removeSubrange((i + 1)...) }
    }

    func isActive(_ s: Screen) -> Bool { navStack.contains(s) }

    // MARK: Moving money (demo only)
    //   add  = Add Money to Checking (Checking screen)      -> Checking goes up (within the tier's limit)
    //   save = Buck Yourself (Family Savings screen)        -> Checking down, Family Savings up
    //   pay  = Pay Someone (Checking screen)                -> Checking goes down
    // Money never comes OUT of Family Savings.

    private var limitRoom: Int { max(0, tier.limit - account.checking) }
    var maxAmount: Int { mode == .add ? limitRoom : account.checking }

    var presets: [Preset] {
        let mx = maxAmount
        if mx <= 0 { return [] }
        let half = (mx / 2 / 100) * 100
        let steps = mode == .add ? [100, 500, 1000, 5000, 10000] : [100, 500, 1000, half]
        let extra: [Int] = mode == .add ? (mx < 10000 ? [mx] : []) : [mx]
        var out: [Int] = []
        for v in (steps + extra).sorted() where v > 0 && v <= mx && !out.contains(v) { out.append(v) }
        return out.enumerated().map { i, v in
            let label: String
            if mode != .add && v == mx { label = "Maximum" }
            else if mode != .add && i == 0 { label = "Minimum" }
            else if mode != .add && v == half && v >= 1000 { label = "Half" }
            else { label = Fmt.fmtShort(v) }
            return Preset(value: v, label: label)
        }
    }

    /// The preset index after the same clamping the web app does on every render.
    var currentPreset: Int {
        let list = presets
        if list.isEmpty { return -2 }
        if preset >= list.count || preset == -2 { return list.count - 1 }
        return preset
    }

    func startAmount(_ m: AmountMode) {
        mode = m
        let list = presets
        if list.isEmpty { preset = -2; amount = 0 }
        else if m == .save { preset = list.count - 1 }                               // all of Checking
        else if m == .add { preset = max(0, list.firstIndex { $0.value == 500 } ?? -1) }
        else { preset = 0 }                                                            // Pay: smallest
        if !list.isEmpty { amount = list[preset].value }
        open(.amount)
        // Add Money: bring up the number pad straight away
        if m == .add && !list.isEmpty {
            amount = 0; preset = -1; amountText = ""
            focusToken += 1
        }
    }

    /// Pay Someone: who the money goes to (picked on the payee list).
    @Published private(set) var payee: Person?

    func choosePayee(_ p: Person) {
        payee = p
        startAmount(.pay)
    }

    var amountTitle: String {
        switch mode {
        case .add: return "Add Money"
        case .save: return "Buck Yourself"
        case .pay: return payee.map { "Pay \($0.name)" } ?? "Pay Someone"
        }
    }
    var amountButton: String {
        switch mode {
        case .add: return "Add Money"
        case .save: return "Buck Yourself"
        case .pay: return payee.map { "Pay \($0.name)" } ?? "Pay"
        }
    }
    var amountDisplay: String { amount != 0 || mode != .add ? Fmt.money(amount) : "" }

    var stepLabel: String {
        let p = currentPreset
        if p == -2 { return mode == .add ? "Limit reached" : "Nothing to move" }
        if p == -1 { return amount == maxAmount && mode != .add ? "Maximum" : "Custom" }
        return presets[p].label
    }

    var prevVisible: Bool { let p = currentPreset; return presets.count > 1 && p != 0 && p != -2 }
    var nextVisible: Bool { let p = currentPreset, c = presets.count; return c > 1 && p != c - 1 && p != -2 }

    var amountError: String {
        let mx = maxAmount, lim = tier.limit
        if mode == .add {
            if account.checking >= lim { return "Checking is at its \(Fmt.short(lim)) limit." }
            if amount > mx { return "Checking is limited to \(Fmt.short(lim)). You can add up to \(Fmt.money(mx))." }
        } else {
            if account.checking <= 0 { return "Add money to Checking first." }
            if amount > mx { return "That's more than you have in Checking." }
        }
        return ""
    }

    var canSubmit: Bool { amount > 0 && amount <= maxAmount }

    private func stepTo(_ i: Int) {
        let list = presets
        guard !list.isEmpty else { return }
        preset = max(0, min(list.count - 1, i))
        amount = list[preset].value
    }

    // From a typed amount, the arrows jump to the nearest choice below / above it.
    func stepPrev() {
        let l = presets, p = currentPreset
        stepTo(p >= 0 ? p - 1 : max(0, l.lastIndex { $0.value < amount } ?? -1))
    }

    func stepNext() {
        let l = presets, p = currentPreset
        guard !l.isEmpty else { return }
        stepTo(p >= 0 ? p + 1 : ((l.firstIndex { $0.value > amount } ?? -1) + l.count) % l.count)
    }

    func beginTyping() { amountText = amount != 0 ? String(amount) : "" }

    func typed(_ raw: String) {
        let digits = String(raw.filter { $0.isASCII && $0.isNumber }.prefix(9))
        amountText = digits
        amount = Int(digits) ?? 0
        preset = -1
    }

    func submitAmount() {
        guard canSubmit else { return }
        switch mode {
        case .add:
            account.checking += amount
            addTx("add", amount, "Added money")
            showToast("Added \(Fmt.money(amount)) to Checking")
        case .save:
            account.checking -= amount
            account.savings += amount
            addTx("save", amount, "Bucked into Family Savings")
            showToast("Bucked \(Fmt.money(amount)) into Family Savings")
        case .pay:
            account.checking -= amount
            if let p = payee {
                addTx("pay", amount, "Paid \(p.name)", to: p.name)
                showToast("Paid \(Fmt.money(amount)) to \(p.name)")
            } else {
                addTx("pay", amount, "Paid someone")
                showToast("Paid \(Fmt.money(amount))")
            }
        }
        saveMoney()
        // Pay Someone: skip the payee list on the way back, land on Checking.
        if mode == .pay { back(to: .account) } else { back() }
    }

    // MARK: Toast

    func showToast(_ s: String) {
        toastText = s
        withAnimation(.timingCurve(0.2, 0.9, 0.3, 1.2, duration: 0.3)) { toastShown = true }
        toastWork?.cancel()
        let w = DispatchWorkItem { [weak self] in
            withAnimation(.easeOut(duration: 0.25)) { self?.toastShown = false }
        }
        toastWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2, execute: w)
    }

    // MARK: Dev: long-press the logo to cycle through every mascot level

    func cycleDemo() {
        demo = (demo + 1) % demoStates.count
        withAnimation(.easeOut(duration: 0.4)) { account = demoStates[demo] }
    }

    // MARK: Launch: loading screen -> (first launch) credits -> intro video -> dashboard

    func launch() {
        guard !launched else { return }
        launched = true
        let welcomed = store.string(forKey: "buckme.welcomed") != nil
        if !welcomed {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.openCredits(first: true) }
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in self?.hideSplash() }
        }
    }

    func openCredits(first: Bool) { credits = first ? .first : .later }

    func creditsButton() {
        let first = credits == .first
        credits = nil
        if first {
            store.set(String(Int(Date().timeIntervalSince1970 * 1000)), forKey: "buckme.agreed")
            startIntro()
        }
    }

    static var introURL: URL? { Bundle.main.url(forResource: "intro", withExtension: "mp4") }

    private func startIntro() {
        if AppModel.introURL != nil { introVisible = true } else { finishWelcome() }
    }

    func finishWelcome() {
        store.set("1", forKey: "buckme.welcomed")
        introVisible = false
        hideSplash()
    }

    private func hideSplash() {
        withAnimation(.easeOut(duration: 0.35)) { splashFading = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.splashVisible = false }
    }
}
