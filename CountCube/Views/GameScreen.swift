import SwiftUI

struct GameScreen: View {
    @StateObject private var model: GameModel
    @Environment(\.dismiss) private var dismiss
    @State private var showTutorial = false
    @ObservedObject private var store = Store.shared
    private let clock = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    /// UI 테스트가 정답을 읽을 수 있게 한다 (-uiTest로 실행했을 때만)
    private let exposesAnswer = ProcessInfo.processInfo.arguments.contains("-uiTest")

    init(level: Level, locksOnWrong: Bool) {
        _model = StateObject(wrappedValue: GameModel(mode: .solo, level: level, locksOnWrong: locksOnWrong))
    }

    /// 함께 하기: 로비가 연결을 쥔 채로 만든 모델을 넘겨준다
    init(model: GameModel) {
        _model = StateObject(wrappedValue: model)
    }

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            VStack(spacing: 10) {
                topBar
                if model.isOnline {
                    scoreboard
                        .padding(.horizontal, 16)
                }
                stage
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if model.phase == .finished {
                    result
                        .padding(.horizontal, 16)
                } else {
                    answerPanel
                        .padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 8)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                // 광고는 판이 끝난 뒤에만
                if model.phase == .finished { BannerSlot() }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showTutorial) { TutorialView() }
        .onReceive(clock) { _ in model.tick() }
        .onChange(of: model.phase) { _, phase in
            if phase == .finished { AdManager.shared.gameFinished() }
        }
    }

    // MARK: - 머리글

    private var title: LocalizedStringKey { model.isOnline ? "함께 하기" : "혼자 하기" }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(.body, weight: .semibold))
                    .frame(width: 44, height: 36)
            }
            .accessibilityLabel(Text("나가기"))
            Spacer()
            VStack(spacing: 0) {
                Text(title)
                    .font(.system(.headline, design: .serif))
                HStack(spacing: 4) {
                    Text(model.level.label)
                    if model.locksOnWrong {
                        Text(verbatim: "·")
                        Text("오답 잠금")
                    }
                }
                .font(.caption2)
                .foregroundStyle(Theme.inkSoft)
            }
            Spacer()
            Button {
                showTutorial = true
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(.body, weight: .semibold))
                    .frame(width: 44, height: 36)
            }
            .accessibilityLabel(Text("튜토리얼"))
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 4)
    }

    // MARK: - 함께 하기 현황

    private var scoreboard: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("나 \(model.myWins) : \(model.rivalWins) 상대")
                .font(.system(.subheadline, design: .rounded).monospacedDigit().weight(.bold))
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier("score")
            Spacer()
            Text(rivalLine)
                .font(.caption)
                .foregroundStyle(model.rivalLeft ? Theme.accent : Theme.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityIdentifier("rival")
        }
    }

    private var rivalLine: LocalizedStringKey {
        if model.rivalLeft { return "상대가 나갔습니다" }
        switch model.phase {
        case .waiting: return "방장이 문제를 내는 중…"
        case .countdown: return "두 사람에게 같은 문제가 공개됩니다"
        case .playing:
            if model.rivalWrong > 0 { return "상대 오답 \(model.rivalWrong)번" }
            return "상대도 세는 중…"
        case .finished:
            if model.rivalWantsRematch && !model.iWantRematch { return "상대가 한 판 더를 원합니다" }
            if model.iWantRematch { return "상대의 답을 기다리는 중…" }
            return "먼저 맞힌 사람이 이깁니다"
        }
    }

    // MARK: - 문제

    @ViewBuilder
    private var stage: some View {
        switch model.phase {
        case .waiting:
            VStack(spacing: 12) {
                ProgressView().tint(Theme.inkSoft)
                Text("방장이 문제를 내는 중…")
                    .font(.system(.body, design: .serif))
                    .italic()
                    .foregroundStyle(Theme.inkSoft)
            }
        case .countdown(let seconds):
            VStack(spacing: 12) {
                Text(verbatim: "\(seconds)")
                    .font(.system(size: 96, weight: .black, design: .serif))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
                    .accessibilityIdentifier("countdown")
                Text("곧 문제가 공개됩니다")
                    .font(.system(.body, design: .serif))
                    .italic()
                    .foregroundStyle(Theme.inkSoft)
            }
        case .playing, .finished:
            CubeStackView(puzzle: model.puzzle, showHeights: model.phase == .finished, hintCells: model.hintCells)
                .accessibilityElement()
                .accessibilityLabel(Text("큐브 더미"))
                .accessibilityValue(exposesAnswer ? Text(verbatim: "\(model.puzzle.count)") : Text(verbatim: ""))
                .accessibilityIdentifier("board")
                .overlay(alignment: .topTrailing) {
                    if model.canUseHint { hintButton }
                }
        }
    }

    /// 힌트: 뒤쪽 절반 칸의 높이를 적어 준다. 광고 제거를 사지 않았으면 보상형 광고를 본 뒤에 준다
    private var hintButton: some View {
        Button {
            model.pause()
            AdManager.shared.showRewarded { earned in
                model.resume(withHint: earned)
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "lightbulb.fill")
                Text("힌트")
                if AdManager.shared.isEnabled, !store.adsRemoved {
                    Text("광고")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(Theme.paper)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(Theme.inkSoft))
                }
            }
            .font(.system(.footnote, weight: .bold))
            .foregroundStyle(Theme.ink)
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(Capsule().fill(Theme.paper).overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 1.2)))
        }
        .accessibilityIdentifier("hint")
    }

    // MARK: - 답 입력

    private var answerPanel: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: model.elapsed.secondsText)
                    .font(.system(.title3, design: .rounded).monospacedDigit().weight(.semibold))
                    .foregroundStyle(Theme.inkSoft)
                    .frame(width: 80, alignment: .leading)
                    .accessibilityIdentifier("timer")
                Spacer()
                if let remaining = model.lockRemaining {
                    Text("오답! \(remaining)초 뒤에 다시 입력")
                        .font(.system(.headline, weight: .bold))
                        .foregroundStyle(Theme.accent)
                        .accessibilityIdentifier("lock")
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(verbatim: model.entry.isEmpty ? "?" : model.entry)
                            .font(.system(size: 40, weight: .black, design: .rounded).monospacedDigit())
                            .foregroundStyle(model.entry.isEmpty ? Theme.hairline : Theme.ink)
                            .accessibilityIdentifier("entry")
                        Text("개")
                            .font(.system(.title3, design: .serif))
                            .foregroundStyle(Theme.inkSoft)
                    }
                }
                Spacer()
                Group {
                    if model.wrongCount > 0, model.lockRemaining == nil {
                        Text("오답 \(model.wrongCount)번")
                            .font(.system(.footnote, weight: .bold))
                            .foregroundStyle(Theme.accent)
                            .accessibilityIdentifier("wrongCount")
                    } else {
                        Color.clear.frame(height: 1)
                    }
                }
                .frame(width: 80, alignment: .trailing)
            }
            .frame(height: 50)

            Keypad(
                canSubmit: !model.entry.isEmpty,
                onDigit: { model.type($0) },
                onDelete: { model.deleteLast() },
                onSubmit: { model.submit() }
            )
            .disabled(!model.canType)
            .opacity(model.canType ? 1 : 0.35)
        }
    }

    // MARK: - 결과

    private var headline: LocalizedStringKey {
        switch model.outcome {
        case .win: "승리!"
        case .lose: "패배"
        case nil: "정답!"
        }
    }

    private var detail: LocalizedStringKey {
        let answer = model.puzzle.count
        let mine = model.playerTime?.secondsText ?? ""
        let theirs = model.rivalTime?.secondsText ?? ""
        switch (model.playerTime, model.rivalTime) {
        case (nil, _):
            return "상대가 \(theirs)초에 먼저 맞혔습니다 · 정답은 \(answer)개"
        case (.some, .some):
            return "나 \(mine)초 · 상대 \(theirs)초 · 정답은 \(answer)개"
        case (.some, nil):
            if model.hintUsed { return "\(mine)초 · 힌트 사용 · 오답 \(model.wrongCount)번 · 정답은 \(answer)개" }
            return "\(mine)초 · 오답 \(model.wrongCount)번 · 정답은 \(answer)개"
        }
    }

    private var result: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(headline)
                    .font(.system(size: 40, weight: .black, design: .serif))
                    .foregroundStyle(model.outcome == .lose ? Theme.ink : Theme.accent)
                    .accessibilityIdentifier("result")
                if model.isNewBest {
                    Text("새 기록")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Theme.accent))
                }
                Spacer()
            }
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("detail")

            HStack(spacing: 10) {
                Button("홈으로") { AdManager.shared.showInterstitialIfDue { dismiss() } }
                    .buttonStyle(InkButtonStyle())
                Button("한 판 더") {
                    if model.isOnline {
                        // 상대를 기다리게 하지 않는다
                        model.requestRematch()
                    } else {
                        AdManager.shared.showInterstitialIfDue { model.requestRematch() }
                    }
                }
                    .buttonStyle(InkButtonStyle(filled: true))
                    .disabled(!model.canRematch)
                    .accessibilityIdentifier("again")
            }
        }
    }
}
