import Foundation

/// 게임의 고정 규칙
public enum Rules {
    /// 오답 잠금을 켰을 때 답을 낼 수 없는 시간(초)
    public static let lockout: Double = 20
    /// 문제 공개 전 카운트다운(초)
    public static let countdown: Double = 3
}

/// 함께 하기 한 판의 결과
public enum Outcome: Equatable, Sendable {
    case win, lose
}

/// 두 사람이 같은 문제를 동시에 푸는 대결
public enum Duel {
    /// 문제 공개부터 정답까지 걸린 시간으로 승패를 가린다. 못 맞힌 쪽은 nil.
    /// 둘 다 아직이면 nil(진행 중), 시간이 똑같으면 방장이 이긴 것으로 한다(양쪽이 같은 결론을 내도록).
    public static func outcome(mine: Double?, theirs: Double?, iAmHost: Bool) -> Outcome? {
        switch (mine, theirs) {
        case (nil, nil): return nil
        case (.some, nil): return .win
        case (nil, .some): return .lose
        case let (m?, t?):
            if m == t { return iAmHost ? .win : .lose }
            return m < t ? .win : .lose
        }
    }
}

extension Puzzle {
    /// 상대가 보내온 문제. 크기가 터무니없거나 그림만으로 답이 정해지지 않으면 받지 않는다.
    public init?(receivedSize size: Int, heights: [Int]) {
        guard (2...6).contains(size), heights.allSatisfy({ (0...6).contains($0) }),
              let puzzle = Puzzle(size: size, heights: heights),
              puzzle.count > 0, puzzle.isReadable
        else { return nil }
        self = puzzle
    }
}
