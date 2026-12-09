import XCTest
@testable import CountCubeCore

final class RaceTests: XCTestCase {
    /// 2번부터 20번까지가 10초, 20초, …, 190초에 맞히는 경쟁
    private var steady: Race {
        Race(bots: (0..<19).map { Racer(number: $0 + 2, time: Double($0 + 1) * 10, wrongAnswers: 0) }.reversed())
    }

    func testBotsAreSortedByTime() {
        XCTAssertEqual(steady.bots.first?.number, 2)
        XCTAssertEqual(steady.bots.map(\.time), steady.bots.map(\.time).sorted())
    }

    func testRank() {
        XCTAssertEqual(steady.rank(finishingAt: 5), 1)
        XCTAssertEqual(steady.rank(finishingAt: 15), 2)
        XCTAssertEqual(steady.rank(finishingAt: 145), 15)
        XCTAssertNil(steady.rank(finishingAt: 155))     // 이미 15명이 맞혔다
        XCTAssertEqual(steady.closingTime, 150)
    }

    func testCorrectCount() {
        XCTAssertEqual(steady.correctCount(at: 0), 0)
        XCTAssertEqual(steady.correctCount(at: 10), 1)
        XCTAssertEqual(steady.correctCount(at: 149.9), 14)
        XCTAssertEqual(steady.correctCount(at: 1000), 19)
    }

    func testStandings() {
        let table = steady.standings(playerTime: 25)
        XCTAssertEqual(table.count, 15)
        XCTAssertEqual(table.map(\.rank), Array(1...15))
        XCTAssertTrue(table[2].isPlayer)
        XCTAssertEqual(table[2].time, 25)
        XCTAssertEqual(table[3].racer?.number, 4)
        XCTAssertEqual(table.last?.racer?.number, 15)   // 나 때문에 한 명이 밀려난다

        let late = steady.standings(playerTime: 500)
        XCTAssertFalse(late.contains { $0.isPlayer })
        XCTAssertEqual(late, steady.standings(playerTime: nil))
        XCTAssertEqual(late.last?.time, 150)
    }

    func testSimulatedRace() {
        var rng = SeededGenerator(seed: 11)
        for level in Level.allCases {
            let puzzle = Puzzle.generate(level: level, using: &rng)
            let race = Race.simulate(puzzle: puzzle, level: level, using: &rng)
            XCTAssertEqual(race.bots.count, Race.botCount)
            XCTAssertEqual(Set(race.bots.map(\.number)), Set(2...20))
            for bot in race.bots {
                XCTAssertGreaterThan(bot.time, 2)
                XCTAssertLessThan(bot.time, 600)
                // 오답마다 적어도 20초를 잃는다
                XCTAssertGreaterThanOrEqual(bot.time, Double(bot.wrongAnswers) * Race.lockout)
            }
        }
    }

    func testSameSeedSameRace() {
        let puzzle = Puzzle(rows: [[3, 2, 1], [2, 1, 0], [1, 0, 0]])
        var a = SeededGenerator(seed: 3), b = SeededGenerator(seed: 3)
        XCTAssertEqual(Race.simulate(puzzle: puzzle, level: .easy, using: &a).bots,
                       Race.simulate(puzzle: puzzle, level: .easy, using: &b).bots)
    }

    /// 침착하게 세는 사람(큐브 하나에 0.8초 + 3초)은 대체로 순위 안에 든다
    func testCarefulPlayerUsuallyPlaces() {
        var rng = SeededGenerator(seed: 99)
        for level in Level.allCases {
            var placed = 0, first = 0
            for _ in 0..<300 {
                let puzzle = Puzzle.generate(level: level, using: &rng)
                let race = Race.simulate(puzzle: puzzle, level: level, using: &rng)
                let rank = race.rank(finishingAt: 3 + Double(puzzle.count) * 0.8)
                if rank != nil { placed += 1 }
                if rank == 1 { first += 1 }
            }
            XCTAssertGreaterThan(placed, 290, "\(level)")
            XCTAssertLessThan(first, 290, "\(level): 1위가 너무 쉽다")
            print("\(level): 순위 안 \(placed)/300, 1위 \(first)/300")
        }
    }
}
