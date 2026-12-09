import SwiftUI

/// 규칙 한 장
struct RulesView: View {
    @Environment(\.dismiss) private var dismiss

    private let rules: [(title: LocalizedStringKey, body: LocalizedStringKey)] = [
        ("문제 공개", "카운트다운이 끝나면 큐브 더미가 공개되고 시계가 돌기 시작합니다."),
        ("큐브 세기", "보이지 않는 큐브까지 모두 셉니다. 큐브는 바닥이나 다른 큐브 위에만 놓입니다. 떠 있는 큐브도, 속이 빈 곳도 없습니다."),
        ("정답 입력", "숫자판으로 큐브의 개수를 입력하고 제출합니다. 맞았는지 틀렸는지는 바로 알려 줍니다."),
        ("오답", "틀리면 20초 동안 답을 낼 수 없습니다."),
        ("순위", "순위전에서는 20명이 같은 문제를 동시에 풉니다. 먼저 맞힌 순서대로 순위가 정해지고, 15명이 맞히면 게임이 끝납니다."),
    ]

    private let tips: [LocalizedStringKey] = [
        "칸마다 높이를 읽어 줄 단위로 더하면 빠뜨리지 않습니다. 윗면이 보이는 칸은 그 아래가 바닥까지 꽉 차 있습니다.",
        "찍지 마세요. 오답 한 번의 20초면 다섯 명쯤이 앞질러 갑니다.",
        "게임이 끝나면 칸마다 높이가 적힌 풀이가 나옵니다. 어디서 잘못 셌는지 확인해 보세요.",
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("쌓여 있는 큐브가 모두 몇 개인지, 누구보다 먼저 맞히는 게임입니다.")
                        .font(.system(.body, design: .serif))
                        .foregroundStyle(Theme.inkSoft)

                    ForEach(rules.indices, id: \.self) { i in
                        HStack(alignment: .firstTextBaseline, spacing: 14) {
                            Text(verbatim: "\(i + 1)")
                                .font(.system(size: 28, weight: .black, design: .serif))
                                .foregroundStyle(Theme.accent)
                                .frame(width: 24, alignment: .leading)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(rules[i].title)
                                    .font(.system(.headline, design: .serif))
                                Text(rules[i].body)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.inkSoft)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    Rectangle().fill(Theme.hairline).frame(height: 1)

                    Text("요령")
                        .font(.system(.headline, design: .serif))
                    ForEach(tips.indices, id: \.self) { i in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(verbatim: "·").fontWeight(.black)
                            Text(tips[i])
                                .font(.subheadline)
                                .foregroundStyle(Theme.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .foregroundStyle(Theme.ink)
                .padding(24)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle(Text("규칙"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .tint(Theme.ink)
    }
}
