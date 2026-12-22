import SwiftUI

/// 앱의 뿌리: 맨 아래 탭 넷 (탐험 지도, 혼자 하기, 함께 하기, 더보기)
struct HomeView: View {
    @AppStorage("tutorialSeen") private var tutorialSeen = false
    @State private var tab = Tab.quest
    @State private var showTutorial = false
    @ObservedObject private var store = Store.shared

    enum Tab: Hashable { case quest, solo, versus, more }

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { StageMapView(showsBack: false) }
                .tabBarStyle()
                .tabItem { Label("탐험", systemImage: "map.fill") }
                .tag(Tab.quest)
            NavigationStack { SoloTab() }
                .tabBarStyle()
                .tabItem { Label("혼자 하기", systemImage: "stopwatch.fill") }
                .tag(Tab.solo)
            NavigationStack { VersusTab() }
                .tabBarStyle()
                .tabItem { Label("함께 하기", systemImage: "person.2.fill") }
                .tag(Tab.versus)
            NavigationStack { MoreTab(showTutorial: $showTutorial) }
                .tabBarStyle()
                .tabItem { Label("더보기", systemImage: "ellipsis.circle.fill") }
                .tag(Tab.more)
        }
        .tint(Theme.accent)
        .sheet(isPresented: $showTutorial) { TutorialView() }
        .alert("결제를 마치지 못했습니다", isPresented: $store.showsFailure) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("잠시 후 다시 시도해 주세요.")
        }
        .onAppear {
            // 처음 켰을 때는 튜토리얼부터 (UI 테스트에서는 건너뛴다)
            if !tutorialSeen, !ProcessInfo.processInfo.arguments.contains("-uiTest") {
                tutorialSeen = true
                showTutorial = true
            }
        }
    }
}

private extension View {
    /// 탭 막대: 종이 바탕
    func tabBarStyle() -> some View {
        toolbarBackground(Theme.paper, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
    }
}

// MARK: - 카드 공통

/// 둥근 카드
struct HomeCard<Content: View>: View {
    var highlight = false
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.white.opacity(0.7)))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .strokeBorder(highlight ? Theme.accent.opacity(0.5) : Theme.hairline, lineWidth: 1))
    }
}

/// 카드 머리: 둥근 그림, 제목, 설명
struct CardTitle: View {
    let symbol: String
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    var chevron = true

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 42, height: 42)
                .background(Circle().fill(Theme.accent.opacity(0.12)))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.ink)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if chevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.inkSoft)
            }
        }
        .contentShape(Rectangle())
    }
}

/// 탭 맨 위의 제목
private struct TabHeader: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    var showsEmblem = false

    /// 워드마크 옆 미니 그림
    private static let emblem = Puzzle(rows: [[3, 2, 1], [2, 2, 0], [1, 0, 0]])

    var body: some View {
        HStack(spacing: 14) {
            if showsEmblem {
                CubeStackView(puzzle: TabHeader.emblem)
                    .frame(width: 64, height: 60)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 30, weight: .black, design: .serif))
                    .foregroundStyle(Theme.ink)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(.footnote, design: .serif))
                    .italic()
                    .foregroundStyle(Theme.inkSoft)
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 8)
    }
}

/// 난이도 칩: 고른 것은 먹색으로 채운다
private struct LevelChips: View {
    @Binding var selection: Level
    let idPrefix: String

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Level.allCases, id: \.self) { item in
                let isSelected = item == selection
                Button {
                    selection = item
                    Haptics.tap()
                } label: {
                    VStack(spacing: 1) {
                        Text(item.label)
                            .font(.system(.subheadline, design: .rounded).weight(isSelected ? .bold : .medium))
                        Text(verbatim: "\(item.gridSize)×\(item.gridSize)")
                            .font(.caption2.monospacedDigit())
                            .opacity(0.7)
                    }
                    .foregroundStyle(isSelected ? Theme.paper : Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(RoundedRectangle(cornerRadius: 11).fill(isSelected ? Theme.ink : Theme.floor))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(idPrefix)-\(item.rawValue)")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

/// 카드 안의 시작 버튼
private struct StartLabel: View {
    let title: LocalizedStringKey

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "play.fill")
            Text(title)
        }
        .font(.system(.body, weight: .bold))
        .foregroundStyle(Theme.paper)
        .padding(.horizontal, 22)
        .padding(.vertical, 12)
        .background(Capsule().fill(Theme.accent))
    }
}

/// 탭 하나의 바탕: 종이, 스크롤, 맨 아래 배너
private struct TabPage<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    content
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { BannerSlot() }
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - 혼자 하기 탭

private struct SoloTab: View {
    @AppStorage("level") private var level: Level = .normal
    /// 게임에서 돌아오면 기록을 다시 읽는다
    @State private var statsTick = 0

    var body: some View {
        TabPage {
            TabHeader(title: "큐브 세기", subtitle: "보이지 않는 큐브까지, 누구보다 먼저", showsEmblem: true)
            HomeCard(highlight: true) {
                VStack(alignment: .leading, spacing: 16) {
                    CardTitle(symbol: "stopwatch", title: "혼자 하기",
                              detail: "문제가 나오면 바로 시계가 돕니다. 틀려도 바로 다시 낼 수 있어요", chevron: false)
                        .accessibilityElement(children: .combine)
                    LevelChips(selection: $level, idPrefix: "level")
                    HStack(alignment: .center) {
                        Text(record)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.inkSoft)
                            .id(statsTick)
                        Spacer()
                        NavigationLink {
                            GameScreen(level: level)
                        } label: {
                            StartLabel(title: "시작")
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("solo")
                    }
                }
            }
            HomeCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("난이도별 최고 기록")
                        .font(.system(size: 17, weight: .bold, design: .serif))
                        .foregroundStyle(Theme.ink)
                    HStack {
                        ForEach(Level.allCases, id: \.self) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.label)
                                    .font(.caption2)
                                    .foregroundStyle(Theme.inkSoft)
                                Text(verbatim: Stats.soloBest(for: item).map { "\($0.secondsText)s" } ?? "–")
                                    .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(Theme.ink)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .id(statsTick)
                }
            }
        }
        .onAppear { statsTick += 1 }
    }

    private var record: LocalizedStringKey {
        _ = statsTick
        if let best = Stats.soloBest(for: level) {
            let seconds = best.secondsText
            return "최고 기록 \(seconds)초"
        }
        return "아직 기록이 없어요"
    }
}

// MARK: - 함께 하기 탭

private struct VersusTab: View {
    @AppStorage("onlineLevel") private var onlineLevel: Level = .normal

    var body: some View {
        TabPage {
            TabHeader(title: "함께 하기", subtitle: "같은 문제, 먼저 맞히는 사람이 승리")
            HomeCard(highlight: true) {
                VStack(alignment: .leading, spacing: 16) {
                    CardTitle(symbol: "person.2", title: "방코드로 대결",
                              detail: "방을 만들어 코드를 보내거나, 받은 코드로 입장하세요", chevron: false)
                        .accessibilityElement(children: .combine)
                    LevelChips(selection: $onlineLevel, idPrefix: "online-level")
                    HStack(alignment: .center) {
                        Text("난이도는 방을 만든 사람 기준")
                            .font(.caption)
                            .foregroundStyle(Theme.inkSoft)
                        Spacer()
                        NavigationLink {
                            OnlineScreen(level: onlineLevel)
                        } label: {
                            StartLabel(title: "대결하기")
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("online")
                    }
                }
            }
            HomeCard {
                VStack(alignment: .leading, spacing: 10) {
                    rule("1.circle.fill", "한 사람이 방을 만들고 코드를 친구에게 보냅니다")
                    rule("2.circle.fill", "친구가 코드를 넣으면 두 사람에게 같은 문제가 동시에 나옵니다")
                    rule("3.circle.fill", "먼저 맞힌 사람이 이깁니다. 틀려도 바로 다시 낼 수 있어요")
                }
            }
        }
    }

    private func rule(_ symbol: String, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.accent)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - 더보기 탭

private struct MoreTab: View {
    @Binding var showTutorial: Bool
    @ObservedObject private var store = Store.shared
    @ObservedObject private var stages = StageStore.shared

    var body: some View {
        TabPage {
            TabHeader(title: "더보기", subtitle: "기록, 도움말, 광고 제거")
            stats
            Button {
                showTutorial = true
            } label: {
                HomeCard {
                    CardTitle(symbol: "book.closed.fill", title: "튜토리얼", detail: "가려진 큐브까지 세는 법을 네 장으로")
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("tutorial")
            if !store.adsRemoved {
                shop
            }
        }
    }

    private var stats: some View {
        HomeCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("기록")
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.ink)
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 14) {
                    GridRow {
                        let cleared = stages.progress.stars.filter { $0 > 0 }.count
                        stat("map.fill", "\(cleared)/\(Stage.count)", "깬 스테이지")
                        stat("star.fill", "\(stages.progress.totalStars)", "별")
                        stat("flag.fill", "\(stages.progress.current)", "지금 스테이지")
                    }
                }
            }
        }
        .accessibilityIdentifier("more-stats")
    }

    private func stat(_ symbol: String, _ value: String, _ label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Image(systemName: symbol)
                .font(.caption)
                .foregroundStyle(Theme.accent)
            Text(verbatim: value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.ink)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Theme.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var purchaseLabel: LocalizedStringKey {
        if let price = store.product?.displayPrice { return "광고 제거 \(price)" }
        return "광고 제거"
    }

    private var shop: some View {
        HomeCard(highlight: true) {
            VStack(alignment: .leading, spacing: 14) {
                CardTitle(symbol: "sparkles", title: "광고 제거",
                          detail: "한 번 구매하면 배너와 전면 광고가 사라지고 힌트를 광고 없이 씁니다", chevron: false)
                Button {
                    Task { await store.purchase() }
                } label: {
                    HStack(spacing: 8) {
                        Text(purchaseLabel)
                        if store.isBusy {
                            ProgressView().tint(Theme.paper)
                        }
                    }
                }
                .buttonStyle(InkButtonStyle(filled: true))
                .disabled(store.isBusy)
                .accessibilityIdentifier("removeAds")
                Button("구매 복원") {
                    Task { await store.restore() }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .disabled(store.isBusy)
                .accessibilityIdentifier("restore")
            }
        }
    }
}
