import SwiftUI

enum Theme {
    static let background = Color(red: 0.05, green: 0.06, blue: 0.11)
    static let card = Color(red: 0.10, green: 0.12, blue: 0.20)
    static let cardRaised = Color(red: 0.15, green: 0.17, blue: 0.28)
    static let accent = Color(red: 0.36, green: 0.85, blue: 1.0)
    static let violet = Color(red: 0.62, green: 0.45, blue: 1.0)
    static let gold = Color(red: 1.0, green: 0.80, blue: 0.30)
    static let win = Color(red: 0.35, green: 0.90, blue: 0.55)
    static let lose = Color(red: 1.0, green: 0.42, blue: 0.45)
    static let dim = Color.white.opacity(0.55)

    static let heroGradient = LinearGradient(colors: [accent, violet], startPoint: .topLeading, endPoint: .bottomTrailing)
}

extension View {
    func card(padding: CGFloat = 12) -> some View {
        self.padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

extension Double {
    /// 만·억 단위로 줄인 표기
    var short: String { KoreanNumber.format(self) }
}
