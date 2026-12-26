import SwiftUI

/// 화면 전체의 색·글꼴·부품. 굵은 잉크 외곽선과 번지지 않는 단단한 그림자가 기본이다.
enum Theme {
    static let ink = Color(hex: 0x1B1235)
    static let cream = Color(hex: 0xFFF6E0)
    static let pink = Color(hex: 0xFF4D8D)
    static let yellow = Color(hex: 0xFFD23F)
    static let cyan = Color(hex: 0x3DDCFF)
    static let mint = Color(hex: 0x5BE49B)
    static let violet = Color(hex: 0x7B5CFF)
    static let deep = Color(hex: 0x2A1E5C)
    static let red = Color(hex: 0xFF5A5F)
    static let orange = Color(hex: 0xFF8A3D)
    /// 크림색 판 위의 보조 글자
    static let muted = Color(hex: 0x6B5FA8)
    /// 어두운 바탕 위의 보조 글자
    static let faint = Color(hex: 0xD9D2FF)
    static let tabOff = Color(hex: 0x4A3A9A)
    static let disabledFill = Color(hex: 0xD8D2EC)
    static let disabledInk = Color(hex: 0x8A82B0)
    static let good = Color(hex: 0x1FA35C)
    static let bad = Color(hex: 0xE23B4E)

    static let background = LinearGradient(colors: [deep, ink], startPoint: .top, endPoint: .bottom)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension Font {
    /// 제목과 숫자 (Black Han Sans)
    static func display(_ size: CGFloat) -> Font { .custom("BlackHanSans-Regular", fixedSize: size) }
    /// 설명 글 (Do Hyeon)
    static func label(_ size: CGFloat) -> Font { .custom("DoHyeon-Regular", fixedSize: size) }
}

extension Double {
    /// 만·억 단위로 줄인 표기
    var short: String { KoreanNumber.format(self) }
}

// MARK: 판

private struct PanelModifier: ViewModifier {
    var fill: Color
    var radius: CGFloat
    var line: CGFloat
    var depth: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background {
                ZStack {
                    shape.fill(Theme.ink).offset(y: depth)
                    shape.fill(fill)
                    shape.strokeBorder(Theme.ink, lineWidth: line)
                }
            }
            .padding(.bottom, depth)
    }
}

extension View {
    /// 잉크 외곽선과 단단한 그림자가 있는 판
    func panel(fill: Color = Theme.cream, radius: CGFloat = 18, line: CGFloat = 3, depth: CGFloat = 4) -> some View {
        modifier(PanelModifier(fill: fill, radius: radius, line: line, depth: depth))
    }
}

// MARK: 버튼

/// 누르면 실제로 눌려 들어가는 두툼한 버튼
struct ChunkyButtonStyle: ButtonStyle {
    var fill: Color = Theme.yellow
    var text: Color = Theme.ink
    var radius: CGFloat = 14
    var line: CGFloat = 3
    var depth: CGFloat = 4
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let edge = enabled ? Theme.ink : Theme.disabledInk
        let down = configuration.isPressed && enabled
        return configuration.label
            .foregroundStyle(enabled ? text : Theme.disabledInk)
            .background {
                ZStack {
                    shape.fill(enabled ? fill : Theme.disabledFill)
                    shape.strokeBorder(edge, lineWidth: line)
                }
            }
            .offset(y: down ? depth : 0)
            .background { shape.fill(edge).offset(y: depth) }
            .padding(.bottom, depth)
            .animation(.snappy(duration: 0.1), value: down)
    }
}

// MARK: 그림과 글자

/// 직접 그린 아이콘 (Assets.xcassets/Art)
struct ArtIcon: View {
    let name: String
    var size: CGFloat = 28

    init(_ name: String, size: CGFloat = 28) {
        self.name = name
        self.size = size
    }

    var body: some View {
        Image(name)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// 잉크 외곽선을 두른 글자
struct InkText: View {
    let text: String
    var font: Font
    var color: Color = .white
    var width: CGFloat = 2

    init(_ text: String, font: Font, color: Color = .white, width: CGFloat = 2) {
        self.text = text
        self.font = font
        self.color = color
        self.width = width
    }

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { index in
                Text(text)
                    .font(font)
                    .foregroundStyle(Theme.ink)
                    .offset(x: CGFloat(cos(Double(index) * .pi / 4)) * width,
                            y: CGFloat(sin(Double(index) * .pi / 4)) * width + width * 0.6)
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(font)
                .foregroundStyle(color)
        }
    }
}

/// 잉크 바탕의 작은 딱지
extension Double {
    /// 남은 시간 "9:41"
    var clock: String {
        let total = Int(self.rounded(.up))
        return "\(total / 60):" + String(format: "%02d", total % 60)
    }
}

struct Chip: View {
    let text: String
    var color: Color = Theme.yellow
    var size: CGFloat = 12

    var body: some View {
        Text(text)
            .font(.label(size))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Theme.ink, in: Capsule())
    }
}
