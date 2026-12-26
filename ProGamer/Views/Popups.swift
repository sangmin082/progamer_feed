import SwiftUI

/// 화면 가운데 뜨는 소식 카드
struct PopupView: View {
    let news: Announcement
    let onClose: () -> Void

    @Environment(GameModel.self) private var model
    @Environment(AdsManager.self) private var ads

    @State private var shown = false

    var body: some View {
        ZStack {
            Theme.ink.opacity(0.72)
                .ignoresSafeArea()
            if news.confetti {
                Confetti()
                    .ignoresSafeArea()
            }
            VStack(spacing: 10) {
                ArtIcon(news.art, size: 84)
                    .rotationEffect(.degrees(shown ? 0 : -25))
                Text(news.title)
                    .font(.display(26))
                    .multilineTextAlignment(.center)
                Text(news.message)
                    .font(.label(15))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onClose) {
                    Text(news.button)
                        .font(.display(20))
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                }
                .buttonStyle(ChunkyButtonStyle(fill: Theme.yellow, radius: 16, line: 4))
                .padding(.top, 6)
                .accessibilityIdentifier("popupButton")
                if let bonus = news.adBonus, ads.rewardedReady {
                    Button {
                        ads.showRewarded { earned in
                            if earned { model.claimAdBonus(bonus) }
                            onClose()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            ArtIcon("icAd", size: 24)
                            Text("광고 보고 2배 받기")
                                .font(.display(17))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                    }
                    .buttonStyle(ChunkyButtonStyle(fill: Theme.pink, text: .white, radius: 16, line: 4))
                    .accessibilityIdentifier("popupAdButton")
                }
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 18)
            .padding(.top, 20)
            .padding(.bottom, 14)
            .panel(radius: 24, line: 4, depth: 6)
            .padding(.horizontal, 36)
            .scaleEffect(shown ? 1 : 0.7)
            .accessibilityAddTraits(.isModal)
        }
        .onAppear {
            withAnimation(.spring(duration: 0.4, bounce: 0.45)) { shown = true }
        }
    }
}

/// 위에서 떨어지는 색종이
struct Confetti: View {
    @State private var start = Date()
    private let colors = [Theme.pink, Theme.yellow, Theme.cyan, Theme.mint, Theme.violet]

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSince(start)
                let width = Double(size.width)
                let height = Double(size.height)
                for index in 0..<48 {
                    let seed = Double(index)
                    let x: Double = fraction(sin(seed * 12.9898) * 43758.5453) * width
                    let speed: Double = 110 + fraction(seed * 0.37) * 170
                    let travel: Double = t * speed + fraction(seed * 0.71) * height
                    let y: Double = travel.truncatingRemainder(dividingBy: height + 40) - 20
                    let sway: Double = sin(t * 2 + seed) * 10
                    var piece = context
                    piece.translateBy(x: CGFloat(x + sway), y: CGFloat(y))
                    piece.rotate(by: .radians(t * 3 + seed))
                    piece.fill(Path(CGRect(x: -5, y: -3, width: 10, height: 6)), with: .color(colors[index % colors.count]))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func fraction(_ value: Double) -> Double {
        value - value.rounded(.down)
    }
}
