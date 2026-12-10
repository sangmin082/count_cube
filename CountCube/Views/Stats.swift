import Foundation

/// 혼자 하기 기록 — 난이도별로 UserDefaults에 저장
enum Stats {
    private static func key(_ level: Level) -> String {
        "stats.\(level.rawValue).practice"
    }

    /// 최고 기록(초). 없으면 nil.
    static func soloBest(for level: Level) -> Double? {
        let value = UserDefaults.standard.double(forKey: key(level))
        return value > 0 ? value : nil
    }

    /// 새 기록이면 true
    @discardableResult
    static func addSolo(time: Double, level: Level) -> Bool {
        if let best = soloBest(for: level), best <= time { return false }
        UserDefaults.standard.set(time, forKey: key(level))
        return true
    }
}
