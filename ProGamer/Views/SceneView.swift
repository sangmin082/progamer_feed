import SwiftUI

/// 선수의 방. 배경·캐릭터·책상·손을 겹쳐 그리고, 탭할 때마다 손이 키보드와 마우스를 두드린다.
/// 모든 좌표는 390×270 기준이고 실제 너비에 맞춰 늘린다.
struct SceneView: View {
    let background: String
    let mood: Mood
    var look = CharacterLook()
    /// 값이 바뀔 때마다 손이 한 번 움직인다
    let beat: Int

    @State private var breathing = false
    @State private var leftDown = false
    @State private var rightDown = false

    static let ratio: CGFloat = 390.0 / 270.0

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / 390
            ZStack(alignment: .topLeading) {
                layer(background, x: 0, y: 0, w: 390, h: 270, k: k)
                ZStack(alignment: .topLeading) {
                    ForEach(characterLayers, id: \.self) { name in
                        layer(name, x: 75, y: 14, w: 240, h: 240, k: k)
                    }
                }
                .scaleEffect(x: 1, y: breathing ? 1.014 : 1, anchor: .bottom)
                layer("desk", x: 0, y: 120, w: 390, h: 150, k: k)
                layer("mouse", x: 254, y: 200, w: 30, h: 24, k: k)
                layer(look.hand, x: 128, y: leftDown ? 184 : 178, w: 56, h: 44, k: k)
                layer(look.hand, x: rightDown ? 246 : 240, y: 182, w: 56, h: 44, k: k)
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
        .aspectRatio(Self.ratio, contentMode: .fit)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                breathing = true
            }
        }
        .onChange(of: beat) { _, value in
            press(left: value % 2 == 0)
        }
        .accessibilityHidden(true)
    }

    /// 뒤에서 앞으로: 의자, 옷, 얼굴, 표정, 머리, 헤드셋, 액세서리
    private var characterLayers: [String] {
        [look.chair, look.outfit, "chHead", mood.art, look.hair, look.headset] + (look.accessory.map { [$0] } ?? [])
    }

    private func layer(_ name: String, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, k: CGFloat) -> some View {
        Image(name)
            .resizable()
            .interpolation(.high)
            .frame(width: w * k, height: h * k)
            .offset(x: x * k, y: y * k)
    }

    private func press(left: Bool) {
        withAnimation(.snappy(duration: 0.07)) {
            if left { leftDown = true } else { rightDown = true }
        }
        Task {
            try? await Task.sleep(for: .milliseconds(90))
            withAnimation(.snappy(duration: 0.1)) {
                if left { leftDown = false } else { rightDown = false }
            }
        }
    }
}
