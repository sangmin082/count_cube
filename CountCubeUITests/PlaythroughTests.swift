import XCTest

/// 시뮬레이터에서 실제로 앱을 눌러 보며 주요 흐름을 확인하고 스크린샷을 남긴다.
/// 스크린샷은 xcresult 첨부로 저장되어 ui-tests 워크플로가 아티팩트로 올린다.
final class PlaythroughTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        // -uiTest: 큐브 더미의 접근성 값으로 정답을 읽을 수 있게 하고, 첫 실행 튜토리얼을 띄우지 않는다
        app.launchArguments = ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR", "-uiTest"]
        app.launch()
    }

    // MARK: - 도우미

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// 문제가 공개되기를 기다렸다가 정답을 읽는다
    private func revealedAnswer(file: StaticString = #filePath, line: UInt = #line) -> Int {
        let board = element("board")
        XCTAssertTrue(board.waitForExistence(timeout: 10), "문제가 공개되지 않음", file: file, line: line)
        guard let answer = Int(board.value as? String ?? "") else {
            XCTFail("정답을 읽지 못함", file: file, line: line)
            return 0
        }
        return answer
    }

    private func enter(_ number: Int) {
        for digit in String(number) {
            app.buttons["key-\(digit)"].tap()
        }
        app.buttons["key-submit"].tap()
    }

    /// 쉬움 난이도와 오답 잠금 여부를 고르고 혼자 하기를 시작한다 (설정은 실행 사이에 남는다)
    private func startSolo(lock: Bool) {
        XCTAssertTrue(app.buttons["level-easy"].waitForExistence(timeout: 5))
        app.buttons["level-easy"].tap()
        let toggle = app.buttons["lockToggle"]
        if toggle.isSelected != lock { toggle.tap() }
        XCTAssertEqual(toggle.isSelected, lock)
        app.buttons["solo"].tap()
        XCTAssertTrue(element("countdown").waitForExistence(timeout: 3))
    }

    // MARK: - 시나리오

    func testHomeAndTutorial() {
        XCTAssertTrue(app.staticTexts["큐브 세기"].waitForExistence(timeout: 5))
        shot("01-home")
        XCTAssertTrue(app.buttons["removeAds"].exists, "광고 제거 버튼이 없음")
        XCTAssertTrue(app.buttons["restore"].exists)
        app.buttons["tutorial"].tap()
        let title = element("tutorial-title")
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "가려진 큐브도 셉니다")
        shot("02-tutorial-hidden")
        app.buttons["tutorial-next"].tap()
        shot("03-tutorial-heights")
        app.buttons["tutorial-next"].tap()
        XCTAssertEqual(title.label, "직접 세어 보세요")

        // 틀리면 높이를 적어 주고, 맞히면 다음으로 넘어갈 수 있다
        enter(9)
        XCTAssertTrue(element("tutorial-message").label.contains("다시 세어"))
        shot("04-tutorial-missed")
        enter(13)
        XCTAssertTrue(element("tutorial-message").label.contains("정답"))
        shot("05-tutorial-solved")

        app.buttons["tutorial-next"].tap()
        shot("06-tutorial-modes")
        app.buttons["tutorial-done"].tap()
        XCTAssertTrue(app.buttons["solo"].waitForExistence(timeout: 5))
    }

    /// 혼자 하기(잠금 없음): 틀려도 바로 다시 낼 수 있다
    func testSoloWithoutLock() {
        startSolo(lock: false)
        let answer = revealedAnswer()
        shot("07-solo-puzzle")

        // 힌트: 한 판에 한 번 (UI 테스트에서는 광고 없이 바로 준다)
        XCTAssertTrue(app.buttons["hint"].waitForExistence(timeout: 3))
        app.buttons["hint"].tap()
        XCTAssertFalse(app.buttons["hint"].waitForExistence(timeout: 1), "힌트를 두 번 쓸 수 있음")
        shot("07b-solo-hint")

        enter(answer + 1)
        XCTAssertTrue(element("wrongCount").waitForExistence(timeout: 3), "오답 수가 보이지 않음")
        XCTAssertFalse(element("lock").exists, "잠금을 껐는데 잠김")
        XCTAssertTrue(app.buttons["key-1"].isEnabled)

        enter(answer)
        XCTAssertTrue(element("result").waitForExistence(timeout: 5))
        XCTAssertEqual(element("result").label, "정답!")
        XCTAssertTrue(element("detail").label.contains("오답 1번"))
        XCTAssertTrue(element("detail").label.contains("힌트 사용"))
        shot("08-solo-result")

        // 한 판 더: 다시 카운트다운부터
        app.buttons["again"].tap()
        XCTAssertTrue(element("countdown").waitForExistence(timeout: 3))
        _ = revealedAnswer()
    }

    /// 혼자 하기(오답 잠금): 틀리면 20초 동안 잠긴다
    func testSoloWithLock() {
        startSolo(lock: true)
        let answer = revealedAnswer()

        enter(answer + 1)
        XCTAssertTrue(element("lock").waitForExistence(timeout: 3), "오답인데 잠기지 않음")
        shot("09-solo-locked")
        XCTAssertFalse(app.buttons["key-1"].isEnabled)

        // 20초가 지나면 다시 입력할 수 있다
        XCTAssertTrue(element("entry").waitForExistence(timeout: 25), "잠금이 풀리지 않음")
        enter(answer)
        XCTAssertTrue(element("result").waitForExistence(timeout: 5))
        XCTAssertEqual(element("result").label, "정답!")
    }
}
