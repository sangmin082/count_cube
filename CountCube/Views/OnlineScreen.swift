import SwiftUI

/// 함께 하기 로비 — 방 만들기 / 방코드로 입장, 두 사람이 모이면 게임 화면으로 바뀐다
struct OnlineScreen: View {
    /// 방을 만들 때 쓰는 설정. 입장하는 쪽은 방장의 설정을 따른다
    let level: Level
    let locksOnWrong: Bool

    @StateObject private var client = RoomClient()
    @State private var joinCode = ""
    @State private var gameModel: GameModel?
    @FocusState private var codeFieldFocused: Bool

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()

            if let gameModel {
                GameScreen(model: gameModel)
            } else {
                lobby
                    .toolbarBackground(Theme.paper, for: .navigationBar)
            }
        }
        // 연결이 끊긴 뒤에도 끝난 판을 볼 수 있게, 한번 만든 게임 화면은 그대로 둔다
        .onReceive(client.$state) { newState in
            if case .matched(let isHost) = newState, gameModel == nil {
                gameModel = GameModel(mode: .online(isHost: isHost), level: level,
                                      locksOnWrong: locksOnWrong, client: client)
                Haptics.success()
            }
        }
        .onDisappear {
            client.close()
        }
    }

    // MARK: - 로비

    private var lobby: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                switch client.state {
                case .idle, .failed, .opponentLeft:
                    entryView
                case .connecting:
                    statusView(title: "연결 중…",
                               detail: "서버가 잠들어 있으면 깨우는 데 최대 1분 정도 걸릴 수 있어요.")
                case .waitingForOpponent(let code):
                    waitingView(code: code)
                case .matched:
                    statusView(title: "모였습니다", detail: "게임을 시작합니다.")
                }
            }
            .padding(.horizontal, 28)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var entryView: some View {
        VStack(alignment: .leading, spacing: 22) {
            title("친구와 한 판")

            Text("방을 만들어 코드를 공유하거나, 받은 코드로 입장하세요. 두 사람에게 같은 문제가 동시에 공개되고, 먼저 맞힌 사람이 이깁니다.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            if case .failed(let failure) = client.state {
                Text(failureMessage(failure))
                    .font(.system(.footnote, weight: .semibold))
                    .foregroundStyle(Theme.accent)
            }

            VStack(alignment: .leading, spacing: 8) {
                Button("방 만들기") {
                    codeFieldFocused = false
                    client.createRoom()
                }
                .buttonStyle(InkButtonStyle(filled: true))
                .accessibilityIdentifier("createRoom")
                HStack(spacing: 4) {
                    Text("내가 만드는 방:")
                    Text(level.label)
                    Text(verbatim: "·")
                    Text(lockLabel)
                }
                .font(.caption)
                .foregroundStyle(Theme.inkSoft)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("방코드로 입장")
                    .font(.system(.subheadline, design: .serif, weight: .bold))
                    .foregroundStyle(Theme.ink)
                HStack(spacing: 10) {
                    TextField(text: $joinCode) { Text(verbatim: "ABC123") }
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .focused($codeFieldFocused)
                        .font(.system(.title3, design: .monospaced, weight: .bold))
                        .padding(.vertical, 10)
                        .padding(.horizontal, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 3)
                                .strokeBorder(Theme.ink, lineWidth: 1.5)
                        )
                        .onChange(of: joinCode) { _, newValue in
                            let cleaned = String(newValue.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6))
                            if cleaned != newValue { joinCode = cleaned }
                        }
                        .onSubmit(join)
                        .accessibilityIdentifier("roomCode")

                    Button("입장", action: join)
                        .buttonStyle(InkButtonStyle())
                        .frame(width: 88)
                        .disabled(joinCode.count != 6)
                        .opacity(joinCode.count == 6 ? 1 : 0.4)
                }
            }
            .padding(.top, 6)
        }
    }

    private var lockLabel: LocalizedStringKey { locksOnWrong ? "오답 잠금 20초" : "오답 잠금 없음" }

    private func join() {
        guard joinCode.count == 6 else { return }
        codeFieldFocused = false
        client.joinRoom(code: joinCode)
    }

    private func waitingView(code: String) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            title("방이 열렸습니다")

            Text("친구에게 이 코드를 보내주세요. 입장하는 즉시 게임이 시작됩니다.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            Text(verbatim: code)
                .font(.system(size: 46, weight: .black, design: .monospaced))
                .foregroundStyle(Theme.ink)
                .kerning(6)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(Theme.ink, lineWidth: 1.5)
                )
                .accessibilityIdentifier("createdRoomCode")

            ShareLink(item: String(localized: "큐브 세기에서 한 판 하자! 방코드: \(code)")) {
                Text("코드 공유하기")
                    .font(.system(.body, weight: .semibold))
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(Theme.paper)
                    .background(RoundedRectangle(cornerRadius: 3).fill(Theme.ink))
            }

            HStack(spacing: 8) {
                ProgressView().tint(Theme.inkSoft)
                Text("상대를 기다리는 중…")
                    .font(.footnote)
                    .foregroundStyle(Theme.inkSoft)
            }

            Button("취소") { client.close() }
                .buttonStyle(InkButtonStyle())
        }
    }

    private func statusView(title text: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            title(text)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            ProgressView().tint(Theme.inkSoft)

            Button("취소") { client.close() }
                .buttonStyle(InkButtonStyle())
                .padding(.top, 8)
        }
    }

    private func title(_ text: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(text)
                .font(.system(size: 30, weight: .black, design: .serif))
                .foregroundStyle(Theme.ink)
                .padding(.top, 36)
            Rectangle().fill(Theme.accent).frame(width: 44, height: 3)
        }
    }

    private func failureMessage(_ failure: RoomClient.Failure) -> LocalizedStringKey {
        switch failure {
        case .cannotConnect: "서버에 연결할 수 없습니다. 잠시 후 다시 시도해 주세요."
        case .disconnected: "서버와 연결이 끊어졌습니다."
        case .roomNotFound: "존재하지 않는 방 코드입니다."
        case .roomFull: "방이 가득 찼습니다."
        case .server: "알 수 없는 오류가 발생했습니다."
        }
    }
}
