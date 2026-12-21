import Foundation

/// 큐브 나라 탐험: 지도를 따라 아래에서 위로 올라가는 스테이지들.
/// 처음에는 큐브 몇 개짜리라 보자마자 풀 수 있고, 아주 천천히 어려워진다.
public struct Stage: Equatable, Sendable {
    /// 지역 하나에 들어가는 스테이지 수
    public static let perRegion = 20
    /// 모든 스테이지 수
    public static let count = Region.allCases.count * perRegion

    /// 1부터 센다
    public let number: Int

    public init?(_ number: Int) {
        guard (1...Stage.count).contains(number) else { return nil }
        self.number = number
    }

    public var region: Region { Region.allCases[(number - 1) / Stage.perRegion] }
    /// 지역 안에서 몇 번째인가 (1부터)
    public var numberInRegion: Int { (number - 1) % Stage.perRegion + 1 }
    public var isLastInRegion: Bool { numberInRegion == Stage.perRegion }
    public var next: Stage? { Stage(number + 1) }

    /// 0(처음)...1(끝). 처음에는 아주 느리게 오른다
    private var progress: Double {
        let t = Double(number - 1) / Double(Stage.count - 1)
        return pow(t, 1.6)
    }

    /// 목표 큐브 수: 3개에서 시작해 마지막엔 75개쯤
    public var targetCubes: Int { Int((3 + 72 * progress).rounded()) }

    /// 바닥 한 변: 큐브가 많아지면 넓어진다
    public var gridSize: Int {
        switch targetCubes {
        case ...6: 2
        case ...18: 3
        case ...34: 4
        case ...50: 5
        default: 6
        }
    }

    /// 큐브 수의 범위
    public var cubeRange: ClosedRange<Int> {
        let spread = max(1, targetCubes / 12)
        return max(1, targetCubes - spread)...(targetCubes + spread)
    }

    /// 이 스테이지의 문제. 누가 풀어도 같다
    public var puzzle: Puzzle {
        var rng = SeededGenerator(seed: 0xC0BE_5EED &+ UInt64(number) &* 7919)
        let n = gridSize
        // 낮게 쌓는 것부터 해 보고, 큐브 수가 모자라면 한 층씩 높인다
        let lowest = max(2, Int((Double(targetCubes) / Double(n * n)).rounded(.up)) + 1)
        for _ in 0..<20 {
            for top in lowest...(n + 4) {
                if let puzzle = Puzzle.attempt(size: n, maxHeight: top, cubes: cubeRange, tries: 1500, using: &rng) {
                    return puzzle
                }
            }
        }
        return Puzzle.generate(size: n, maxHeight: n + 4, cubes: cubeRange, using: &rng)
    }

    /// 별 셋을 받는 시간(초): 큐브가 많을수록 넉넉하다
    public static func parTime(cubes: Int) -> Double { 2.5 + Double(cubes) * 0.4 }

    /// 별 1~3개. 틀리지 않고 힌트 없이 기준 시간 안이면 셋, 한 번까지 틀리고 두 배 시간 안이면 둘
    public static func stars(cubes: Int, time: Double, wrong: Int, hintUsed: Bool) -> Int {
        let par = parTime(cubes: cubes)
        if wrong == 0, !hintUsed, time <= par { return 3 }
        if wrong <= 1, time <= par * 2 { return 2 }
        return 1
    }
}

/// 큐브 나라의 지역. 아래(처음)에서 위(끝)로 올라간다
public enum Region: Int, CaseIterable, Sendable {
    case meadow, desert, mushroom, lake, snow, crystal, volcano, cloud, temple, castle

    public var stages: ClosedRange<Int> {
        (rawValue * Stage.perRegion + 1)...((rawValue + 1) * Stage.perRegion)
    }
}

/// 스테이지마다 받은 별(0이면 아직 못 깸)
public struct StageProgress: Equatable, Sendable {
    public private(set) var stars: [Int]

    public init(stars: [Int] = []) {
        self.stars = Array(stars.prefix(Stage.count)).map { min(3, max(0, $0)) }
    }

    public func stars(of number: Int) -> Int {
        number >= 1 && number <= stars.count ? stars[number - 1] : 0
    }

    public func isCleared(_ number: Int) -> Bool { stars(of: number) > 0 }

    /// 앞 스테이지를 깨면 열린다
    public func isUnlocked(_ number: Int) -> Bool {
        number == 1 || (number <= Stage.count && isCleared(number - 1))
    }

    /// 지금 도전할 스테이지: 열려 있는 가장 높은 스테이지
    public var current: Int {
        var n = 1
        while n < Stage.count, isCleared(n) { n += 1 }
        return n
    }

    public var totalStars: Int { stars.reduce(0, +) }

    public func stars(in region: Region) -> Int { region.stages.map { stars(of: $0) }.reduce(0, +) }

    /// 더 좋은 기록이면 바꾸고 true
    @discardableResult
    public mutating func record(_ number: Int, stars new: Int) -> Bool {
        guard (1...Stage.count).contains(number), new > stars(of: number) else { return false }
        if stars.count < number { stars += [Int](repeating: 0, count: number - stars.count) }
        stars[number - 1] = min(3, new)
        return true
    }
}
