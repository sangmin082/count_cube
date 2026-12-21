import Foundation

/// 난이도. 판 크기와 쌓는 높이, 그리고 경쟁자들의 빠르기를 정한다.
public enum Level: String, CaseIterable, Codable, Sendable {
    case easy, normal, hard

    /// 바닥 한 변의 칸 수
    public var gridSize: Int {
        switch self {
        case .easy: 3
        case .normal: 4
        case .hard: 5
        }
    }

    /// 한 칸에 쌓을 수 있는 최대 높이
    public var maxHeight: Int { gridSize }

    /// 문제 하나에 들어가는 큐브 수의 범위
    public var cubeRange: ClosedRange<Int> {
        switch self {
        case .easy: 8...16
        case .normal: 20...34
        case .hard: 38...64
        }
    }
}

/// 큐브 더미 한 문제. 바닥은 size×size 칸이고 칸마다 큐브가 빈틈없이 쌓여 있다(떠 있는 큐브 없음).
/// 보는 사람은 (+x, +y, +z) 쪽에 있다. 즉 (0, 0)이 가장 먼 구석이고 x는 오른쪽 앞, y는 왼쪽 앞으로 온다.
public struct Puzzle: Equatable, Sendable {
    public let size: Int
    /// 칸 (x, y)의 높이는 heights[y * size + x]
    public let heights: [Int]

    public init?(size: Int, heights: [Int]) {
        guard size > 0, heights.count == size * size, heights.allSatisfy({ $0 >= 0 }) else { return nil }
        self.size = size
        self.heights = heights
    }

    /// 테스트·화면 예시용: rows[y][x] = 높이
    public init(rows: [[Int]]) {
        size = rows.count
        heights = rows.flatMap { $0 }
        precondition(heights.count == size * size && heights.allSatisfy { $0 >= 0 })
    }

    /// 정답: 큐브의 개수
    public var count: Int { heights.reduce(0, +) }

    public var tallest: Int { heights.max() ?? 0 }

    /// 판 밖은 0
    public func height(_ x: Int, _ y: Int) -> Int {
        guard x >= 0, y >= 0, x < size, y < size else { return 0 }
        return heights[y * size + x]
    }

    // MARK: - 가려짐

    /// 윗면에 찍어 보는 점들. 대각선(x = y)에 걸리지 않게 y를 조금 민다.
    private static let samples: [(Double, Double)] = {
        let steps = [0.125, 0.375, 0.625, 0.875]
        return steps.flatMap { fx in steps.map { fy in (fx, fy + 0.05) } }
    }()

    /// 칸 (x, y)의 윗면(빈칸이면 바닥) 가운데 화면에 보이는 부분의 비율, 0...1.
    /// 윗면의 점에서 보는 사람 쪽 (1, 1, 1)로 나아가다 다른 칸의 큐브 속으로 들어가면 가려진 것이다.
    public func topVisibility(x: Int, y: Int) -> Double {
        let h = Double(height(x, y))
        var visible = 0
        for (fx, fy) in Puzzle.samples {
            let px = Double(x) + fx, py = Double(y) + fy
            var t = 0.0
            var hidden = false
            while true {
                let toX = (px + t + 1e-9).rounded(.down) + 1 - (px + t)
                let toY = (py + t + 1e-9).rounded(.down) + 1 - (py + t)
                t += min(toX, toY)
                let cx = Int((px + t + 1e-9).rounded(.down)), cy = Int((py + t + 1e-9).rounded(.down))
                if cx >= size || cy >= size { break }
                // 이 칸에 들어서는 순간이 가장 낮다. 그때 이미 큐브보다 낮으면 가려진다.
                if Double(height(cx, cy)) > h + t + 1e-9 {
                    hidden = true
                    break
                }
            }
            if !hidden { visible += 1 }
        }
        return Double(visible) / Double(Puzzle.samples.count)
    }

    /// 모든 칸의 윗면이 넉넉히(30% 넘게) 보여서, 그림만 보고 개수를 하나로 정할 수 있는가
    public var isReadable: Bool {
        for y in 0..<size {
            for x in 0..<size where topVisibility(x: x, y: y) < 0.3 { return false }
        }
        return true
    }

    // MARK: - 힌트

    /// 힌트로 높이를 알려 줄 칸들(heights의 인덱스): 가장 뒤쪽부터 절반. 가려진 큐브가 많아 세기 어려운 쪽이다.
    public var hintCells: Set<Int> {
        let order = (0..<size * size).sorted {
            let a = $0 % size + $0 / size, b = $1 % size + $1 / size
            return a == b ? $0 < $1 : a < b
        }
        return Set(order.prefix((size * size + 1) / 2))
    }

    // MARK: - 문제 만들기

    /// 난이도에 맞는 문제 하나. 뒤가 높고 앞이 낮은 더미에 들쭉날쭉함을 섞고,
    /// 그림만으로 답이 정해지는 것만 고른다.
    public static func generate<G: RandomNumberGenerator>(level: Level, using rng: inout G) -> Puzzle {
        generate(size: level.gridSize, maxHeight: level.maxHeight, cubes: level.cubeRange, using: &rng)
    }

    /// 바닥 size×size, 한 칸 높이 maxHeight 이하, 큐브 수가 cubes 안에 드는 문제 하나
    public static func generate<G: RandomNumberGenerator>(
        size n: Int, maxHeight top: Int, cubes: ClosedRange<Int>, using rng: inout G
    ) -> Puzzle {
        if let puzzle = attempt(size: n, maxHeight: top, cubes: cubes, tries: 4000, using: &rng) { return puzzle }
        // 여기까지 올 일은 거의 없다. 반듯한 계단은 언제나 읽을 수 있다.
        return Puzzle(size: n, heights: (0..<n * n).map { max(1, top - $0 % n - $0 / n) })!
    }

    /// 조건에 맞는 문제를 tries번 안에 찾지 못하면 nil
    public static func attempt<G: RandomNumberGenerator>(
        size n: Int, maxHeight top: Int, cubes: ClosedRange<Int>, tries: Int, using rng: inout G
    ) -> Puzzle? {
        for _ in 0..<tries {
            let tilt = Double.random(in: 0.35...1.1, using: &rng)
            let noise = Double.random(in: 0.8...1.8, using: &rng)
            var heights = [Int](repeating: 0, count: n * n)
            for y in 0..<n {
                for x in 0..<n {
                    let depth = n > 1 ? Double(x + y) / Double(2 * (n - 1)) : 0
                    let base = Double(top) * (1 - tilt * depth)
                    let value = (base + Double.random(in: -noise...noise, using: &rng)).rounded()
                    heights[y * n + x] = min(top, max(0, Int(value)))
                }
            }
            let puzzle = Puzzle(size: n, heights: heights)!
            if cubes.contains(puzzle.count), puzzle.isReadable { return puzzle }
        }
        return nil
    }

    public static func generate(level: Level) -> Puzzle {
        var rng = SystemRandomNumberGenerator()
        return generate(level: level, using: &rng)
    }
}

/// 씨앗이 같으면 같은 수열을 내는 난수기(SplitMix64). 테스트에서 문제와 경쟁을 재현하는 데 쓴다.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
