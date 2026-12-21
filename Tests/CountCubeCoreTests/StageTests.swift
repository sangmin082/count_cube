import XCTest
@testable import CountCubeCore

final class StageTests: XCTestCase {
    func testEveryStageHasAReadablePuzzleInRange() {
        for number in 1...Stage.count {
            let stage = Stage(number)!
            let puzzle = stage.puzzle
            XCTAssertEqual(puzzle.size, stage.gridSize, "스테이지 \(number)")
            XCTAssertTrue(stage.cubeRange.contains(puzzle.count), "스테이지 \(number): \(puzzle.count)개, 범위 \(stage.cubeRange)")
            XCTAssertTrue(puzzle.isReadable, "스테이지 \(number)")
        }
    }

    func testPuzzlesAreTheSameEveryTime() {
        XCTAssertEqual(Stage(17)!.puzzle, Stage(17)!.puzzle)
        XCTAssertNotEqual(Stage(17)!.puzzle, Stage(18)!.puzzle)
    }

    func testStartsTinyAndGrowsSlowly() {
        XCTAssertLessThanOrEqual(Stage(1)!.puzzle.count, 4)
        XCTAssertEqual(Stage(1)!.gridSize, 2)
        // 처음 스무 판은 3×3을 넘지 않는다
        XCTAssertTrue((1...20).allSatisfy { Stage($0)!.gridSize <= 3 })
        // 목표 큐브 수는 줄지 않고, 한 판에 두 개 넘게 늘지 않는다
        for n in 2...Stage.count {
            let before = Stage(n - 1)!.targetCubes, now = Stage(n)!.targetCubes
            XCTAssertGreaterThanOrEqual(now, before)
            XCTAssertLessThanOrEqual(now - before, 2, "스테이지 \(n)")
        }
        XCTAssertGreaterThanOrEqual(Stage(Stage.count)!.targetCubes, 70)
    }

    func testRegions() {
        XCTAssertEqual(Stage.count, 200)
        XCTAssertEqual(Stage(1)!.region, .meadow)
        XCTAssertEqual(Stage(20)!.region, .meadow)
        XCTAssertTrue(Stage(20)!.isLastInRegion)
        XCTAssertEqual(Stage(21)!.region, .desert)
        XCTAssertEqual(Stage(200)!.region, .castle)
        XCTAssertNil(Stage(0))
        XCTAssertNil(Stage(201))
        XCTAssertNil(Stage(200)!.next)
    }

    func testStars() {
        let par = Stage.parTime(cubes: 10)
        XCTAssertEqual(Stage.stars(cubes: 10, time: par, wrong: 0, hintUsed: false), 3)
        XCTAssertEqual(Stage.stars(cubes: 10, time: par + 0.1, wrong: 0, hintUsed: false), 2)
        XCTAssertEqual(Stage.stars(cubes: 10, time: 1, wrong: 0, hintUsed: true), 2)
        XCTAssertEqual(Stage.stars(cubes: 10, time: 1, wrong: 1, hintUsed: false), 2)
        XCTAssertEqual(Stage.stars(cubes: 10, time: 1, wrong: 2, hintUsed: false), 1)
        XCTAssertEqual(Stage.stars(cubes: 10, time: par * 3, wrong: 0, hintUsed: false), 1)
    }

    func testProgress() {
        var progress = StageProgress()
        XCTAssertEqual(progress.current, 1)
        XCTAssertTrue(progress.isUnlocked(1))
        XCTAssertFalse(progress.isUnlocked(2))
        XCTAssertTrue(progress.record(1, stars: 2))
        XCTAssertFalse(progress.record(1, stars: 1), "낮은 기록으로 덮지 않는다")
        XCTAssertTrue(progress.record(1, stars: 3))
        XCTAssertTrue(progress.isUnlocked(2))
        XCTAssertEqual(progress.current, 2)
        XCTAssertTrue(progress.record(2, stars: 1))
        XCTAssertEqual(progress.totalStars, 4)
        XCTAssertEqual(progress.stars(in: .meadow), 4)
        XCTAssertEqual(StageProgress(stars: [9, -1]).stars, [3, 0])
    }
}
