import SwiftUI

struct HomeView: View {
    @AppStorage("level") private var level: Level = .normal
    @AppStorage("locksOnWrong") private var locksOnWrong = false
    @AppStorage("tutorialSeen") private var tutorialSeen = false
    @State private var showTutorial = false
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

                    Text("먼저 맞힌 사람이 이깁니다 · 함께 하기는 방장의 난이도와 오답 잠금을 따릅니다")
                        .font(.caption)
                        .foregroundStyle(Theme.inkSoft)
                        .padding(.bottom, 20)
                }
                .padding(.horizontal, 28)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showTutorial) { TutorialView() }
            .onAppear {
                statsTick += 1
                // 처음 켰을 때는 튜토리얼부터 (UI 테스트에서는 건너뛴다)
                if !tutorialSeen, !ProcessInfo.processInfo.arguments.contains("-uiTest") {
                    tutorialSeen = true
                    showTutorial = true
                }
            }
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
                showTutorial = true
            } label: {
                rowLabel(title: "튜토리얼", detail: "세는 법을 네 장으로")
            }
            .accessibilityIdentifier("tutorial")
            NavigationLink {
                GameScreen(level: level, locksOnWrong: locksOnWrong)
            } label: {
                rowLabel(title: "혼자 하기", detail: soloDetail)
            }
            .accessibilityIdentifier("solo")
            NavigationLink {
                OnlineScreen(level: level, locksOnWrong: locksOnWrong)
            } label: {
                rowLabel(title: "함께 하기", detail: "방코드로 친구와 대결")
            }
            .accessibilityIdentifier("online")
            Rectangle().fill(Theme.hairline).frame(height: 1)

            HStack(spacing: 20) {
                ForEach(Level.allCases, id: \.self) { item in
                    option(item.label, isSelected: level == item) { level = item }
                        .accessibilityIdentifier("level-\(item.rawValue)")
                }
                Spacer()
                option("오답 잠금 20초", isSelected: locksOnWrong) { locksOnWrong.toggle() }
                    .accessibilityIdentifier("lockToggle")
            }
            .padding(.top, 14)
        }
    }

    private func option(_ label: LocalizedStringKey, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            Haptics.tap()
        } label: {
            Text(label)
                .font(.system(.subheadline, weight: isSelected ? .bold : .regular))
                .foregroundStyle(isSelected ? Theme.accent : Theme.inkSoft)
                .overlay(alignment: .bottom) {
                    if isSelected {
                        Rectangle().fill(Theme.accent).frame(height: 2).offset(y: 4)
                    }
                }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var soloDetail: LocalizedStringKey {
        // statsTick을 읽어 두어 게임에서 돌아오면 다시 계산한다
        _ = statsTick
        if let best = Stats.soloBest(for: level) {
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
