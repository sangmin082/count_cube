import XCTest

/// 시뮬레이터에서 실제로 앱을 눌러 보며 주요 흐름을 확인하고 스크린샷을 남긴다.
/// 스크린샷은 xcresult 첨부로 저장되어 ui-tests 워크플로가 아티팩트로 올린다.
final class PlaythroughTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        // -uiTest: 큐브 더미의 접근성 값으로 정답을 읽을 수 있게 한다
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

    /// 라벨에 글자가 든 버튼. 한글은 NSPredicate CONTAINS가 못 미더워 Swift 문자열로 거른다.
    private func tapButton(containing text: String, file: StaticString = #filePath, line: UInt = #line) {
        let deadline = Date().addingTimeInterval(8)
        while Date() < deadline {
            if let match = app.buttons.allElementsBoundByIndex.first(where: { $0.label.contains(text) }) {
                match.tap()
                return
            }
            usleep(200_000)
        }
        XCTFail("버튼 없음: \(text)", file: file, line: line)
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

    // MARK: - 시나리오

    func testHomeAndRules() {
        XCTAssertTrue(app.staticTexts["큐브 세기"].waitForExistence(timeout: 5))
        shot("01-home")
        tapButton(containing: "규칙 보기")
        XCTAssertTrue(app.staticTexts["요령"].waitForExistence(timeout: 5))
        shot("02-rules")
        tapButton(containing: "닫기")
    }

    /// 연습: 오답이면 잠기고, 20초 뒤 정답을 내면 끝난다
    func testPracticeWrongThenRight() {
        XCTAssertTrue(app.buttons["level-easy"].waitForExistence(timeout: 5))
        app.buttons["level-easy"].tap()
        app.buttons["practice"].tap()
        XCTAssertTrue(element("countdown").waitForExistence(timeout: 3))

        let answer = revealedAnswer()
        shot("03-practice-puzzle")

        enter(answer + 1)
        XCTAssertTrue(element("lock").waitForExistence(timeout: 3), "오답인데 잠기지 않음")
        shot("04-locked")
        // 잠긴 동안에는 숫자가 들어가지 않는다
        XCTAssertFalse(app.buttons["key-1"].isEnabled)

        // 20초가 지나면 다시 입력할 수 있다
        let entry = element("entry")
        XCTAssertTrue(entry.waitForExistence(timeout: 25), "잠금이 풀리지 않음")
        enter(answer)
        XCTAssertTrue(element("result").waitForExistence(timeout: 5))
        XCTAssertEqual(element("result").label, "정답!")
        XCTAssertTrue(element("detail").label.contains("오답 1번"))
        shot("05-practice-result")

        // 한 판 더: 다시 카운트다운부터
        app.buttons["again"].tap()
        XCTAssertTrue(element("countdown").waitForExistence(timeout: 3))
        _ = revealedAnswer()
    }

    /// 순위전: 공개되자마자 맞히면 순위 안에 든다
    func testRaceAnswerQuickly() {
        XCTAssertTrue(app.buttons["level-hard"].waitForExistence(timeout: 5))
        app.buttons["level-hard"].tap()
        app.buttons["race"].tap()

        let answer = revealedAnswer()
        shot("06-race-puzzle")
        enter(answer)

        let result = element("result")
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertTrue(result.label.hasSuffix("위"), "순위가 아님: \(result.label)")
        shot("07-race-result")

        // 홈으로 돌아가면 기록이 남아 있다
        tapButton(containing: "홈으로")
        let record = element("record")
        XCTAssertTrue(record.waitForExistence(timeout: 5))
        XCTAssertTrue(record.label.contains("판"), "기록: \(record.label)")
    }

    /// 순위전: 답을 내지 않으면 15명이 먼저 맞히고 끝난다
    func testRaceTimesOut() {
        XCTAssertTrue(app.buttons["level-easy"].waitForExistence(timeout: 5))
        app.buttons["level-easy"].tap()
        app.buttons["race"].tap()
        _ = revealedAnswer()

        let result = element("result")
        XCTAssertTrue(result.waitForExistence(timeout: 150), "게임이 끝나지 않음")
        XCTAssertEqual(result.label, "순위 밖")
        XCTAssertEqual(element("correctCount").label, "15/15")
        shot("08-race-out")
    }
}
