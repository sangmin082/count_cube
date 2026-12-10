import XCTest
@testable import CountCubeCore

final class PuzzleTests: XCTestCase {
    func testCountIsSumOfHeights() {
        let puzzle = Puzzle(rows: [[3, 2, 1], [2, 1, 0], [1, 0, 0]])
        XCTAssertEqual(puzzle.count, 10)
        XCTAssertEqual(puzzle.height(1, 0), 2)
        XCTAssertEqual(puzzle.height(0, 2), 1)
        XCTAssertEqual(puzzle.height(3, 0), 0)      // 판 밖
        XCTAssertEqual(puzzle.tallest, 3)
    }

    func testInvalidPuzzles() {
        XCTAssertNil(Puzzle(size: 2, heights: [1, 2, 3]))
        XCTAssertNil(Puzzle(size: 2, heights: [1, 2, 3, -1]))
        XCTAssertNotNil(Puzzle(size: 2, heights: [1, 2, 3, 0]))
    }

    func testStaircaseIsFullyVisible() {
        let puzzle = Puzzle(rows: [[3, 2, 1], [2, 1, 0], [1, 0, 0]])
        for y in 0..<3 {
            for x in 0..<3 {
                XCTAssertEqual(puzzle.topVisibility(x: x, y: y), 1, "(\(x), \(y))")
            }
        }
        XCTAssertTrue(puzzle.isReadable)
    }

    func testWallInFrontHidesTheCellBehind() {
        // 앞 대각선 칸이 한 층 높으면 뒤 칸의 윗면이 정확히 가려진다
        let diagonal = Puzzle(rows: [[1, 0], [0, 2]])
        XCTAssertEqual(diagonal.topVisibility(x: 0, y: 0), 0)
        XCTAssertFalse(diagonal.isReadable)

        // 구덩이: 앞의 두 칸이 모두 높으면 안 보인다
        let pit = Puzzle(rows: [[0, 2], [2, 2]])
        XCTAssertEqual(pit.topVisibility(x: 0, y: 0), 0)

        // 한쪽만 높으면 절반쯤 보인다
        let half = Puzzle(rows: [[1, 3], [0, 0]])
        let v = half.topVisibility(x: 0, y: 0)
        XCTAssertGreaterThan(v, 0.3)
        XCTAssertLessThan(v, 0.7)
        XCTAssertTrue(half.isReadable)

        // 같은 높이의 이웃은 가리지 않는다
        XCTAssertEqual(Puzzle(rows: [[2, 2], [2, 2]]).topVisibility(x: 0, y: 0), 1)
    }

    func testGeneratedPuzzlesFitTheLevelAndAreReadable() {
        var rng = SeededGenerator(seed: 2026)
        for level in Level.allCases {
            var counts = Set<Int>()
            for _ in 0..<200 {
                let puzzle = Puzzle.generate(level: level, using: &rng)
                XCTAssertEqual(puzzle.size, level.gridSize)
                XCTAssertTrue(level.cubeRange.contains(puzzle.count), "\(level) \(puzzle.count)")
                XCTAssertLessThanOrEqual(puzzle.tallest, level.maxHeight)
                XCTAssertTrue(puzzle.isReadable)
                counts.insert(puzzle.count)
            }
            // 답이 한두 가지로 몰리지 않는다
            XCTAssertGreaterThanOrEqual(counts.count, 6, "\(level)")
        }
    }

    func testHintCellsAreTheBackHalf() {
        let small = Puzzle(rows: [[3, 2, 1], [2, 1, 0], [1, 0, 0]])
        // 3×3: 뒤쪽 대각선부터 다섯 칸 — (0,0) (1,0) (0,1) (2,0) (1,1)
        XCTAssertEqual(small.hintCells, [0, 1, 3, 2, 4])
        var rng = SeededGenerator(seed: 1)
        for level in Level.allCases {
            let puzzle = Puzzle.generate(level: level, using: &rng)
            let n = puzzle.size
            XCTAssertEqual(puzzle.hintCells.count, (n * n + 1) / 2)
            XCTAssertTrue(puzzle.hintCells.contains(0))
            XCTAssertFalse(puzzle.hintCells.contains(n * n - 1))      // 맨 앞 칸은 알려 주지 않는다
        }
    }

    func testSameSeedSamePuzzle() {
        var a = SeededGenerator(seed: 7), b = SeededGenerator(seed: 7), c = SeededGenerator(seed: 8)
        let first = Puzzle.generate(level: .hard, using: &a)
        XCTAssertEqual(first, Puzzle.generate(level: .hard, using: &b))
        XCTAssertNotEqual(first, Puzzle.generate(level: .hard, using: &c))
    }
}
