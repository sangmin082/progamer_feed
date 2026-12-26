import SwiftUI

@main
struct ProGamerApp: App {
    @State private var model = GameModel()
    @State private var ads = AdsManager()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(ads)
                .preferredColorScheme(.dark)
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        model.resume()
                        ads.startAfterTrackingPrompt()
                    case .background, .inactive: model.pause()
                    @unknown default: break
                    }
                }
        }
    }
}

struct RootView: View {
    @Environment(GameModel.self) private var model
    @Environment(AdsManager.self) private var ads

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if model.state.started {
                MainView()
            } else {
                StartView(title: "프로게이머 키우기", subtitle: "동네 PC방에서 월드 챔피언까지!", buttonTitle: "선수 생활 시작") { name, discipline in
                    model.start(nickname: name, discipline: discipline)
                }
            }
        }
        // 첫 실행 때는 scenePhase 변화가 오지 않을 수 있어 여기서도 시계를 돌린다
        .task {
            model.resume()
            // 추적 허용 창은 앱이 완전히 올라온 뒤에만 뜬다
            try? await Task.sleep(for: .seconds(1))
            ads.startAfterTrackingPrompt()
        }
    }
}
