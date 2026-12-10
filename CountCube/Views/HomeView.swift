import SwiftUI

struct HomeView: View {
    @AppStorage("level") private var level: Level = .normal
    @AppStorage("locksOnWrong") private var locksOnWrong = false
    @AppStorage("tutorialSeen") private var tutorialSeen = false
    @State private var showTutorial = false
    @ObservedObject private var store = Store.shared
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
                        .padding(.bottom, store.adsRemoved ? 20 : 10)

                    if !store.adsRemoved {
                        purchaseRow
                            .padding(.bottom, 10)
                    }
                }
                .padding(.horizontal, 28)
                .safeAreaInset(edge: .bottom, spacing: 0) { BannerSlot() }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showTutorial) { TutorialView() }
            .alert("결제를 마치지 못했습니다", isPresented: $store.showsFailure) {
                Button("확인", role: .cancel) {}
            } message: {
                Text("잠시 후 다시 시도해 주세요.")
            }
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

    // MARK: - 광고 제거

    private var purchaseLabel: LocalizedStringKey {
        if let price = store.product?.displayPrice { return "광고 제거 \(price)" }
        return "광고 제거"
    }

    private var purchaseRow: some View {
        HStack(spacing: 16) {
            Button {
                Task { await store.purchase() }
            } label: {
                Text(purchaseLabel)
                    .font(.system(.footnote, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 12)
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Theme.ink, lineWidth: 1.2))
            }
            .accessibilityIdentifier("removeAds")
            Button {
                Task { await store.restore() }
            } label: {
                Text("구매 복원")
                    .font(.footnote)
                    .foregroundStyle(Theme.inkSoft)
                    .underline()
            }
            .accessibilityIdentifier("restore")
            if store.isBusy {
                ProgressView().tint(Theme.inkSoft)
            }
            Spacer()
        }
        .disabled(store.isBusy)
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
