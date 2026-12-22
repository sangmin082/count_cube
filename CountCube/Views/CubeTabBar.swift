import SwiftUI

/// 맨 아래 탭 넷
enum HomeTab: Hashable, CaseIterable {
    case quest, solo, versus, more

    var title: LocalizedStringKey {
        switch self {
        case .quest: "탐험"
        case .solo: "혼자 하기"
        case .versus: "함께 하기"
        case .more: "더보기"
        }
    }

    var id: String {
        switch self {
        case .quest: "tab-quest"
        case .solo: "tab-solo"
        case .versus: "tab-versus"
        case .more: "tab-more"
        }
    }
}

/// 직접 그린 탭 막대: 종이 바탕에 먹선, 아이콘은 모두 큐브로 그린다.
/// 고른 탭은 큐브가 주황으로 칠해지고 살짝 떠오르며 바닥에 그림자가 진다.
struct CubeTabBar: View {
    @Binding var selection: HomeTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(HomeTab.allCases, id: \.self) { tab in
                item(tab)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 2)
        .background(alignment: .top) {
            ZStack(alignment: .top) {
                Theme.paper
                // 먹선 두 줄: 굵은 선 아래 가는 선
                VStack(spacing: 2) {
                    Rectangle().fill(Theme.ink).frame(height: 1.5)
                    Rectangle().fill(Theme.hairline).frame(height: 1)
                }
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private func item(_ tab: HomeTab) -> some View {
        let isSelected = tab == selection
        return Button {
            guard !isSelected else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { selection = tab }
            Haptics.tap()
        } label: {
            VStack(spacing: 3) {
                TabIcon(tab: tab, isSelected: isSelected)
                    .frame(width: 34, height: 30)
                    .offset(y: isSelected ? -3 : 0)
                    .background(alignment: .bottom) {
                        // 떠오른 큐브의 그림자
                        Ellipse()
                            .fill(Theme.ink.opacity(isSelected ? 0.16 : 0))
                            .frame(width: 26, height: 5)
                            .offset(y: 3)
                    }
                Text(tab.title)
                    .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? Theme.ink : Theme.inkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Capsule()
                    .fill(isSelected ? Theme.accent : .clear)
                    .frame(width: isSelected ? 16 : 0, height: 3)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(tab.title))
        .accessibilityIdentifier(tab.id)
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
    }
}

/// 탭 아이콘: 등각 큐브 몇 개로 그린다
private struct TabIcon: View {
    let tab: HomeTab
    let isSelected: Bool

    var body: some View {
        Canvas { context, size in
            let palette = isSelected
                ? (Theme.cubeTop, Theme.cubeLeft, Theme.cubeRight, Theme.ink)
                : (Theme.paper, Color(red: 0.89, green: 0.88, blue: 0.84), Color(red: 0.80, green: 0.79, blue: 0.75), Theme.inkSoft)
            let cx = size.width / 2
            switch tab {
            case .quest:
                // 큐브 위에 꽂힌 깃발
                let s: CGFloat = 10
                cube(&context, top: CGPoint(x: cx - 2, y: 9), s: s, palette)
                var pole = Path()
                pole.move(to: CGPoint(x: cx - 2, y: 14))
                pole.addLine(to: CGPoint(x: cx - 2, y: 1))
                context.stroke(pole, with: .color(palette.3), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                var flag = Path()
                flag.move(to: CGPoint(x: cx - 2, y: 1.5))
                flag.addLine(to: CGPoint(x: cx + 10, y: 5))
                flag.addLine(to: CGPoint(x: cx - 2, y: 8.5))
                flag.closeSubpath()
                context.fill(flag, with: .color(isSelected ? Theme.accent : Theme.paper))
                context.stroke(flag, with: .color(palette.3), style: StrokeStyle(lineWidth: 1.3, lineJoin: .round))
            case .solo:
                // 큐브 하나
                cube(&context, top: CGPoint(x: cx, y: 3), s: 12, palette)
            case .versus:
                // 마주 선 큐브 둘
                cube(&context, top: CGPoint(x: cx - 8, y: 8), s: 9, palette)
                cube(&context, top: CGPoint(x: cx + 8, y: 8), s: 9, palette)
            case .more:
                // 셋을 쌓은 더미
                cube(&context, top: CGPoint(x: cx - 7, y: 12), s: 8, palette)
                cube(&context, top: CGPoint(x: cx + 7, y: 12), s: 8, palette)
                cube(&context, top: CGPoint(x: cx, y: 4), s: 8, palette)
            }
        }
        .accessibilityHidden(true)
    }

    /// 윗면 꼭짓점이 `top`인 등각 큐브. s는 모서리 길이
    private func cube(_ context: inout GraphicsContext, top: CGPoint, s: CGFloat,
                      _ palette: (Color, Color, Color, Color)) {
        let dx = s * 0.866, dy = s * 0.5
        let t = top
        let left = CGPoint(x: t.x - dx, y: t.y + dy)
        let right = CGPoint(x: t.x + dx, y: t.y + dy)
        let mid = CGPoint(x: t.x, y: t.y + 2 * dy)
        let bottomLeft = CGPoint(x: left.x, y: left.y + s)
        let bottomRight = CGPoint(x: right.x, y: right.y + s)
        let bottom = CGPoint(x: mid.x, y: mid.y + s)

        func face(_ points: [CGPoint], _ color: Color) {
            var path = Path()
            path.addLines(points)
            path.closeSubpath()
            context.fill(path, with: .color(color))
            context.stroke(path, with: .color(palette.3), style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))
        }
        face([t, right, mid, left], palette.0)
        face([left, mid, bottom, bottomLeft], palette.1)
        face([mid, right, bottomRight, bottom], palette.2)
    }
}

extension View {
    /// 탭의 첫 화면 아래에 직접 그린 탭 막대를 붙이고 시스템 탭 막대는 숨긴다.
    /// 게임 화면처럼 그 위로 쌓이는 화면에는 탭 막대가 따라가지 않는다.
    func cubeTabBar(_ selection: Binding<HomeTab>) -> some View {
        toolbar(.hidden, for: .tabBar)
            .safeAreaInset(edge: .bottom, spacing: 0) { CubeTabBar(selection: selection) }
    }
}
