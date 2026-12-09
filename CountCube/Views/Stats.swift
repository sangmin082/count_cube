import Foundation

/// 기록 — 난이도별로 UserDefaults에 저장
enum Stats {
    struct RaceRecord: Equatable {
        /// 한 판 수
        var plays = 0
        /// 가장 좋았던 순위. 0이면 순위 안에 든 적이 없다
        var best = 0
        /// 1위를 한 횟수
        var firsts = 0
    }

    private static func key(_ level: Level, _ kind: String) -> String {
        "stats.\(level.rawValue).\(kind)"
    }

    static func race(for level: Level) -> RaceRecord {
        let defaults = UserDefaults.standard
        return RaceRecord(
            plays: defaults.integer(forKey: key(level, "plays")),
            best: defaults.integer(forKey: key(level, "best")),
            firsts: defaults.integer(forKey: key(level, "firsts"))
        )
    }

    /// 순위전 한 판의 결과. rank가 nil이면 순위 밖.
    static func addRace(rank: Int?, level: Level) {
        let defaults = UserDefaults.standard
        var record = race(for: level)
        record.plays += 1
        if let rank {
            if record.best == 0 || rank < record.best { record.best = rank }
            if rank == 1 { record.firsts += 1 }
        }
        defaults.set(record.plays, forKey: key(level, "plays"))
        defaults.set(record.best, forKey: key(level, "best"))
        defaults.set(record.firsts, forKey: key(level, "firsts"))
    }

    /// 연습 최고 기록(초). 없으면 nil.
    static func practiceBest(for level: Level) -> Double? {
        let value = UserDefaults.standard.double(forKey: key(level, "practice"))
        return value > 0 ? value : nil
    }

    /// 새 기록이면 true
    @discardableResult
    static func addPractice(time: Double, level: Level) -> Bool {
        if let best = practiceBest(for: level), best <= time { return false }
        UserDefaults.standard.set(time, forKey: key(level, "practice"))
        return true
    }
}
