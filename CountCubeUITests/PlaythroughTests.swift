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

    /// 맨 아래 탭: 0 탐험, 1 혼자 하기, 2 함께 하기, 3 더보기
    private func openTab(_ index: Int) {
        let ids = ["tab-quest", "tab-solo", "tab-versus", "tab-more"]
        let tab = app.buttons[ids[index]]
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        tab.tap()
    }

    /// 쉬움 난이도로 혼자 하기를 시작한다
    private func startSolo() {
        openTab(1)
        XCTAssertTrue(app.buttons["level-easy"].waitForExistence(timeout: 5))
        app.buttons["level-easy"].tap()
        XCTAssertTrue(app.buttons["level-easy"].isSelected)
        app.buttons["solo"].tap()
    }

    // MARK: - 시나리오

    func testHomeAndTutorial() {
        openTab(1)
        XCTAssertTrue(app.staticTexts["큐브 세기"].waitForExistence(timeout: 5))
        shot("01-home")
        openTab(2)
        XCTAssertTrue(app.buttons["online"].waitForExistence(timeout: 5))
        shot("01b-versus")
        openTab(3)
        XCTAssertTrue(app.buttons["removeAds"].waitForExistence(timeout: 5), "광고 제거 버튼이 없음")
        shot("01c-more")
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
        XCTAssertTrue(app.buttons["tutorial"].waitForExistence(timeout: 5))
    }

    /// 혼자 하기: 힌트를 쓰고, 틀려도 바로 다시 낼 수 있다
    func testSolo() {
        startSolo()
        let answer = revealedAnswer()
        shot("07-solo-puzzle")

        // 힌트: 한 판에 한 번 (UI 테스트에서는 광고 없이 바로 준다)
        XCTAssertTrue(app.buttons["hint"].waitForExistence(timeout: 3))
        app.buttons["hint"].tap()
        XCTAssertFalse(app.buttons["hint"].waitForExistence(timeout: 1), "힌트를 두 번 쓸 수 있음")
        shot("07b-solo-hint")

        enter(answer + 1)
        XCTAssertTrue(element("wrongCount").waitForExistence(timeout: 3), "오답 수가 보이지 않음")
        XCTAssertTrue(app.buttons["key-1"].isEnabled)

        enter(answer)
        XCTAssertTrue(element("result").waitForExistence(timeout: 5))
        XCTAssertEqual(element("result").label, "정답!")
        XCTAssertTrue(element("detail").label.contains("오답 1번"))
        XCTAssertTrue(element("detail").label.contains("힌트 사용"))
        shot("08-solo-result")

        // 한 판 더: 새 문제가 바로 나오고 숫자판이 열린다
        app.buttons["again"].tap()
        XCTAssertTrue(element("entry").waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["hint"].waitForExistence(timeout: 3), "새 판에서 힌트가 돌아오지 않음")
        _ = revealedAnswer()
    }

    /// 큐브 나라 탐험: 첫 스테이지를 깨면 별을 받고 다음 스테이지가 열린다
    func testAdventure() {
        // 앱을 켜면 탐험 지도 탭부터 보인다
        let first = app.buttons["stage-1"]
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        shot("09-map-start")
        XCTAssertTrue(first.isHittable, "지도가 첫 스테이지로 스크롤되지 않음")
        XCTAssertFalse(app.buttons["stage-2"].isEnabled, "깨기 전에 다음 스테이지가 열려 있음")

        // 지도를 끌어 올라가도 스테이지가 그려져 있어야 한다 (바탕만 보이면 안 된다)
        for _ in 0..<4 { app.swipeDown(velocity: .slow) }
        let visible = (2...40).filter { app.buttons["stage-\($0)"].exists && app.buttons["stage-\($0)"].isHittable }
        shot("09b-map-scrolled")
        XCTAssertFalse(visible.isEmpty, "지도를 끌었더니 스테이지가 보이지 않음")
        XCTAssertGreaterThan(visible.max() ?? 0, 8, "지도가 위로 올라가지 않음")
        for _ in 0..<4 { app.swipeUp(velocity: .fast) }
        XCTAssertTrue(first.waitForExistence(timeout: 3))

        first.tap()
        XCTAssertEqual(element("gameTitle").label, "스테이지 1")
        let answer = revealedAnswer()
        XCTAssertLessThanOrEqual(answer, 4, "첫 스테이지는 아주 쉬워야 한다")
        enter(answer)
        XCTAssertTrue(element("result").waitForExistence(timeout: 5))
        XCTAssertTrue(element("stars").label.contains("별"))
        shot("10-stage-clear")

        // 다음 스테이지로 바로 넘어간다
        app.buttons["next"].tap()
        XCTAssertTrue(element("entry").waitForExistence(timeout: 3))
        XCTAssertEqual(element("gameTitle").label, "스테이지 2")
        enter(revealedAnswer())
        XCTAssertTrue(element("result").waitForExistence(timeout: 5))

        // 지도로 돌아오면 3번이 열려 있다
        app.buttons["map"].tap()
        XCTAssertTrue(app.buttons["stage-3"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        shot("11-map-progress")
        XCTAssertTrue(app.buttons["stage-3"].isEnabled)
        XCTAssertTrue(app.buttons["stage-3"].isHittable, "지도가 지금 스테이지로 스크롤되지 않음")
        XCTAssertFalse(app.buttons["stage-4"].isEnabled)
    }
}
