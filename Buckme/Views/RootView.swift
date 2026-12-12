import SwiftUI
import AVFoundation

struct RootView: View {
    @StateObject private var m = AppModel()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                AppScreens(width: geo.size.width)
                ToastView()
                if m.splashVisible {
                    SplashView().opacity(m.splashFading ? 0 : 1).zIndex(50)
                }
                if m.introVisible {
                    IntroView().zIndex(60).transition(.opacity)
                }
                if let mode = m.credits {
                    CreditsView(first: mode == .first).zIndex(70).transition(.opacity)
                }
            }
        }
        .environmentObject(m)
        .preferredColorScheme(.light)
        .onAppear { m.launch() }
    }
}

/// The screen stack: dashboard underneath, other screens slide in from the right (and swipe back from the edge).
struct AppScreens: View {
    @EnvironmentObject var m: AppModel
    let width: CGFloat
    @State private var drag: CGFloat = 0
    @State private var dragging = false

    var body: some View {
        let stack = m.navStack
        ZStack {
            DashboardView(width: width, active: stack.isEmpty && !m.splashVisible)
                .offset(x: dashboardOffset(stack))
                .allowsHitTesting(stack.isEmpty)

            ForEach(Screen.allCases) { s in
                let active = stack.contains(s)
                let top = stack.last == s
                screen(s, top: top)
                    .offset(x: active ? (top ? drag : 0) : width + 32)
                    .shadow(color: .black.opacity(active ? 0.08 : 0), radius: 12, x: -8, y: 0)
                    .zIndex(m.zOrder[s] ?? 0)
                    .allowsHitTesting(top)
            }
        }
        .simultaneousGesture(edgeSwipe)
    }

    private func dashboardOffset(_ stack: [Screen]) -> CGFloat {
        if stack.isEmpty { return 0 }
        if stack.count == 1 { return -0.3 * width * (1 - min(1, drag / width)) }
        return -0.3 * width
    }

    @ViewBuilder private func screen(_ s: Screen, top: Bool) -> some View {
        switch s {
        case .savings: SavingsScreen(active: top)
        case .account: AccountScreen(width: width, active: top)
        case .payee: PayeeScreen()
        case .amount: AmountScreen(width: width, active: top)
        case .transactions: TransactionsScreen()
        case .perks: PerksScreen(width: width)
        case .atm: ATMScreen(active: top)
        case .faq: FAQScreen()
        }
    }

    /// The phone's back swipe: drag from the left edge to go back.
    private var edgeSwipe: some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .global)
            .onChanged { v in
                guard !m.navStack.isEmpty else { return }
                if !dragging {
                    guard v.startLocation.x < 28, abs(v.translation.width) > abs(v.translation.height) else { return }
                    dragging = true
                }
                drag = max(0, v.translation.width)
            }
            .onEnded { v in
                guard dragging else { return }
                dragging = false
                if v.translation.width > width * 0.33 || v.predictedEndTranslation.width > width * 0.6 {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    withAnimation(BM.navAnimation) { drag = 0 }
                    m.back()
                } else {
                    withAnimation(BM.navAnimation) { drag = 0 }
                }
            }
    }
}

// MARK: - Toast

struct ToastView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        VStack {
            Spacer()
            Text(m.toastText)
                .font(BM.font(15, .semibold))
                .foregroundColor(.white)
                .lineLimit(1)
                .padding(.vertical, 12)
                .padding(.horizontal, 18)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(BM.ink))
                .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 8)
                .padding(.bottom, 28)
                .opacity(m.toastShown ? 1 : 0)
                .offset(y: m.toastShown ? 0 : 20)
        }
        .allowsHitTesting(false)
        .zIndex(100)
    }
}

// MARK: - Splash (loading screen)

struct SplashView: View {
    @State private var popped = false
    var body: some View {
        ZStack {
            BM.purpleScreen
            PatternView()
            ShineView()
            VStack(spacing: 10) {
                LogoBadge(size: 140)
                Text("buckme").font(BM.rounded(44, .semibold)).tracking(-0.5).foregroundColor(.white)
            }
            .offset(y: -20)
            .scaleEffect(popped ? 1 : 0.92)
            .opacity(popped ? 1 : 0)
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { popped = true }
        }
    }
}

// MARK: - Credits (first launch: Continue = agree to the terms; later: Close)

struct CreditsView: View {
    @EnvironmentObject var m: AppModel
    let first: Bool

    var body: some View {
        ZStack {
            BM.purpleScreen.ignoresSafeArea()
            PatternView().ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    LogoBadge(size: 84)
                    Text("buckme").font(BM.rounded(30, .semibold)).tracking(-0.5).padding(.top, 4)
                    Text("Credits").font(BM.font(24, .heavy)).tracking(-0.3).padding(.top, 22)

                    VStack(spacing: 0) {
                        row("Created by") { Text("GTA Apps") }
                        divider
                        row("Website") { Text("gta-apps.com") }
                        divider
                        row("TikTok") {
                            Link(destination: URL(string: "https://www.tiktok.com/@gta.apps.xyz")!) {
                                Text("@gta.apps.xyz").underline()
                            }
                        }
                        divider
                        row("App") { Text("Buckme") }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 16)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.12)))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                    .padding(.top, 16)

                    Text("Buckme is a free, fan-made app inspired by Grand Theft Auto VI. It isn't affiliated with, endorsed by, or connected to Rockstar Games or Take-Two Interactive. Grand Theft Auto and related names belong to their owners.")
                        .font(BM.font(14))
                        .lineSpacing(4)
                        .foregroundColor(.white.opacity(0.88))
                        .padding(.top, 18)
                    Text("© 2026 GTA Apps · gta-apps.com. All rights reserved.")
                        .font(BM.font(14, .semibold))
                        .padding(.top, 12)

                    if first {
                        (Text("By tapping ") + Text("Continue").bold() + Text(", you agree not to copy, reproduce, share or redistribute this app or any of its content, in whole or in part."))
                            .font(BM.font(14))
                            .lineSpacing(3)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 14)
                            .frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.black.opacity(0.16)))
                            .padding(.top, 20)
                    }

                    Button { withAnimation(.easeOut(duration: 0.2)) { m.creditsButton() } } label: {
                        Text(first ? "Continue" : "Close")
                            .font(BM.font(17, .bold))
                            .foregroundColor(BM.purple)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
                            .shadow(color: Color.rgba(40, 6, 110, 0.3), radius: 12, x: 0, y: 10)
                    }
                    .buttonStyle(PressScale())
                    .padding(.top, 18)
                }
                .multilineTextAlignment(.center)
                .foregroundColor(.white)
                .frame(maxWidth: 420)
                .padding(.horizontal, 22)
                .padding(.top, 40)
                .padding(.bottom, 32)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var divider: some View { Rectangle().fill(Color.white.opacity(0.18)).frame(height: 1) }

    private func row<V: View>(_ label: String, @ViewBuilder value: () -> V) -> some View {
        HStack(spacing: 12) {
            Text(label).foregroundColor(.white.opacity(0.82))
            Spacer()
            value().font(BM.font(16, .bold)).foregroundColor(.white)
        }
        .font(BM.font(16))
        .padding(.vertical, 12)
    }
}

// MARK: - Intro video (first launch). Drop an `intro.mp4` into the Buckme folder to enable it.

struct IntroView: View {
    @EnvironmentObject var m: AppModel
    @State private var player: AVPlayer? = nil

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            if let p = player { PlayerLayerView(player: p).ignoresSafeArea() }
            Button("Skip") { finish() }
                .font(BM.font(15, .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .frame(height: 34)
                .background(Capsule().fill(Color.black.opacity(0.45)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
                .padding(.top, 12)
                .padding(.trailing, 16)
        }
        .onAppear {
            guard let url = AppModel.introURL else { m.finishWelcome(); return }
            try? AVAudioSession.sharedInstance().setCategory(.playback)
            let p = AVPlayer(url: url)
            player = p
            NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: p.currentItem, queue: .main) { _ in
                finish()
            }
            p.play()
        }
    }

    private func finish() {
        player?.pause()
        player = nil
        withAnimation(.easeOut(duration: 0.3)) { m.finishWelcome() }
    }
}

final class PlayerUIView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer
    func makeUIView(context: Context) -> PlayerUIView {
        let v = PlayerUIView()
        v.backgroundColor = .black
        v.playerLayer.videoGravity = .resizeAspectFill
        v.playerLayer.player = player
        return v
    }
    func updateUIView(_ uiView: PlayerUIView, context: Context) { uiView.playerLayer.player = player }
}
