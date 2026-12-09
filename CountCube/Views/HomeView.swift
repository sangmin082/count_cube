import SwiftUI

struct HomeView: View {
    @AppStorage("level") private var level: Level = .normal
    @State private var showRules = false
    /// 게임에서 돌아오면 기록을 다시 읽는다
    @State private var statsTick = 0

    /// 워드마크 옆 미니 그림
    private static let emblem = Puzzle(rows: [[3, 2, 1], [2, 2, 0], [1, 0, 0]])

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.paper.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 0) {
                    wordmark
                        .padding(.top, 40)

                    Spacer()

                    menu

                    Spacer()

                    Text("오답은 20초 잠금 · 먼저 맞힌 순서대로 순위 · 15명이 맞히면 종료")
                        .font(.caption)
                        .foregroundStyle(Theme.inkSoft)
                        .padding(.bottom, 20)
                }
                .padding(.horizontal, 28)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showRules) { RulesView() }
            .onAppear { statsTick += 1 }
        }
        .tint(Theme.ink)
    }

    // MARK: - 워드마크

    private var wordmark: some View {
        VStack(alignment: .leading, spacing: 14) {
            CubeStackView(puzzle: HomeView.emblem)
                .frame(width: 120, height: 110)
                .accessibilityHidden(true)

            Text("큐브 세기")
                .font(.system(size: 44, weight: .black, design: .serif))
                .foregroundStyle(Theme.ink)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text("보이지 않는 큐브까지, 누구보다 먼저")
                .font(.system(.body, design: .serif))
                .italic()
                .foregroundStyle(Theme.inkSoft)
        }
    }

    // MARK: - 메뉴

    private var menu: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                showRules = true
            } label: {
                rowLabel(title: "규칙 보기", detail: "다섯 줄로 끝나는 규칙")
            }
            NavigationLink {
                GameScreen(mode: .race, level: level)
            } label: {
                rowLabel(title: "순위전", detail: "20명이 한 문제를 두고 겨루기")
            }
            .accessibilityIdentifier("race")

            HStack(spacing: 20) {
                ForEach(Level.allCases, id: \.self) { item in
                    let isSelected = level == item
                    Button {
                        level = item
                        Haptics.tap()
                    } label: {
                        Text(item.label)
                            .font(.system(.subheadline, weight: isSelected ? .bold : .regular))
                            .foregroundStyle(isSelected ? Theme.accent : Theme.inkSoft)
                            .overlay(alignment: .bottom) {
                                if isSelected {
                                    Rectangle().fill(Theme.accent).frame(height: 2).offset(y: 4)
                                }
                            }
                    }
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier("level-\(item.rawValue)")
                }
                Spacer()
                record
            }
            .padding(.top, 2)
            .padding(.bottom, 18)

            NavigationLink {
                GameScreen(mode: .practice, level: level)
            } label: {
                rowLabel(title: "연습", detail: practiceDetail)
            }
            .accessibilityIdentifier("practice")
            Rectangle().fill(Theme.hairline).frame(height: 1)
        }
    }

    private var record: some View {
        let stats = Stats.race(for: level)
        return Group {
            if stats.plays == 0 {
                Text("기록 없음")
            } else if stats.best == 0 {
                Text("\(stats.plays)판 · 순위 밖")
            } else {
                Text("\(stats.plays)판 · 최고 \(stats.best)위 · 1위 \(stats.firsts)번")
            }
        }
        .font(.caption.monospacedDigit())
        .foregroundStyle(Theme.inkSoft)
        .id(statsTick)
        .accessibilityIdentifier("record")
    }

    private var practiceDetail: LocalizedStringKey {
        // statsTick을 읽어 두어 게임에서 돌아오면 다시 계산한다
        _ = statsTick
        if let best = Stats.practiceBest(for: level) {
            let seconds = best.secondsText
            return "최고 기록 \(seconds)초"
        }
        return "혼자서 시간 재기"
    }

    private func rowLabel(title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(Theme.hairline).frame(height: 1)
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Theme.inkSoft)
                    .multilineTextAlignment(.trailing)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.inkSoft)
            }
            .padding(.vertical, 16)
            .contentShape(Rectangle())
        }
    }
}
