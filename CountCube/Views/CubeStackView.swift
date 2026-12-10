import SwiftUI

/// 큐브 더미의 등각 투영 그림. 보는 사람은 오른쪽 앞 위에 있어 윗면·왼쪽 면·오른쪽 면이 보인다.
struct CubeStackView: View {
    let puzzle: Puzzle
    /// 풀이: 칸마다 윗면에 높이를 적는다
    var showHeights = false
    /// 힌트: 이 칸들(heights의 인덱스)에만 높이를 적는다
    var hintCells: Set<Int> = []

    var body: some View {
        Canvas { context, size in
            let n = puzzle.size
            let cos30 = 0.8660254
            // 한 변이 1인 큐브 기준의 화면 좌표
            func unit(_ x: Double, _ y: Double, _ z: Double) -> CGPoint {
                CGPoint(x: (x - y) * cos30, y: (x + y) * 0.5 - z)
            }

            // 그림이 차지하는 범위를 구해 가운데에 맞춘다
            var top = 0.0
            for y in 0..<n {
                for x in 0..<n {
                    top = min(top, unit(Double(x), Double(y), Double(puzzle.height(x, y))).y)
                }
            }
            let width = 2 * Double(n) * cos30, height = Double(n) - top
            let u = min(size.width / width, size.height / height) * 0.94
            let origin = CGPoint(x: size.width / 2, y: (size.height - height * u) / 2 - top * u)
            func point(_ x: Double, _ y: Double, _ z: Double) -> CGPoint {
                let p = unit(x, y, z)
                return CGPoint(x: origin.x + p.x * u, y: origin.y + p.y * u)
            }
            func quad(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint) -> Path {
                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                path.addLine(to: c)
                path.addLine(to: d)
                path.closeSubpath()
                return path
            }
            let line = StrokeStyle(lineWidth: max(1, u * 0.035), lineJoin: .round)

            // 바닥판과 칸 금
            let N = Double(n)
            context.fill(quad(point(0, 0, 0), point(N, 0, 0), point(N, N, 0), point(0, N, 0)), with: .color(Theme.floor))
            var grid = Path()
            for i in 0...n {
                let k = Double(i)
                grid.move(to: point(k, 0, 0))
                grid.addLine(to: point(k, N, 0))
                grid.move(to: point(0, k, 0))
                grid.addLine(to: point(N, k, 0))
            }
            context.stroke(grid, with: .color(Theme.hairline), lineWidth: 1)

            // 먼 칸부터, 아래층부터 그린다. 이웃에 가려지는 면은 건너뛴다.
            for depth in 0...(2 * (n - 1)) {
                for x in 0..<n {
                    let y = depth - x
                    guard y >= 0, y < n else { continue }
                    let h = puzzle.height(x, y)
                    guard h > 0 else { continue }
                    let fx = Double(x), fy = Double(y)
                    for level in 0..<h {
                        let z = Double(level)
                        if puzzle.height(x, y + 1) <= level {
                            let face = quad(point(fx, fy + 1, z), point(fx + 1, fy + 1, z),
                                            point(fx + 1, fy + 1, z + 1), point(fx, fy + 1, z + 1))
                            context.fill(face, with: .color(Theme.cubeLeft))
                            context.stroke(face, with: .color(Theme.ink), style: line)
                        }
                        if puzzle.height(x + 1, y) <= level {
                            let face = quad(point(fx + 1, fy, z), point(fx + 1, fy + 1, z),
                                            point(fx + 1, fy + 1, z + 1), point(fx + 1, fy, z + 1))
                            context.fill(face, with: .color(Theme.cubeRight))
                            context.stroke(face, with: .color(Theme.ink), style: line)
                        }
                    }
                    let z = Double(h)
                    let face = quad(point(fx, fy, z), point(fx + 1, fy, z), point(fx + 1, fy + 1, z), point(fx, fy + 1, z))
                    context.fill(face, with: .color(Theme.cubeTop))
                    context.stroke(face, with: .color(Theme.ink), style: line)
                    if showHeights || hintCells.contains(y * n + x) {
                        context.draw(
                            Text(verbatim: "\(h)")
                                .font(.system(size: u * 0.44, weight: .heavy, design: .rounded))
                                .foregroundColor(Theme.ink),
                            at: point(fx + 0.5, fy + 0.5, z)
                        )
                    }
                }
            }
        }
    }
}
