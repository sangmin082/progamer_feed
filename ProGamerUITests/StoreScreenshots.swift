import XCTest

/// App Store 제출용 스크린샷. store-screenshots 워크플로가 6.9" 시뮬레이터에서 이 클래스만 실행한다.
/// 앱이 한국어만 지원하므로 한국어로만 찍는다.
final class StoreScreenshots: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ arguments: [String]) {
        app.launchArguments = ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"] + arguments
        app.launch()
    }

    private func shot(_ name: String, wait: UInt32 = 600_000) {
        usleep(wait)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func button(_ identifier: String) -> XCUIElement {
        let element = app.buttons[identifier]
        XCTAssertTrue(element.waitForExistence(timeout: 8), "버튼 없음: \(identifier)")
        return element
    }

    /// 한참 키운 선수의 방과 훈련 목록
    func test1_Training() {
        launch(["-uiTestStage", "20"])
        let practice = button("practiceButton")
        for _ in 0..<4 { practice.tap() }
        shot("1 훈련")
    }

    /// 팀 전략 경기 중계
    func test2_MatchTeam() {
        launch(["-uiTestStage", "20", "-uiTestDiscipline", "moba"])
        button("matchButton").tap()
        shot("2 팀 전략 경기", wait: 1_500_000)
    }

    /// FPS 경기 중계
    func test3_MatchFPS() {
        launch(["-uiTestStage", "26", "-uiTestDiscipline", "fps"])
        button("matchButton").tap()
        shot("3 FPS 경기", wait: 700_000)
    }

    /// 꾸미기
    func test4_Wardrobe() {
        launch(["-uiTestStage", "20"])
        button("tab-꾸미기").tap()
        button("cosmetic-outfit-Pink").tap()
        button("cosmetic-headset-Pink").tap()
        shot("4 꾸미기")
    }

    /// 월드 챔피언십 무대
    func test5_Worlds() {
        launch(["-uiTestStage", "44", "-uiTestDiscipline", "fighting"])
        let practice = button("practiceButton")
        for _ in 0..<4 { practice.tap() }
        shot("5 월드 챔피언십")
    }

    /// 종목 고르기
    func test6_Start() {
        launch(["-uiTestFresh", "YES"])
        _ = button("startButton")
        shot("6 종목 선택")
    }
}
