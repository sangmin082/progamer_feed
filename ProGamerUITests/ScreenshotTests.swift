import XCTest

/// 주요 화면을 실제로 눌러 보며 스크린샷을 남긴다. ui-tests 워크플로가 시뮬레이터에서 실행한다.
/// `-uiTestFresh YES`는 저장 데이터 없이 새로 시작하고, `-uiTestStage N`은 N 스테이지까지 키운 상태로 연다.
final class ScreenshotTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ arguments: [String]) {
        app.launchArguments = ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"] + arguments
        app.launch()
    }

    private func shot(_ name: String) {
        usleep(600_000) // 움직임이 가라앉은 뒤 찍는다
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

    /// 처음 시작해서 첫 경기를 이길 때까지
    func test1_FirstMinutes() {
        launch(["-uiTestFresh", "YES"])
        _ = button("startButton")
        shot("01-start")

        button("discipline-fps").tap()
        button("startButton").tap()
        let practice = button("practiceButton")
        shot("02-main-new")

        // 골드를 모아 훈련한다
        for _ in 0..<60 { practice.tap() }
        shot("03-after-practice")
        for stat in 0..<5 {
            let buy = button("buy-stat-\(stat)")
            for _ in 0..<3 where buy.isEnabled { buy.tap() }
        }
        shot("04-after-training")

        button("matchButton").tap()
        usleep(1_700_000)
        shot("05-match-playing")
        // 빨리 감기
        button("matchButton").tap()
        XCTAssertTrue(app.descendants(matching: .any)["matchResult"].waitForExistence(timeout: 14), "경기 결과가 나오지 않음")
        shot("06-match-result")
    }

    /// 한참 키운 상태의 탭들
    func test2_Tabs() {
        launch(["-uiTestStage", "20"])
        _ = button("practiceButton")
        shot("10-training")
        button("tab-장비").tap()
        shot("11-gear")
        button("tab-수입").tap()
        shot("12-income")
        // UI 테스트에서는 광고 없이 보상이 바로 들어온다
        button("boostButton").tap()
        shot("15-boost")
        button("tab-꾸미기").tap()
        shot("16-wardrobe")
        button("gender-female").tap()
        button("cosmetic-outfit-Pink").tap()
        button("cosmetic-headset-Pink").tap()
        shot("17-wardrobe-female")
        button("gender-male").tap()
        button("tab-커리어").tap()
        shot("13-career")
        button("retireButton").tap()
        _ = button("cancelButton")
        shot("14-retire")
        button("cancelButton").tap()
        XCTAssertTrue(button("retireButton").isHittable)
    }

    /// 리그 결승을 이겨 승급 팝업을 본다
    func test3_Promotion() {
        launch(["-uiTestStage", "17"])
        let match = button("matchButton")
        for _ in 0..<6 {
            match.tap()
            usleep(400_000)
            match.tap() // 빨리 감기
            if app.buttons["popupButton"].waitForExistence(timeout: 9) { break }
        }
        XCTAssertTrue(app.buttons["popupButton"].exists, "승급 팝업이 뜨지 않음")
        shot("20-promotion")
        app.buttons["popupButton"].tap()
        let trait = button("trait-1")
        shot("22-traits")
        trait.tap()
        XCTAssertTrue(button("matchButton").isHittable)
        shot("21-team-room")
    }

    /// 종목별 경기 중계 화면
    func test5_MatchScenes() {
        for discipline in ["moba", "rts", "fps", "fighting"] {
            launch(["-uiTestStage", "20", "-uiTestDiscipline", discipline])
            button("matchButton").tap()
            usleep(700_000)
            shot("40-match-\(discipline)-a")
            usleep(600_000)
            shot("40-match-\(discipline)-b")
            app.terminate()
        }
    }

    /// 월드 챔피언십 무대
    func test4_Worlds() {
        launch(["-uiTestStage", "44"])
        let practice = button("practiceButton")
        for _ in 0..<5 { practice.tap() }
        shot("30-worlds")
    }
}
