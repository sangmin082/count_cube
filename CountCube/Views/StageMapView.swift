import SwiftUI

/// 큐브 나라 탐험 지도. 아래에서 출발해 구불구불한 길을 따라 위로 올라간다.
/// 지역마다 땅 빛깔과 소품이 달라지고, 맨 위에 큐브 성이 있다.
struct StageMapView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = StageStore.shared
    /// 탭으로 열 때는 뒤로 가기 대신 빈자리를 둔다
    var showsBack = true

    /// 스테이지 사이의 세로 간격
    static let spacing: CGFloat = 96

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    // 스테이지 한 줄이 스크롤 목록의 한 칸이다. 그래야 지금 스테이지로 정확히 스크롤된다.
                    // Lazy로 두면 아래에서 시작해 위로 끌 때 줄이 그려지지 않고 바탕만 보여서 전부 그린다
                    VStack(spacing: 0) {
                        summit(width: width)
                        ForEach(Array((1...Stage.count).reversed()), id: \.self) { number in
                            StageRow(stage: Stage(number)!, width: width, progress: store.progress)
                                .id(number)
                        }
                        start(width: width)
                    }
                }
                .defaultScrollAnchor(.bottom)
                .onAppear {
                    proxy.scrollTo(store.progress.current, anchor: .center)
                    // 처음 그릴 때 자리가 덜 잡혀 있으면 한 번 더
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        proxy.scrollTo(store.progress.current, anchor: .center)
                    }
                }
                .onChange(of: store.progress.current) { _, current in
                    withAnimation(.easeInOut(duration: 0.6)) { proxy.scrollTo(current, anchor: .center) }
                }
            }
        }
        .ignoresSafeArea(edges: showsBack ? .bottom : [])
        .safeAreaInset(edge: .top, spacing: 0) { header }
        .background(Region.meadow.ground.0.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - 머리글

    private var header: some View {
        HStack {
            if showsBack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(.body, weight: .semibold))
                        .frame(width: 44, height: 36)
                }
                .accessibilityLabel(Text("나가기"))
            } else {
                Color.clear.frame(width: 52, height: 36)
            }
            Spacer()
            VStack(spacing: 0) {
                Text("큐브 나라 탐험")
                    .font(.system(.headline, design: .serif))
                let current = Stage(store.progress.current) ?? Stage(1)!
                HStack(spacing: 4) {
                    Text(current.region.name)
                    Text(verbatim: "·")
                    Text("스테이지 \(current.number)")
                }
                .font(.caption2)
                .foregroundStyle(Theme.inkSoft)
            }
            Spacer()
            HStack(spacing: 3) {
                Image(systemName: "star.fill")
                    .foregroundStyle(Color(red: 0.95, green: 0.70, blue: 0.15))
                Text(verbatim: "\(store.progress.totalStars)")
                    .font(.system(.subheadline, design: .rounded).monospacedDigit().weight(.bold))
            }
            .frame(minWidth: 44)
            .padding(.trailing, 8)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("totalStars")
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 4)
        .padding(.bottom, 6)
        .background(.ultraThinMaterial)
    }

    // MARK: - 출발점과 꼭대기

    private func start(width: CGFloat) -> some View {
        ZStack {
            Region.meadow.ground.0
            VStack(spacing: 4) {
                Image(systemName: "flag.checkered")
                    .font(.title2)
                Text("출발")
                    .font(.system(.footnote, design: .serif).weight(.bold))
            }
            .foregroundStyle(Region.meadow.propColor)
        }
        .frame(width: width, height: 120)
    }

    private func summit(width: CGFloat) -> some View {
        ZStack {
            LinearGradient(colors: [Color(red: 1.0, green: 0.97, blue: 0.88), Region.castle.ground.1],
                           startPoint: .top, endPoint: .bottom)
            VStack(spacing: 6) {
                MiniCube(colors: Region.castle.cube)
                    .frame(width: 70, height: 70)
                Text("모든 스테이지를 지나면 큐브 성의 꼭대기")
                    .font(.system(.footnote, design: .serif).italic())
                    .foregroundStyle(Theme.inkSoft)
            }
            .padding(.top, 40)
        }
        .frame(width: width, height: 220)
    }
}

// MARK: - 지도 한 줄

/// 스테이지 하나가 놓인 지도 한 줄: 땅, 길, 소품, 지역 입구의 팻말
private struct StageRow: View {
    let stage: Stage
    let width: CGFloat
    let progress: StageProgress

    private var region: Region { stage.region }
    private var height: CGFloat { StageMapView.spacing }

    /// 스테이지 자리의 가로 위치
    private func x(_ number: Int) -> CGFloat {
        width / 2 + CGFloat(sin(Double(number - 1) * 0.75)) * width * 0.26
    }

    /// 이 줄 좌표에서 스테이지 자리. 위아래 줄의 스테이지까지 이어지는 길을 그리려고 쓴다
    private func point(_ number: Int) -> CGPoint {
        CGPoint(x: x(number), y: height / 2 - CGFloat(number - stage.number) * height)
    }

    /// 길과 반대편
    private var farSide: CGFloat { x(stage.number) > width / 2 ? -1 : 1 }

    var body: some View {
        ZStack {
            ground
            StageNode(number: stage.number, region: region, progress: progress)
                .frame(width: StageNode.size.width, height: StageNode.size.height)
                .offset(x: x(stage.number) - width / 2)
            if stage.numberInRegion == 1 {
                sign
                    .offset(x: farSide * width * 0.28)
            }
        }
        .frame(width: width, height: height)
    }

    private var sign: some View {
        VStack(spacing: 2) {
            Text(region.name)
                .font(.system(.subheadline, design: .serif).weight(.black))
                .foregroundStyle(Theme.ink)
            HStack(spacing: 2) {
                Image(systemName: "star.fill")
                    .foregroundStyle(Color(red: 0.95, green: 0.70, blue: 0.15))
                Text(verbatim: "\(progress.stars(in: region)) / \(Stage.perRegion * 3)")
                    .monospacedDigit()
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(Theme.inkSoft)
        }
        .fixedSize()
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(Theme.paper)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.ink, lineWidth: 1.2))
                .shadow(color: .black.opacity(0.12), radius: 0, x: 2, y: 2)
        )
        .accessibilityElement(children: .combine)
    }

    private var ground: some View {
        Canvas { context, size in
            // 땅: 지역 아래에서 위로 빛깔이 바뀐다. 이 줄은 그 가운데 한 조각이다
            let (bottom, top) = region.ground
            let k = CGFloat(stage.numberInRegion - 1)
            let regionBottom = height * (k + 1), regionTop = regionBottom - height * CGFloat(Stage.perRegion)
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(colors: [bottom, top]),
                                               startPoint: CGPoint(x: 0, y: regionBottom),
                                               endPoint: CGPoint(x: 0, y: regionTop)))

            // 소품: 길 반대편 가장자리에 (지역 입구에는 팻말이 있다)
            let number = stage.number
            if stage.numberInRegion != 1 {
                let px = width / 2 + farSide * width * (0.30 + 0.08 * CGFloat(number % 3))
                let py = height / 2
                if number % 3 == 0 {
                    drawPile(in: &context, at: CGPoint(x: px, y: py + 2), unit: 13, number: number)
                } else {
                    var image = context.resolve(Image(systemName: region.props[number % region.props.count]))
                    image.shading = .color(region.propColor.opacity(0.55))
                    let side = 22 + CGFloat(number % 4) * 4
                    context.draw(image, in: CGRect(x: px - side / 2, y: py - side / 2, width: side, height: side))
                }
            }

            // 길: 아래 스테이지에서 와서 위 스테이지로 간다. 줄마다 같은 곡선을 그려 이어 붙는다
            var road = Path()
            let numbers = Array(max(1, number - 1)...min(Stage.count, number + 1))
            let points = numbers.map(point)
            road.move(to: points[0])
            for i in 1..<points.count {
                let a = points[i - 1], b = points[i]
                let mid = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                road.addQuadCurve(to: mid, control: CGPoint(x: a.x, y: mid.y))
                road.addQuadCurve(to: b, control: CGPoint(x: b.x, y: mid.y))
            }
            context.stroke(road, with: .color(.white.opacity(0.75)), style: StrokeStyle(lineWidth: 18, lineCap: .round))
            context.stroke(road, with: .color(Theme.ink.opacity(0.22)),
                           style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [6, 9]))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// 지역 빛깔의 작은 큐브 더미
    private func drawPile(in context: inout GraphicsContext, at base: CGPoint, unit u: CGFloat, number: Int) {
        let (topColor, leftColor, rightColor) = region.cube
        let cos30: CGFloat = 0.8660254
        func p(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CGPoint {
            CGPoint(x: base.x + (x - y) * cos30 * u, y: base.y + ((x + y) * 0.5 - z) * u)
        }
        func quad(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint) -> Path {
            var path = Path()
            path.move(to: a); path.addLine(to: b); path.addLine(to: c); path.addLine(to: d); path.closeSubpath()
            return path
        }
        // 2×2 바닥에 높이 [뒤, 오른쪽, 왼쪽, 앞]
        let heights = [[2, 1], [1, 0]].map { row in row.map { $0 + (number % 2) } }
        let line = StrokeStyle(lineWidth: 1, lineJoin: .round)
        for depth in 0...2 {
            for x in 0...1 {
                let y = depth - x
                guard y >= 0, y <= 1 else { continue }
                let h = heights[y][x]
                for z in 0..<h {
                    let fx = CGFloat(x), fy = CGFloat(y), fz = CGFloat(z)
                    let left = quad(p(fx, fy + 1, fz), p(fx + 1, fy + 1, fz), p(fx + 1, fy + 1, fz + 1), p(fx, fy + 1, fz + 1))
                    let right = quad(p(fx + 1, fy, fz), p(fx + 1, fy + 1, fz), p(fx + 1, fy + 1, fz + 1), p(fx + 1, fy, fz + 1))
                    let top = quad(p(fx, fy, fz + 1), p(fx + 1, fy, fz + 1), p(fx + 1, fy + 1, fz + 1), p(fx, fy + 1, fz + 1))
                    context.fill(left, with: .color(leftColor))
                    context.fill(right, with: .color(rightColor))
                    context.fill(top, with: .color(topColor))
                    for face in [left, right, top] {
                        context.stroke(face, with: .color(Theme.ink.opacity(0.6)), style: line)
                    }
                }
            }
        }
    }
}

// MARK: - 스테이지 하나

private struct StageNode: View {
    static let size = CGSize(width: 80, height: 84)

    let number: Int
    let region: Region
    let progress: StageProgress

    private var stars: Int { progress.stars(of: number) }
    private var isUnlocked: Bool { progress.isUnlocked(number) }
    private var isCurrent: Bool { progress.current == number && !progress.isCleared(number) }

    private var stateLabel: LocalizedStringKey {
        if !isUnlocked { return "잠김" }
        if stars > 0 { return "별 \(stars)개" }
        return "도전 가능"
    }

    var body: some View {
        NavigationLink {
            GameScreen(stage: Stage(number)!)
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    if isCurrent { CurrentRing() }
                    MiniCube(colors: isUnlocked ? region.cube : MiniCube.locked)
                        .frame(width: 56, height: 56)
                    if isUnlocked {
                        Text(verbatim: "\(number)")
                            .font(.system(size: number >= 100 ? 15 : 18, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .offset(y: -12)
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.ink.opacity(0.45))
                            .offset(y: -12)
                    }
                }
                .overlay(alignment: .top) {
                    if isCurrent { Explorer().offset(y: -38) }
                }
                StarRow(count: stars, size: 11)
                    .opacity(progress.isCleared(number) ? 1 : 0)
            }
            .frame(width: StageNode.size.width, height: StageNode.size.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityLabel(Text("스테이지 \(number)"))
        .accessibilityValue(Text(stateLabel))
        .accessibilityIdentifier("stage-\(number)")
    }
}

/// 지금 도전할 스테이지를 알리는 맥박
private struct CurrentRing: View {
    @State private var pulse = false

    var body: some View {
        Circle()
            .fill(Color.white.opacity(0.6))
            .frame(width: 70, height: 70)
            .scaleEffect(pulse ? 1.18 : 0.92)
            .opacity(pulse ? 0.35 : 0.9)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { pulse = true }
            }
    }
}

/// 지금 자리에 서 있는 탐험가
private struct Explorer: View {
    @State private var hop = false

    var body: some View {
        Image(systemName: "figure.hiking")
            .font(.system(size: 24, weight: .bold))
            .foregroundStyle(Theme.accent)
            .padding(6)
            .background(Circle().fill(Theme.paper).overlay(Circle().strokeBorder(Theme.accent, lineWidth: 1.5)))
            .offset(y: hop ? -4 : 0)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { hop = true }
            }
            .accessibilityHidden(true)
    }
}

/// 별 셋 가운데 받은 만큼 채운다
struct StarRow: View {
    let count: Int
    var size: CGFloat = 14

    var body: some View {
        HStack(spacing: size * 0.15) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < count ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i < count ? Color(red: 0.95, green: 0.70, blue: 0.15) : Theme.ink.opacity(0.3))
            }
        }
    }
}

/// 등각 큐브 하나 (스테이지 표시)
struct MiniCube: View {
    let colors: (Color, Color, Color)

    static let locked = (Color(white: 0.86), Color(white: 0.72), Color(white: 0.62))

    var body: some View {
        Canvas { context, size in
            let s = min(size.width, size.height)
            let cx = size.width / 2, top = (size.height - s) / 2
            let w = s * 0.45, h = s * 0.26
            // 위 마름모와 두 옆면
            let a = CGPoint(x: cx, y: top + s * 0.06)
            let b = CGPoint(x: cx + w, y: a.y + h)
            let c = CGPoint(x: cx, y: a.y + 2 * h)
            let d = CGPoint(x: cx - w, y: a.y + h)
            let drop = s * 0.42
            func shape(_ points: [CGPoint]) -> Path {
                var path = Path()
                path.addLines(points)
                path.closeSubpath()
                return path
            }
            let topFace = shape([a, b, c, d])
            let leftFace = shape([d, c, CGPoint(x: c.x, y: c.y + drop), CGPoint(x: d.x, y: d.y + drop)])
            let rightFace = shape([c, b, CGPoint(x: b.x, y: b.y + drop), CGPoint(x: c.x, y: c.y + drop)])
            let line = StrokeStyle(lineWidth: max(1.2, s * 0.03), lineJoin: .round)
            context.fill(leftFace, with: .color(colors.1))
            context.fill(rightFace, with: .color(colors.2))
            context.fill(topFace, with: .color(colors.0))
            for face in [leftFace, rightFace, topFace] {
                context.stroke(face, with: .color(Theme.ink), style: line)
            }
        }
    }
}
