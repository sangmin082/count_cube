import XCTest

/// App Store에 올릴 스크린샷을 찍는다. release 워크플로가 `TEST_RUNNER_SHOT_LANG=ko|en`으로 실행한다.
/// 평소의 UI 테스트에서는 건너뛴다.
final class StoreShotTests: XCTestCase {

    private var app: XCUIApplication!

    private func launch(_ language: String) {
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))",
                               "-AppleLocale", language == "ko" ? "ko_KR" : "en_US", "-uiTest"]
        app.launch()
        XCTAssertTrue(app.buttons["tab-quest"].waitForExistence(timeout: 10))
    }

    /// 맨 아래 탭: 0 탐험, 1 혼자 하기, 2 함께 하기, 3 더보기
    private func openTab(_ index: Int) {
        let ids = ["tab-quest", "tab-solo", "tab-versus", "tab-more"]
        let tab = app.buttons[ids[index]]
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        tab.tap()
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func board() -> XCUIElement {
        let board = app.descendants(matching: .any).matching(identifier: "board").firstMatch
        XCTAssertTrue(board.waitForExistence(timeout: 10))
        return board
    }

    func testStoreShots() throws {
        guard let language = ProcessInfo.processInfo.environment["SHOT_LANG"], !language.isEmpty else {
            throw XCTSkip("스토어 스크린샷은 release 워크플로에서만 찍는다")
        }
        continueAfterFailure = false

        // 첫 실행에서는 상태 막대가 덜 그려진 채 찍히는 일이 있어 한 번 띄웠다가 다시 시작한다
        launch(language)
        Thread.sleep(forTimeInterval: 3)

        // 0. 탐험 지도 (세 번째 지역까지 온 모습)
        app.terminate()
        app.launchArguments += ["-stagesCleared", "47"]
        app.launch()
        XCTAssertTrue(app.buttons["stage-48"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 2)
        shot("store-0-map")

        // 1. 어려움 문제와 결과
        launch(language)
        openTab(1)
        app.buttons["level-hard"].tap()
        app.buttons["solo"].tap()
        let answer = Int(board().value as? String ?? "") ?? 0
        Thread.sleep(forTimeInterval: 2)
        shot("store-1-puzzle")
        for digit in String(answer) { app.buttons["key-\(digit)"].tap() }
        app.buttons["key-submit"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "result").firstMatch.waitForExistence(timeout: 5))
        shot("store-3-result")

        // 2. 힌트
        launch(language)
        openTab(1)
        app.buttons["level-normal"].tap()
        app.buttons["solo"].tap()
        _ = board()
        XCTAssertTrue(app.buttons["hint"].waitForExistence(timeout: 3))
        app.buttons["hint"].tap()
        Thread.sleep(forTimeInterval: 1)
        shot("store-2-hint")

        // 3. 튜토리얼
        launch(language)
        openTab(3)
        app.buttons["tutorial"].tap()
        XCTAssertTrue(app.buttons["tutorial-next"].waitForExistence(timeout: 5))
        app.buttons["tutorial-next"].tap()
        Thread.sleep(forTimeInterval: 1)
        shot("store-4-tutorial")

        // 4. 함께 하기
        launch(language)
        openTab(2)
        app.buttons["online"].tap()
        XCTAssertTrue(app.buttons["createRoom"].waitForExistence(timeout: 5))
        shot("store-5-online")

        // 5. 더보기의 광고 제거 (인앱결제 심사용 스크린샷으로도 쓴다)
        launch(language)
        openTab(3)
        XCTAssertTrue(app.buttons["removeAds"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        shot("store-6-home")
    }
}
