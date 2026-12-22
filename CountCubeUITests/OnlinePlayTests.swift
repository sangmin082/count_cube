import XCTest

/// 실제 릴레이 서버로 함께 하기를 확인한다.
/// 시뮬레이터의 앱이 방을 만들고, 테스트 코드가 별도 WebSocket으로 그 방에 들어가 상대 역할을 한다.
@MainActor
final class OnlinePlayTests: XCTestCase {

    /// 테스트 쪽 상대 플레이어 (서버 프로토콜을 직접 말한다)
    private final class Peer {
        let task: URLSessionWebSocketTask

        init(url: URL) {
            task = URLSession.shared.webSocketTask(with: url)
            task.resume()
        }

        func send(_ json: [String: Any]) async throws {
            let data = try JSONSerialization.data(withJSONObject: json)
            try await task.send(.string(String(decoding: data, as: UTF8.self)))
        }

        func receive() async throws -> [String: Any] {
            guard case .string(let text) = try await task.receive(),
                  let json = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any]
            else { return [:] }
            return json
        }

        /// 상대(앱)가 보낸 내용 가운데 key가 든 것이 올 때까지 읽는다
        func receiveMove(_ key: String) async throws -> [String: Any] {
            for _ in 0..<10 {
                let message = try await receive()
                if let move = message["move"] as? [String: Any], move[key] != nil { return move }
            }
            return [:]
        }
    }

    private var app: XCUIApplication!

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func enter(_ number: Int) {
        for digit in String(number) {
            app.buttons["key-\(digit)"].tap()
        }
        app.buttons["key-submit"].tap()
    }

    func testOnlineGameAgainstPeer() async throws {
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR", "-uiTest"]
        app.launch()

        // 함께 하기 탭의 난이도는 혼자 하기와 따로 고른다
        let versusTab = app.tabBars.buttons.element(boundBy: 2)
        XCTAssertTrue(versusTab.waitForExistence(timeout: 5))
        versusTab.tap()
        XCTAssertTrue(app.buttons["online-level-easy"].waitForExistence(timeout: 5))
        app.buttons["online-level-easy"].tap()
        app.buttons["online"].tap()
        XCTAssertTrue(app.buttons["createRoom"].waitForExistence(timeout: 5))
        shot("10-online-lobby")

        // 무료 서버가 잠들어 있으면 깨어나는 데 1분쯤 걸리고 그동안 연결이 실패할 수 있다. 몇 번 다시 만든다
        let codeLabel = app.staticTexts["createdRoomCode"]
        for _ in 0..<4 where !codeLabel.exists {
            if app.buttons["createRoom"].waitForExistence(timeout: 5) { app.buttons["createRoom"].tap() }
            _ = codeLabel.waitForExistence(timeout: 60)
        }
        XCTAssertTrue(codeLabel.exists, "방코드가 나타나지 않았습니다")
        let code = codeLabel.label
        XCTAssertEqual(code.count, 6)
        shot("11-online-room")

        // 테스트가 상대가 되어 입장
        let peer = Peer(url: URL(string: "wss://reverse-chess-server.onrender.com")!)
        try await peer.send(["type": "join", "code": code, "game": "countcube"])
        let joined = try await peer.receive()
        XCTAssertEqual(joined["type"] as? String, "joined")

        // 첫 판: 방장인 앱이 문제를 보내고, 앱이 먼저 맞힌다
        let first = try await peer.receiveMove("start")
        let start = try XCTUnwrap(first["start"] as? [String: Any], "문제가 전달되지 않았습니다")
        XCTAssertEqual(start["level"] as? String, "easy")
        XCTAssertEqual(start["size"] as? Int, 3)
        let heights = try XCTUnwrap(start["heights"] as? [Int])
        XCTAssertEqual(heights.count, 9)
        let answer = heights.reduce(0, +)

        let board = element("board")
        XCTAssertTrue(board.waitForExistence(timeout: 10), "문제가 공개되지 않음")
        XCTAssertEqual(board.value as? String, String(answer), "양쪽의 문제가 다릅니다")
        shot("12-online-puzzle")

        // 상대의 오답이 화면에 보인다
        try await peer.send(["type": "move", "move": ["wrong": 1]])
        let rival = element("rival")
        let sawWrong = expectation(for: NSPredicate(format: "label CONTAINS '1'"), evaluatedWith: rival)
        await fulfillment(of: [sawWrong], timeout: 20)

        enter(answer)
        let result = element("result")
        XCTAssertTrue(result.waitForExistence(timeout: 15))
        XCTAssertEqual(result.label, "승리!")
        let done = try await peer.receiveMove("done")
        XCTAssertNotNil(done["done"] as? Double, "앱이 맞힌 시간이 전달되지 않았습니다")
        shot("13-online-win")

        // 둘째 판: 둘 다 한 판 더를 누르면 새 문제가 오고, 이번에는 상대가 먼저 맞힌다
        try await peer.send(["type": "move", "move": ["rematch": true]])
        app.buttons["again"].tap()
        let second = try await peer.receiveMove("start")
        XCTAssertNotNil(second["start"], "둘째 판의 문제가 전달되지 않았습니다")
        // 새 문제가 와서 숫자판이 열릴 때까지 기다린다
        let open = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: app.buttons["key-1"])
        await fulfillment(of: [open], timeout: 15)
        try await peer.send(["type": "move", "move": ["done": 0.5]])
        XCTAssertTrue(result.waitForExistence(timeout: 15))
        XCTAssertEqual(result.label, "패배")
        XCTAssertEqual(element("score").label, "나 1 : 1 상대")
        shot("14-online-lose")

        // 상대가 나가면 알려 주고 한 판 더를 막는다
        peer.task.cancel(with: .goingAway, reason: nil)
        let left = expectation(for: NSPredicate(format: "isEnabled == false"), evaluatedWith: app.buttons["again"])
        await fulfillment(of: [left], timeout: 40)
        shot("15-online-left")
    }
}
