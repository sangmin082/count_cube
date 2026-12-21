import SwiftUI

/// 탐험 진행(스테이지마다 받은 별)을 기기에 저장한다
@MainActor
final class StageStore: ObservableObject {
    static let shared = StageStore()

    private static let key = "stage.stars"

    @Published private(set) var progress: StageProgress

    private init() {
        let saved = UserDefaults.standard.array(forKey: StageStore.key) as? [Int] ?? []
        progress = StageProgress(stars: saved)
        // UI 테스트: -stagesCleared N 이면 앞의 N개를 별 셋으로 깬 상태에서 시작한다
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-stagesCleared"), i + 1 < args.count, let n = Int(args[i + 1]) {
            progress = StageProgress(stars: [Int](repeating: 3, count: n))
            save()
        } else if args.contains("-uiTest") {
            progress = StageProgress()
        }
    }

    /// 더 좋은 기록이면 저장하고 true
    @discardableResult
    func record(_ number: Int, stars: Int) -> Bool {
        guard progress.record(number, stars: stars) else { return false }
        save()
        return true
    }

    private func save() {
        UserDefaults.standard.set(progress.stars, forKey: StageStore.key)
    }
}

/// 지역마다의 이름과 빛깔, 지도에 흩어 놓을 소품
extension Region {
    var name: LocalizedStringKey {
        switch self {
        case .meadow: "초원 마을"
        case .desert: "모래 사막"
        case .mushroom: "버섯 숲"
        case .lake: "호숫가"
        case .snow: "얼음 산"
        case .crystal: "수정 동굴"
        case .volcano: "용암 화산"
        case .cloud: "구름 섬"
        case .temple: "별빛 신전"
        case .castle: "큐브 성"
        }
    }

    /// 땅 빛깔 (아래, 위)
    var ground: (Color, Color) {
        switch self {
        case .meadow: (Color(red: 0.86, green: 0.93, blue: 0.76), Color(red: 0.80, green: 0.90, blue: 0.70))
        case .desert: (Color(red: 0.97, green: 0.90, blue: 0.72), Color(red: 0.95, green: 0.84, blue: 0.62))
        case .mushroom: (Color(red: 0.78, green: 0.87, blue: 0.74), Color(red: 0.70, green: 0.81, blue: 0.68))
        case .lake: (Color(red: 0.78, green: 0.90, blue: 0.93), Color(red: 0.72, green: 0.86, blue: 0.92))
        case .snow: (Color(red: 0.92, green: 0.95, blue: 0.98), Color(red: 0.86, green: 0.91, blue: 0.97))
        case .crystal: (Color(red: 0.87, green: 0.84, blue: 0.95), Color(red: 0.81, green: 0.77, blue: 0.93))
        case .volcano: (Color(red: 0.95, green: 0.82, blue: 0.76), Color(red: 0.91, green: 0.73, blue: 0.66))
        case .cloud: (Color(red: 0.88, green: 0.93, blue: 1.00), Color(red: 0.95, green: 0.95, blue: 1.00))
        case .temple: (Color(red: 0.84, green: 0.84, blue: 0.94), Color(red: 0.76, green: 0.77, blue: 0.90))
        case .castle: (Color(red: 0.98, green: 0.91, blue: 0.80), Color(red: 0.99, green: 0.86, blue: 0.70))
        }
    }

    /// 이 지역의 큐브 빛깔: 윗면, 왼쪽, 오른쪽
    var cube: (Color, Color, Color) {
        func c(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }
        switch self {
        case .meadow: return (c(0.62, 0.84, 0.45), c(0.42, 0.68, 0.30), c(0.31, 0.53, 0.22))
        case .desert: return (c(0.98, 0.84, 0.52), c(0.90, 0.68, 0.35), c(0.76, 0.53, 0.25))
        case .mushroom: return (c(0.93, 0.45, 0.40), c(0.80, 0.30, 0.27), c(0.64, 0.21, 0.20))
        case .lake: return (c(0.55, 0.80, 0.93), c(0.33, 0.62, 0.82), c(0.24, 0.48, 0.68))
        case .snow: return (c(0.98, 0.99, 1.00), c(0.80, 0.87, 0.95), c(0.65, 0.74, 0.86))
        case .crystal: return (c(0.80, 0.70, 0.98), c(0.62, 0.50, 0.90), c(0.47, 0.36, 0.76))
        case .volcano: return (c(0.98, 0.55, 0.28), c(0.55, 0.30, 0.25), c(0.38, 0.20, 0.18))
        case .cloud: return (c(1.00, 1.00, 1.00), c(0.88, 0.91, 0.98), c(0.76, 0.81, 0.93))
        case .temple: return (c(0.99, 0.90, 0.50), c(0.55, 0.55, 0.78), c(0.40, 0.40, 0.64))
        case .castle: return (c(0.98, 0.83, 0.48), c(0.93, 0.59, 0.26), c(0.74, 0.39, 0.18))
        }
    }

    /// 지도 가장자리에 흩어 놓는 그림(SF Symbols)
    var props: [String] {
        switch self {
        case .meadow: ["tree.fill", "leaf.fill", "house.fill", "sun.max.fill"]
        case .desert: ["sun.max.fill", "triangle.fill", "tortoise.fill", "wind"]
        case .mushroom: ["tree.fill", "camera.macro", "leaf.fill", "ladybug.fill"]
        case .lake: ["drop.fill", "fish.fill", "sailboat.fill", "water.waves"]
        case .snow: ["snowflake", "mountain.2.fill", "snowflake", "cloud.snow.fill"]
        case .crystal: ["sparkles", "diamond.fill", "sparkle", "rhombus.fill"]
        case .volcano: ["flame.fill", "mountain.2.fill", "smoke.fill", "flame.fill"]
        case .cloud: ["cloud.fill", "bird.fill", "cloud.fill", "wind"]
        case .temple: ["star.fill", "moon.stars.fill", "building.columns.fill", "sparkles"]
        case .castle: ["crown.fill", "flag.fill", "star.fill", "building.columns.fill"]
        }
    }

    /// 소품 빛깔
    var propColor: Color {
        switch self {
        case .meadow: Color(red: 0.30, green: 0.55, blue: 0.25)
        case .desert: Color(red: 0.80, green: 0.55, blue: 0.20)
        case .mushroom: Color(red: 0.62, green: 0.25, blue: 0.22)
        case .lake: Color(red: 0.20, green: 0.48, blue: 0.70)
        case .snow: Color(red: 0.45, green: 0.58, blue: 0.75)
        case .crystal: Color(red: 0.50, green: 0.36, blue: 0.80)
        case .volcano: Color(red: 0.80, green: 0.32, blue: 0.18)
        case .cloud: Color(red: 0.50, green: 0.60, blue: 0.85)
        case .temple: Color(red: 0.42, green: 0.40, blue: 0.70)
        case .castle: Color(red: 0.78, green: 0.45, blue: 0.15)
        }
    }
}

extension Stage {
    var regionName: LocalizedStringKey { region.name }
}
