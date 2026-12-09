import SwiftUI

enum GameMode: Equatable {
    /// 19명의 경쟁자와 순위 다툼
    case race
    /// 혼자서 시간 재기
    case practice
}

/// 한 판의 진행: 카운트다운 → 문제 공개 → 답 입력(오답이면 20초 잠금) → 결과
@MainActor
final class GameModel: ObservableObject {
    enum Phase: Equatable {
        /// 문제 공개까지 남은 초
        case countdown(Int)
        case playing
        case finished
    }

    /// 딜러가 알리는 소식: 경쟁자 한 명이 정답을 맞혔다
    struct News: Equatable {
        let number: Int
        let rank: Int
    }

    static let countdownSeconds = 3.0
    static let maxDigits = 3

    let mode: GameMode
    let level: Level

    @Published private(set) var phase: Phase = .countdown(3)
    @Published private(set) var puzzle: Puzzle
    /// 문제 공개 뒤 흐른 시간(초)
    @Published private(set) var elapsed = 0.0
    @Published private(set) var entry = ""
    /// 이 시각(elapsed 기준)까지 답을 낼 수 없다
    @Published private(set) var lockedUntil: Double?
    @Published private(set) var wrongCount = 0
    /// 지금까지 정답을 맞힌 경쟁자 수
    @Published private(set) var botsCorrect = 0
    @Published private(set) var news: News?
    /// 내가 맞힌 시각. 못 맞히고 끝났으면 nil
    @Published private(set) var playerTime: Double?
    @Published private(set) var playerRank: Int?
    @Published private(set) var isNewBest = false

    private var race: Race?
    private var openedAt: Date

    init(mode: GameMode, level: Level) {
        self.mode = mode
        self.level = level
        let puzzle = Puzzle.generate(level: level)
        self.puzzle = puzzle
        race = mode == .race ? Race.simulate(puzzle: puzzle, level: level) : nil
        openedAt = Date().addingTimeInterval(GameModel.countdownSeconds)
    }

    // MARK: - 화면에 보여 줄 값

    var isRace: Bool { mode == .race }

    /// 잠금이 풀릴 때까지 남은 초(올림). 잠기지 않았으면 nil
    var lockRemaining: Int? {
        guard phase == .playing, let lockedUntil, lockedUntil > elapsed else { return nil }
        return Int((lockedUntil - elapsed).rounded(.up))
    }

    var canType: Bool { phase == .playing && lockRemaining == nil }

    /// 정답자 수 (나 포함)
    var correctCount: Int {
        min(Race.winners, botsCorrect + (playerRank == nil ? 0 : 1))
    }

    /// 최종 순위표
    var standings: [Standing] {
        race?.standings(playerTime: playerTime) ?? []
    }

    // MARK: - 시계

    /// 화면이 0.1초마다 부른다
    func tick(now: Date = Date()) {
        guard phase != .finished else { return }
        let t = now.timeIntervalSince(openedAt)
        guard t >= 0 else {
            phase = .countdown(Int((-t).rounded(.up)))
            return
        }
        if phase != .playing {
            phase = .playing
            Haptics.place()
        }
        elapsed = t
        if let lockedUntil, lockedUntil <= t { self.lockedUntil = nil }

        guard let race else { return }
        let correct = min(race.correctCount(at: t), Race.winners)
        if correct > botsCorrect {
            botsCorrect = correct
            news = News(number: race.bots[correct - 1].number, rank: correct)
        }
        if correct >= Race.winners {
            // 15명이 먼저 맞혔다
            elapsed = race.closingTime
            finish(time: nil, rank: nil)
        }
    }

    // MARK: - 입력

    func type(_ digit: Int) {
        guard canType, entry.count < GameModel.maxDigits else { return }
        if entry == "0" { entry = "" }
        entry += String(digit)
        Haptics.tap()
    }

    func deleteLast() {
        guard canType, !entry.isEmpty else { return }
        entry.removeLast()
        Haptics.tap()
    }

    func submit(now: Date = Date()) {
        tick(now: now)
        guard canType, let answer = Int(entry) else { return }
        if answer == puzzle.count {
            if let race {
                guard let rank = race.rank(finishingAt: elapsed) else { return }
                finish(time: elapsed, rank: rank)
            } else {
                finish(time: elapsed, rank: nil)
            }
        } else {
            wrongCount += 1
            lockedUntil = elapsed + Race.lockout
            entry = ""
            Haptics.failure()
        }
    }

    private func finish(time: Double?, rank: Int?) {
        playerTime = time
        playerRank = rank
        phase = .finished
        lockedUntil = nil
        if let race {
            botsCorrect = min(race.correctCount(at: elapsed), Race.winners)
            Stats.addRace(rank: rank, level: level)
        } else if let time {
            isNewBest = Stats.addPractice(time: time, level: level)
        }
        if time != nil { Haptics.success() } else { Haptics.failure() }
    }

    /// 새 문제로 한 판 더
    func restart() {
        let puzzle = Puzzle.generate(level: level)
        self.puzzle = puzzle
        race = mode == .race ? Race.simulate(puzzle: puzzle, level: level) : nil
        openedAt = Date().addingTimeInterval(GameModel.countdownSeconds)
        phase = .countdown(Int(GameModel.countdownSeconds))
        elapsed = 0
        entry = ""
        lockedUntil = nil
        wrongCount = 0
        botsCorrect = 0
        news = nil
        playerTime = nil
        playerRank = nil
        isNewBest = false
    }
}
