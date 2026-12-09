import Foundation

/// 함께 푸는 경쟁자 한 명이 정답을 맞히기까지
public struct Racer: Equatable, Sendable {
    /// 플레이어 번호 (나는 1번, 경쟁자는 2번부터)
    public let number: Int
    /// 문제 공개부터 정답까지 걸린 시간(초)
    public let time: Double
    /// 그 전에 낸 오답 수
    public let wrongAnswers: Int

    public init(number: Int, time: Double, wrongAnswers: Int) {
        self.number = number
        self.time = time
        self.wrongAnswers = wrongAnswers
    }
}

/// 순위표 한 줄
public struct Standing: Equatable, Sendable {
    public let rank: Int
    /// nil이면 나
    public let racer: Racer?
    public let time: Double

    public var isPlayer: Bool { racer == nil }
}

/// 한 문제를 두고 벌이는 순위 경쟁. 경쟁자들이 언제 맞히는지는 문제가 공개될 때 이미 정해져 있다.
public struct Race: Sendable {
    /// 오답을 내면 답을 낼 수 없는 시간(초)
    public static let lockout: Double = 20
    /// 이만큼이 정답을 맞히면 게임이 끝난다
    public static let winners = 15
    /// 나를 뺀 경쟁자 수 (모두 20명)
    public static let botCount = 19

    /// 맞힌 순서대로
    public let bots: [Racer]

    public init(bots: [Racer]) {
        precondition(bots.count >= Race.winners)
        self.bots = bots.sorted { $0.time < $1.time }
    }

    /// 경쟁자들의 풀이를 미리 정한다. 큐브가 많을수록 오래 걸리고, 넷에 한 번꼴로 틀려 20초를 잃는다.
    public static func simulate<G: RandomNumberGenerator>(puzzle: Puzzle, level: Level, using rng: inout G) -> Race {
        let perCube: Double
        switch level {
        case .easy: perCube = 1.5
        case .normal: perCube = 1.25
        case .hard: perCube = 1.1
        }
        let typical = 4 + Double(puzzle.count) * perCube
        var bots: [Racer] = []
        for i in 0..<botCount {
            // 사람마다 빠르기가 다르다: 로그정규분포
            let u1 = Double.random(in: 1e-9..<1, using: &rng), u2 = Double.random(in: 0..<1, using: &rng)
            let gauss = (-2 * log(u1)).squareRoot() * cos(2 * Double.pi * u2)
            var time = typical * exp(0.35 * gauss)
            var wrong = 0
            while wrong < 3, Double.random(in: 0..<1, using: &rng) < 0.25 {
                wrong += 1
                time += lockout + Double.random(in: 4...12, using: &rng)
            }
            bots.append(Racer(number: i + 2, time: time, wrongAnswers: wrong))
        }
        return Race(bots: bots)
    }

    public static func simulate(puzzle: Puzzle, level: Level) -> Race {
        var rng = SystemRandomNumberGenerator()
        return simulate(puzzle: puzzle, level: level, using: &rng)
    }

    /// 경쟁자 15명이 모두 맞히는 때. 그때까지 못 맞히면 순위 밖이다.
    public var closingTime: Double { bots[Race.winners - 1].time }

    /// t초까지 정답을 맞힌 경쟁자 수
    public func correctCount(at t: Double) -> Int {
        bots.prefix { $0.time <= t }.count
    }

    /// 내가 t초에 맞혔을 때의 순위. 이미 15명이 맞혔으면 nil.
    public func rank(finishingAt t: Double) -> Int? {
        let rank = bots.prefix { $0.time < t }.count + 1
        return rank <= Race.winners ? rank : nil
    }

    /// 최종 순위표(15위까지). playerTime이 nil이거나 너무 늦으면 경쟁자들만 들어간다.
    public func standings(playerTime: Double?) -> [Standing] {
        var entries: [(racer: Racer?, time: Double)] = bots.map { ($0, $0.time) }
        if let playerTime, let rank = rank(finishingAt: playerTime) {
            entries.insert((nil, playerTime), at: rank - 1)
        }
        return entries.prefix(Race.winners).enumerated().map {
            Standing(rank: $0.offset + 1, racer: $0.element.racer, time: $0.element.time)
        }
    }
}
