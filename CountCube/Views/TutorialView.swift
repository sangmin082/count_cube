import SwiftUI

/// 튜토리얼 네 장: 가려진 큐브 → 높이 읽기 → 직접 세어 보기 → 게임 방법
struct TutorialView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    // 직접 세어 보기
    @State private var entry = ""
    @State private var solved = false
    @State private var missed = false

    private static let pageCount = 4
    private static let hidden = Puzzle(rows: [[2, 1], [1, 0]])
    private static let heights = Puzzle(rows: [[3, 2, 1], [2, 1, 1], [1, 1, 0]])
    private static let practice = Puzzle(rows: [[3, 2, 2], [3, 1, 0], [1, 1, 0]])

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack(spacing: 6) {
                    ForEach(0..<TutorialView.pageCount, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(i <= page ? Theme.ink : Theme.hairline)
                            .frame(height: 3)
                    }
                }
                .accessibilityHidden(true)

                Group {
                    switch page {
                    case 0: lesson(
                        title: "가려진 큐브도 셉니다",
                        puzzle: TutorialView.hidden, showHeights: false,
                        body: "눈에 보이는 큐브는 3개지만 정답은 4개입니다. 2층으로 쌓인 칸의 아래층 큐브가 앞의 큐브들에 가려져 있기 때문입니다.")
                    case 1: lesson(
                        title: "칸마다 높이를 읽으세요",
                        puzzle: TutorialView.heights, showHeights: true,
                        body: "큐브는 바닥이나 다른 큐브 위에만 놓입니다. 떠 있는 큐브도, 속이 빈 곳도 없습니다. 그래서 윗면이 보이는 칸의 높이만 더하면 됩니다. 3+2+1+2+1+1+1+1 = 12개")
                    case 2: tryIt
                    default: howToPlay
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)

                HStack(spacing: 10) {
                    if page > 0 {
                        Button("이전") { page -= 1 }
                            .buttonStyle(InkButtonStyle())
                    }
                    if page < TutorialView.pageCount - 1 {
                        Button("다음") { page += 1 }
                            .buttonStyle(InkButtonStyle(filled: true))
                            .accessibilityIdentifier("tutorial-next")
                    } else {
                        Button("시작하기") { dismiss() }
                            .buttonStyle(InkButtonStyle(filled: true))
                            .accessibilityIdentifier("tutorial-done")
                    }
                }
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle(Text("튜토리얼"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .tint(Theme.ink)
    }

    private func heading(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.system(size: 26, weight: .black, design: .serif))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("tutorial-title")
    }

    private func paragraph(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Theme.inkSoft)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func lesson(title: LocalizedStringKey, puzzle: Puzzle, showHeights: Bool,
                        body: LocalizedStringKey) -> some View {
        VStack(spacing: 14) {
            heading(title)
            CubeStackView(puzzle: puzzle, showHeights: showHeights)
                .frame(maxWidth: .infinity, maxHeight: 300)
                .accessibilityHidden(true)
            paragraph(body)
        }
    }

    // MARK: - 직접 세어 보기

    private var tryMessage: LocalizedStringKey {
        if solved { return "정답! 13개입니다. 뒤쪽의 3층짜리 두 칸에 가려진 큐브가 있었습니다." }
        if missed { return "다시 세어 보세요. 칸마다 높이를 적어 두었습니다." }
        return "모두 몇 개일까요? 아래 숫자판으로 답을 넣어 보세요."
    }

    private var tryIt: some View {
        VStack(spacing: 10) {
            heading("직접 세어 보세요")
            CubeStackView(puzzle: TutorialView.practice, showHeights: solved || missed)
                .frame(maxWidth: .infinity, maxHeight: 220)
                .accessibilityHidden(true)
            Text(tryMessage)
                .font(.system(.subheadline, weight: solved || missed ? .bold : .regular))
                .foregroundStyle(solved || missed ? Theme.accent : Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("tutorial-message")
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: entry.isEmpty ? "?" : entry)
                    .font(.system(size: 32, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(entry.isEmpty ? Theme.hairline : Theme.ink)
                Text("개")
                    .font(.system(.body, design: .serif))
                    .foregroundStyle(Theme.inkSoft)
            }
            Keypad(
                canSubmit: !entry.isEmpty,
                onDigit: { digit in
                    guard entry.count < 3 else { return }
                    if entry == "0" { entry = "" }
                    entry += String(digit)
                },
                onDelete: { if !entry.isEmpty { entry.removeLast() } },
                onSubmit: {
                    if Int(entry) == TutorialView.practice.count {
                        solved = true
                        Haptics.success()
                    } else {
                        missed = true
                        entry = ""
                        Haptics.failure()
                    }
                }
            )
            .disabled(solved)
            .opacity(solved ? 0.35 : 1)
        }
    }

    // MARK: - 게임 방법

    private let modes: [(title: LocalizedStringKey, body: LocalizedStringKey)] = [
        ("혼자 하기", "카운트다운이 끝나면 문제가 공개되고 시계가 돕니다. 난이도마다 최고 기록이 남습니다."),
        ("함께 하기", "방을 만들어 방코드를 친구에게 보내세요. 두 사람에게 같은 문제가 동시에 공개되고, 먼저 맞힌 사람이 이깁니다."),
        ("오답 잠금", "켜 두면 틀릴 때마다 20초 동안 답을 낼 수 없습니다. 함께 하기에서는 방장의 설정을 따릅니다."),
        ("힌트", "혼자 하기에서 막히면 힌트를 눌러 보세요. 광고를 하나 보면 뒤쪽 절반 칸의 높이를 적어 줍니다. 힌트를 쓴 판은 최고 기록에 들어가지 않습니다."),
        ("풀이", "게임이 끝나면 칸마다 높이가 적힌 풀이가 나옵니다. 어디서 잘못 셌는지 확인해 보세요."),
    ]

    private var howToPlay: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heading("이제 시작입니다")
                ForEach(modes.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(modes[i].title)
                            .font(.system(.headline, design: .serif))
                        paragraph(modes[i].body)
                    }
                }
            }
        }
    }
}
