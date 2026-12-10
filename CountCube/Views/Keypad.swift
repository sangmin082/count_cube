import SwiftUI

/// 답을 넣는 숫자판(단말기)
struct Keypad: View {
    /// 제출할 숫자가 들어 있는가
    let canSubmit: Bool
    let onDigit: (Int) -> Void
    let onDelete: () -> Void
    let onSubmit: () -> Void

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(1...9, id: \.self) { digit in
                digitKey(digit)
            }
            Button(action: onDelete) {
                Image(systemName: "delete.left")
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(KeyStyle())
            .accessibilityLabel(Text("지우기"))
            .accessibilityIdentifier("key-delete")

            digitKey(0)

            Button(action: onSubmit) {
                Text("제출")
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(KeyStyle(filled: true))
            .disabled(!canSubmit)
            .accessibilityIdentifier("key-submit")
        }
    }

    private func digitKey(_ digit: Int) -> some View {
        Button {
            onDigit(digit)
        } label: {
            Text(verbatim: "\(digit)")
                .frame(maxWidth: .infinity, minHeight: 28)
        }
        .buttonStyle(KeyStyle())
        .accessibilityIdentifier("key-\(digit)")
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
