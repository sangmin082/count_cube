import XCTest
@testable import CountCubeCore

final class MatchTests: XCTestCase {
    func testOutcome() {
        XCTAssertNil(Duel.outcome(mine: nil, theirs: nil, iAmHost: true))
        XCTAssertEqual(Duel.outcome(mine: 12, theirs: nil, iAmHost: false), .win)
        XCTAssertEqual(Duel.outcome(mine: nil, theirs: 12, iAmHost: true), .lose)
        XCTAssertEqual(Duel.outcome(mine: 9.9, theirs: 10, iAmHost: false), .win)
        XCTAssertEqual(Duel.outcome(mine: 10.1, theirs: 10, iAmHost: true), .lose)
    }

    /// 거의 동시에 맞혀도 양쪽이 서로 반대의 결론을 낸다
    func testBothSidesAgree() {
        for (host, guest) in [(10.0, 10.0), (10.0, 10.5), (7.5, 3.0)] {
            let hostView = Duel.outcome(mine: host, theirs: guest, iAmHost: true)
            let guestView = Duel.outcome(mine: guest, theirs: host, iAmHost: false)
            XCTAssertNotEqual(hostView, guestView)
        }
        XCTAssertEqual(Duel.outcome(mine: 10, theirs: 10, iAmHost: true), .win)
    }

    func testReceivedPuzzle() {
        var rng = SeededGenerator(seed: 4)
        for level in Level.allCases {
            let puzzle = Puzzle.generate(level: level, using: &rng)
            XCTAssertEqual(Puzzle(receivedSize: puzzle.size, heights: puzzle.heights), puzzle)
        }
        XCTAssertNil(Puzzle(receivedSize: 2, heights: [1, 2, 3]))           // 칸 수가 안 맞음
        XCTAssertNil(Puzzle(receivedSize: 2, heights: [0, 0, 0, 0]))        // 큐브가 없음
        XCTAssertNil(Puzzle(receivedSize: 2, heights: [1, 0, 0, 2]))        // 가려져서 답이 정해지지 않음
        XCTAssertNil(Puzzle(receivedSize: 2, heights: [9, 1, 1, 1]))        // 너무 높음
        XCTAssertNil(Puzzle(receivedSize: 40, heights: [Int](repeating: 1, count: 1600)))
    }
}
