import SwiftUI

enum GameMode: Equatable {
    /// 혼자서 시간 재기
    case solo
    /// 방코드로 만난 상대와 같은 문제 풀기. 방장이 문제를 낸다
    case online(isHost: Bool)
}

/// 한 판의 진행: (문제 기다리기 →) 카운트다운 → 문제 공개 → 답 입력 → 결과
@MainActor
final class GameModel: ObservableObject {
    enum Phase: Equatable {
        /// 방장이 문제를 보내 주기를 기다리는 중
        case waiting
        /// 문제 공개까지 남은 초
        case countdown(Int)
        case playing
        case finished
    }

    static let maxDigits = 3

    let mode: GameMode

    @Published private(set) var level: Level
    /// 오답을 내면 20초 동안 답을 낼 수 없다
    @Published private(set) var locksOnWrong: Bool
    @Published private(set) var phase: Phase = .waiting
    @Published private(set) var puzzle = Puzzle(rows: [[1]])
    /// 문제 공개 뒤 흐른 시간(초)
    @Published private(set) var elapsed = 0.0
    @Published private(set) var entry = ""
    /// 이 시각(elapsed 기준)까지 답을 낼 수 없다
    @Published private(set) var lockedUntil: Double?
    @Published private(set) var wrongCount = 0
    /// 내가 맞힌 시각. 못 맞히고 끝났으면 nil
    @Published private(set) var playerTime: Double?
    @Published private(set) var isNewBest = false
    /// 이번 판에 힌트를 썼다 (혼자 하기에서만, 한 판에 한 번). 힌트를 쓴 판은 최고 기록에 넣지 않는다
    @Published private(set) var hintUsed = false

    // 함께 하기
    @Published private(set) var rivalTime: Double?
    @Published private(set) var rivalWrong = 0
    @Published private(set) var rivalLeft = false
    @Published private(set) var outcome: Outcome?
    @Published private(set) var myWins = 0
    @Published private(set) var rivalWins = 0
    @Published private(set) var iWantRematch = false
    @Published private(set) var rivalWantsRematch = false

    private let client: RoomClient?
    private var openedAt = Date()
    /// 이번 판을 시작할 때의 점수
    private var scoreBefore = (mine: 0, rival: 0)
    /// 시계를 멈춘 때 (힌트 광고를 보는 동안)
    private var pausedAt: Date?

    init(mode: GameMode, level: Level, locksOnWrong: Bool, client: RoomClient? = nil) {
        self.mode = mode
        self.level = level
        self.locksOnWrong = locksOnWrong
        self.client = client
        if mode != .online(isHost: false) {
            startRound()
        }
        client?.onOpponentLeft = { [weak self] in self?.rivalDidLeave() }
        client?.onRemoteEvent = { [weak self] in self?.receive($0) }
    }

    // MARK: - 화면에 보여 줄 값

    var isOnline: Bool { mode != .solo }
    private var isHost: Bool { mode == .online(isHost: true) }

    /// 잠금이 풀릴 때까지 남은 초(올림). 잠기지 않았으면 nil
    var lockRemaining: Int? {
        guard phase == .playing, let lockedUntil, lockedUntil > elapsed else { return nil }
        return Int((lockedUntil - elapsed).rounded(.up))
    }

    var canType: Bool { phase == .playing && lockRemaining == nil && pausedAt == nil }

    /// 힌트를 볼 수 있는가
    var canUseHint: Bool { !isOnline && phase == .playing && !hintUsed && pausedAt == nil }

    /// 힌트로 높이를 적어 줄 칸
    var hintCells: Set<Int> { hintUsed ? puzzle.hintCells : [] }

    /// 한 판 더를 누를 수 있는가
    var canRematch: Bool { phase == .finished && !rivalLeft && !iWantRematch }

    // MARK: - 한 판 시작

    /// 새 문제를 내고 카운트다운을 시작한다 (혼자 하기, 또는 방장)
    private func startRound() {
        let puzzle = Puzzle.generate(level: level)
        client?.sendStart(puzzle: puzzle, level: level, lock: locksOnWrong)
        begin(puzzle)
    }

    private func begin(_ puzzle: Puzzle) {
        self.puzzle = puzzle
        openedAt = Date().addingTimeInterval(Rules.countdown)
        phase = .countdown(Int(Rules.countdown))
        elapsed = 0
        entry = ""
        lockedUntil = nil
        wrongCount = 0
        playerTime = nil
        isNewBest = false
        hintUsed = false
        pausedAt = nil
        rivalTime = nil
        rivalWrong = 0
        outcome = nil
        iWantRematch = false
        rivalWantsRematch = false
        scoreBefore = (myWins, rivalWins)
    }

    // MARK: - 시계

    /// 화면이 0.1초마다 부른다
    func tick(now: Date = Date()) {
        guard phase != .finished, phase != .waiting, pausedAt == nil else { return }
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
    }

    // MARK: - 힌트

    /// 힌트 광고를 보는 동안 시계를 멈춘다
    func pause() {
        guard canUseHint else { return }
        pausedAt = Date()
    }

    /// 광고가 끝났다. 멈춘 만큼 시계를 뒤로 밀고, 끝까지 봤으면 힌트를 준다
    func resume(withHint: Bool) {
        guard let pausedAt else { return }
        openedAt = openedAt.addingTimeInterval(Date().timeIntervalSince(pausedAt))
        self.pausedAt = nil
        if withHint, phase == .playing {
            hintUsed = true
            Haptics.place()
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
            playerTime = elapsed
            client?.sendDone(time: elapsed)
            finish()
        } else {
            wrongCount += 1
            entry = ""
            if locksOnWrong { lockedUntil = elapsed + Rules.lockout }
            client?.sendWrong(count: wrongCount)
            Haptics.failure()
        }
    }

    /// 나나 상대가 정답을 맞혀 판이 끝났다. 거의 동시에 맞혔을 때는 상대의 시간이 뒤늦게 와서 다시 불린다.
    private func finish() {
        phase = .finished
        lockedUntil = nil
        if isOnline {
            outcome = Duel.outcome(mine: playerTime, theirs: rivalTime, iAmHost: isHost)
            myWins = scoreBefore.mine + (outcome == .win ? 1 : 0)
            rivalWins = scoreBefore.rival + (outcome == .lose ? 1 : 0)
        } else if let playerTime, !hintUsed {
            isNewBest = Stats.addSolo(time: playerTime, level: level)
        }
        if outcome == .lose { Haptics.failure() } else { Haptics.success() }
    }

    // MARK: - 한 판 더

    func requestRematch() {
        guard canRematch else { return }
        guard isOnline else {
            startRound()
            return
        }
        iWantRematch = true
        client?.sendRematch()
        startNextIfAgreed()
    }

    /// 둘 다 원하면 방장이 새 문제를 낸다. 참가자는 그 문제가 오기를 기다린다.
    private func startNextIfAgreed() {
        if iWantRematch, rivalWantsRematch, isHost { startRound() }
    }

    // MARK: - 상대

    private func receive(_ event: RoomClient.RemoteEvent) {
        switch event {
        case .start(let puzzle, let level, let lock):
            guard !isHost, phase == .waiting || phase == .finished else { return }
            self.level = level
            locksOnWrong = lock
            begin(puzzle)
        case .done(let time):
            guard phase == .playing || (phase == .finished && rivalTime == nil) else { return }
            rivalTime = time
            finish()
        case .wrong(let count):
            guard phase == .playing else { return }
            rivalWrong = count
        case .rematch:
            guard phase == .finished else { return }
            rivalWantsRematch = true
            startNextIfAgreed()
        }
    }

    private func rivalDidLeave() {
        rivalLeft = true
        iWantRematch = false
    }
}
