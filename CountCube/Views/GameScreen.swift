import SwiftUI

struct GameScreen: View {
    @StateObject private var model: GameModel
    @Environment(\.dismiss) private var dismiss
    @State private var showRules = false
    private let clock = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    /// UI 테스트가 정답을 읽을 수 있게 한다 (-uiTest로 실행했을 때만)
    private let exposesAnswer = ProcessInfo.processInfo.arguments.contains("-uiTest")

    init(mode: GameMode, level: Level) {
        _model = StateObject(wrappedValue: GameModel(mode: mode, level: level))
    }

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            VStack(spacing: 10) {
                topBar
                if model.isRace {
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
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showRules) { RulesView() }
        .onReceive(clock) { _ in model.tick() }
    }

    // MARK: - 머리글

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
                Text(model.level.label)
                    .font(.caption2)
                    .foregroundStyle(Theme.inkSoft)
            }
            Spacer()
            Button {
                showRules = true
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(.body, weight: .semibold))
                    .frame(width: 44, height: 36)
            }
            .accessibilityLabel(Text("규칙"))
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 4)
    }

    private var title: LocalizedStringKey { model.isRace ? "순위전" : "연습" }

    // MARK: - 정답자 현황

    private var scoreboard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("정답자")
                    .font(.system(.caption, weight: .bold))
                HStack(spacing: 3) {
                    ForEach(0..<Race.winners, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(i < model.correctCount ? Theme.ink : Theme.hairline)
                            .frame(height: 10)
                    }
                }
                .accessibilityHidden(true)
                Text(verbatim: "\(model.correctCount)/\(Race.winners)")
                    .font(.system(.caption, design: .rounded).monospacedDigit().weight(.bold))
                    .accessibilityIdentifier("correctCount")
            }
            Text(dealerLine)
                .font(.caption)
                .foregroundStyle(Theme.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityIdentifier("dealer")
        }
        .foregroundStyle(Theme.ink)
    }

    private var dealerLine: LocalizedStringKey {
        if case .countdown = model.phase { return "딜러: 20명이 단말기를 들고 기다립니다" }
        if model.phase == .finished {
            if let rank = model.playerRank { return "딜러: 정답입니다. \(rank)위로 확정되었습니다" }
            return "딜러: 15명이 정답을 맞혀 게임을 종료합니다"
        }
        if let news = model.news {
            return "딜러: 플레이어 \(news.number) 정답 · \(news.rank)위"
        }
        return "딜러: 문제가 공개되었습니다. 아직 정답자가 없습니다"
    }

    // MARK: - 문제

    @ViewBuilder
    private var stage: some View {
        if case .countdown(let seconds) = model.phase {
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
        } else {
            CubeStackView(puzzle: model.puzzle, showHeights: model.phase == .finished)
                .accessibilityElement()
                .accessibilityLabel(Text("큐브 더미"))
                .accessibilityValue(exposesAnswer ? Text(verbatim: "\(model.puzzle.count)") : Text(verbatim: ""))
                .accessibilityIdentifier("board")
        }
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
                Color.clear.frame(width: 80, height: 1)
            }
            .frame(height: 50)

            keypad
                .disabled(!model.canType)
                .opacity(model.canType ? 1 : 0.35)
        }
    }

    private var keypad: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(1...9, id: \.self) { digit in
                digitKey(digit)
            }
            Button {
                model.deleteLast()
            } label: {
                Image(systemName: "delete.left")
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(KeyStyle())
            .accessibilityLabel(Text("지우기"))
            .accessibilityIdentifier("key-delete")

            digitKey(0)

            Button {
                model.submit()
            } label: {
                Text("제출")
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(KeyStyle(filled: true))
            .disabled(model.entry.isEmpty)
            .accessibilityIdentifier("key-submit")
        }
    }

    private func digitKey(_ digit: Int) -> some View {
        Button {
            model.type(digit)
        } label: {
            Text(verbatim: "\(digit)")
                .frame(maxWidth: .infinity, minHeight: 28)
        }
        .buttonStyle(KeyStyle())
        .accessibilityIdentifier("key-\(digit)")
    }

    // MARK: - 결과

    private var headline: LocalizedStringKey {
        if !model.isRace { return "정답!" }
        if let rank = model.playerRank { return "\(rank)위" }
        return "순위 밖"
    }

    private var detail: LocalizedStringKey {
        let answer = model.puzzle.count
        guard let time = model.playerTime else {
            return "15명이 먼저 맞혔습니다 · 정답은 \(answer)개"
        }
        let seconds = time.secondsText
        return "\(seconds)초 · 오답 \(model.wrongCount)번 · 정답은 \(answer)개"
    }

    private var result: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(headline)
                    .font(.system(size: 40, weight: .black, design: .serif))
                    .foregroundStyle(model.playerTime == nil ? Theme.ink : Theme.accent)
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

            if model.isRace {
                standings
            }

            HStack(spacing: 10) {
                Button("홈으로") { dismiss() }
                    .buttonStyle(InkButtonStyle())
                Button("한 판 더") { model.restart() }
                    .buttonStyle(InkButtonStyle(filled: true))
                    .accessibilityIdentifier("again")
            }
        }
    }

    private var standings: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(model.standings, id: \.rank) { row in
                        HStack {
                            Text("\(row.rank)위")
                                .font(.system(.footnote, design: .rounded).monospacedDigit().weight(.bold))
                                .frame(width: 44, alignment: .leading)
                            if let racer = row.racer {
                                Text("플레이어 \(racer.number)")
                                    .font(.footnote)
                            } else {
                                Text("나")
                                    .font(.system(.footnote, weight: .heavy))
                            }
                            Spacer()
                            Text(verbatim: row.time.secondsText)
                                .font(.system(.footnote, design: .rounded).monospacedDigit())
                        }
                        .foregroundStyle(row.isPlayer ? Theme.accent : Theme.ink)
                        .padding(.vertical, 5)
                        .padding(.horizontal, 10)
                        .background(row.isPlayer ? Theme.accent.opacity(0.1) : .clear)
                        .id(row.rank)
                    }
                }
            }
            .frame(height: 132)
            .background(RoundedRectangle(cornerRadius: 3).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Theme.hairline, lineWidth: 1))
            .onAppear {
                if let rank = model.playerRank { proxy.scrollTo(rank, anchor: .center) }
            }
        }
    }
}

/// 숫자판의 키
private struct KeyStyle: ButtonStyle {
    var filled = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.title3, design: .rounded).weight(.bold))
            .padding(.vertical, 8)
            .foregroundStyle(filled ? Theme.paper : Theme.ink)
            .background(
                RoundedRectangle(cornerRadius: 3)
                    .fill(filled ? Theme.ink : Theme.card)
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Theme.ink, lineWidth: filled ? 0 : 1))
            )
            .opacity(!isEnabled && filled ? 0.3 : (configuration.isPressed ? 0.55 : 1))
            .contentShape(Rectangle())
    }
}
