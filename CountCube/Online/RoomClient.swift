import Foundation

/// 함께 하기 클라이언트.
/// 릴레이 서버와 WebSocket(JSON)으로 통신한다. 방을 만들면 6자리 방코드를 받고,
/// 상대가 코드로 입장하면 시작한다. 서버는 내용을 해석하지 않고 상대에게 그대로 전달만 한다.
///
/// 문제는 방장이 내서 보낸다. 두 사람은 각자 문제가 공개된 때부터 시간을 재고,
/// 정답을 맞히면 걸린 시간을 보낸다. 더 빨리 맞힌 쪽이 이긴다.
@MainActor
final class RoomClient: ObservableObject {
    enum ConnectionState: Equatable {
        case idle
        case connecting
        /// 방 생성 완료 — 상대 입장 대기 중
        case waitingForOpponent(code: String)
        /// 두 사람이 모였다. 방을 만든 쪽이 방장
        case matched(isHost: Bool)
        case opponentLeft
        case failed(Failure)
    }

    enum Failure: Equatable {
        case cannotConnect
        case disconnected
        case roomNotFound
        case roomFull
        case server(String)
    }

    /// 상대가 보낸 메시지
    enum RemoteEvent: Equatable {
        /// 방장이 낸 문제와 규칙
        case start(puzzle: Puzzle, level: Level)
        /// 상대가 정답을 맞혔다: 걸린 시간(초)
        case done(Double)
        /// 상대가 오답을 냈다: 지금까지의 오답 수
        case wrong(Int)
        case rematch
    }

    @Published private(set) var state: ConnectionState = .idle
    /// 상대의 메시지가 도착하면 호출된다. 받을 곳이 정해지기 전에 온 메시지는 모아 두었다가 넘긴다.
    var onRemoteEvent: ((RemoteEvent) -> Void)? {
        didSet {
            guard let onRemoteEvent else { return }
            let waiting = pending
            pending = []
            waiting.forEach(onRemoteEvent)
        }
    }
    /// 상대가 방을 나가거나 연결이 끊기면 호출된다
    var onOpponentLeft: (() -> Void)?

    private let serverURL: URL
    private var task: URLSessionWebSocketTask?
    private var pending: [RemoteEvent] = []

    init(serverURL: URL = OnlineConfig.serverURL) {
        self.serverURL = serverURL
    }

    // MARK: 서버 프로토콜 메시지

    private struct Start: Codable {
        var level: String
        var size: Int
        var heights: [Int]
        /// 예전 버전이 꼭 받아야 하는 값(오답 잠금). 지금은 쓰지 않고 늘 false를 보낸다
        var lock: Bool? = false
    }

    /// 서버가 해석하지 않고 상대에게 그대로 전달하는 내용
    private struct Payload: Codable {
        var start: Start?
        var done: Double?
        var wrong: Int?
        var rematch: Bool?
    }

    private struct ServerMessage: Decodable {
        let type: String
        let code: String?
        let player: Int?
        let move: Payload?
        let message: String?
        let reason: String?
    }

    private struct ClientMessage: Encodable {
        let type: String
        var game: String? = nil
        var code: String? = nil
        var move: Payload? = nil
    }

    // MARK: 연결

    func createRoom() {
        connect { [weak self] in
            await self?.send(ClientMessage(type: "create", game: OnlineConfig.gameID))
        }
    }

    func joinRoom(code: String) {
        let normalized = code.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
        connect { [weak self] in
            await self?.send(ClientMessage(type: "join", game: OnlineConfig.gameID, code: normalized))
        }
    }

    func sendStart(puzzle: Puzzle, level: Level) {
        sendMove(Payload(start: Start(level: level.rawValue, size: puzzle.size, heights: puzzle.heights)))
    }
    func sendDone(time: Double) { sendMove(Payload(done: time)) }
    func sendWrong(count: Int) { sendMove(Payload(wrong: count)) }
    func sendRematch() { sendMove(Payload(rematch: true)) }

    private func sendMove(_ payload: Payload) {
        Task { await send(ClientMessage(type: "move", move: payload)) }
    }

    func close() {
        task?.cancel(with: .goingAway, reason: nil)
        task = nil
        isHost = false
        pending = []
        state = .idle
    }

    private var isHost = false

    private func connect(then onOpen: @escaping () async -> Void) {
        close()
        state = .connecting
        let task = URLSession.shared.webSocketTask(with: serverURL)
        self.task = task
        task.resume()
        Task {
            await onOpen()
            await receiveLoop(task)
        }
    }

    // MARK: 수신

    private func receiveLoop(_ task: URLSessionWebSocketTask) async {
        while self.task === task {
            do {
                let message = try await task.receive()
                let data: Data
                switch message {
                case .string(let text): data = Data(text.utf8)
                case .data(let bytes): data = bytes
                @unknown default: continue
                }
                guard let decoded = try? JSONDecoder().decode(ServerMessage.self, from: data) else { continue }
                handle(decoded)
            } catch {
                guard self.task === task else { return }
                switch state {
                case .matched:
                    state = .opponentLeft
                    onOpponentLeft?()
                case .waitingForOpponent:
                    state = .failed(.disconnected)
                case .connecting:
                    state = .failed(.cannotConnect)
                default:
                    break
                }
                self.task = nil
                return
            }
        }
    }

    private func handle(_ msg: ServerMessage) {
        switch msg.type {
        case "room":
            isHost = true
            if let code = msg.code { state = .waitingForOpponent(code: code) }
        case "joined":
            isHost = false
        case "start":
            state = .matched(isHost: isHost)
        case "move":
            guard let move = msg.move, let event = event(from: move) else { return }
            if let onRemoteEvent {
                onRemoteEvent(event)
            } else {
                pending.append(event)
            }
        case "left":
            state = .opponentLeft
            onOpponentLeft?()
        case "error":
            switch msg.reason {
            case "room_not_found": state = .failed(.roomNotFound)
            case "room_full": state = .failed(.roomFull)
            default: state = .failed(.server(msg.message ?? msg.reason ?? ""))
            }
        default:
            break
        }
    }

    private func event(from move: Payload) -> RemoteEvent? {
        if let start = move.start {
            guard let level = Level(rawValue: start.level),
                  let puzzle = Puzzle(receivedSize: start.size, heights: start.heights)
            else { return nil }
            return .start(puzzle: puzzle, level: level)
        }
        if let done = move.done, done.isFinite, done >= 0 { return .done(done) }
        if let wrong = move.wrong, wrong > 0 { return .wrong(wrong) }
        if move.rematch == true { return .rematch }
        return nil
    }

    private func send(_ message: ClientMessage) async {
        guard let task else { return }
        do {
            let data = try JSONEncoder().encode(message)
            try await task.send(.string(String(decoding: data, as: UTF8.self)))
        } catch {
            if self.task === task, case .connecting = state { state = .failed(.cannotConnect) }
        }
    }
}
