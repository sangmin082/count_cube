import Foundation

/// 함께 하기 서버 설정
enum OnlineConfig {
    /// 릴레이 서버 — 리버스 체스와 같은 서버를 쓴다. 한 방에 두 명이 들어간다.
    /// (서버 코드: sangmin082/reverse_chess 의 server/)
    static let serverURL = URL(string: "wss://reverse-chess-server.onrender.com")!

    /// 서버에서 이 게임의 방을 구분하는 이름
    static let gameID = "countcube"
}
