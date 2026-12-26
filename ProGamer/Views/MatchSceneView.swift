import SwiftUI

/// 중계 화면의 한 순간
struct MatchFrame {
    /// 지금 보여 주는 세트 (0부터)
    let set: Int
    /// 그 세트의 진행도 0...1
    let t: Double
    /// 그 세트를 내가 이기는가
    let won: Bool
    /// 흔들림·깜빡임에 쓰는 흐르는 시간 (초)
    let time: Double
}

extension MatchPlayback {
    func frame(at date: Date) -> MatchFrame {
        let sets = result.sets
        let time = date.timeIntervalSinceReferenceDate
        guard revealed < sets.count else {
            return MatchFrame(set: max(sets.count - 1, 0), t: 1, won: sets.last ?? false, time: time)
        }
        let progress = date.timeIntervalSince(setStartedAt) / setDuration
        return MatchFrame(set: revealed, t: min(max(progress, 0), 1), won: sets[revealed], time: time)
    }
}

/// 경기 중계 화면. 세트 결과는 이미 정해져 있고, 그 결과에 맞는 장면을 종목별로 그려서 재생한다.
/// 좌표는 선수 방과 같은 390×270 기준.
struct MatchSceneView: View {
    let discipline: Discipline
    let playback: MatchPlayback
    let rival: Color

    var body: some View {
        TimelineView(.animation) { timeline in
            let frame = playback.frame(at: timeline.date)
            Canvas { context, size in
                var scaled = context
                let k = size.width / 390
                scaled.scaleBy(x: k, y: k)
                let painter = MatchPainter(context: scaled, frame: frame, mine: Theme.cyan, rival: rival)
                switch discipline {
                case .moba: painter.moba()
                case .rts: painter.rts()
                case .fps: painter.fps()
                case .fighting: painter.fighting()
                }
            }
        }
        .aspectRatio(SceneView.ratio, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

private struct MatchPainter {
    var context: GraphicsContext
    let frame: MatchFrame
    let mine: Color
    let rival: Color

    let ink = Theme.ink
    let floor = Color(hex: 0x2E2470)
    let floorLight = Color(hex: 0x4A3A9A)

    // MARK: 도구

    /// 세트마다 달라지는 고정 난수 0..<1
    private func rnd(_ index: Int) -> Double {
        let x: Double = sin(Double(index) * 127.1 + Double(frame.set) * 311.7 + 13.37) * 43758.5453
        return x - x.rounded(.down)
    }

    private func ease(_ value: Double) -> Double {
        let c: Double = min(max(value, 0), 1)
        return c * c * (3 - 2 * c)
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    private func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, radius: Double = 0, fill: Color, line: Double = 0) {
        let path = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: radius)
        context.fill(path, with: .color(fill))
        if line > 0 { context.stroke(path, with: .color(ink), lineWidth: line) }
    }

    private func dot(_ x: Double, _ y: Double, r: Double, fill: Color, line: Double = 2.5) {
        let path = Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        context.fill(path, with: .color(fill))
        if line > 0 { context.stroke(path, with: .color(ink), lineWidth: line) }
    }

    private func stroke(_ points: [CGPoint], color: Color, width: Double) {
        guard let first = points.first else { return }
        var path = Path()
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    private func segment(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, color: Color, width: Double) {
        stroke([CGPoint(x: x1, y: y1), CGPoint(x: x2, y: y2)], color: color, width: width)
    }

    private func label(_ text: String, x: Double, y: Double, size: CGFloat, color: Color) {
        let outline = Text(text).font(.display(size)).foregroundColor(ink)
        for offset in [CGPoint(x: -2, y: 0), CGPoint(x: 2, y: 0), CGPoint(x: 0, y: -2), CGPoint(x: 0, y: 2.5)] {
            context.draw(outline, at: CGPoint(x: x + offset.x, y: y + offset.y))
        }
        context.draw(Text(text).font(.display(size)).foregroundColor(color), at: CGPoint(x: x, y: y))
    }

    /// 부딪히는 자리의 별 모양 불꽃
    private func spark(_ x: Double, _ y: Double, r: Double, color: Color) {
        for index in 0..<8 {
            let angle: Double = Double(index) * .pi / 4 + frame.time * 6
            let inner: Double = r * 0.35
            segment(x + cos(angle) * inner, y + sin(angle) * inner, x + cos(angle) * r, y + sin(angle) * r, color: color, width: 3)
        }
        dot(x, y, r: r * 0.3, fill: .white, line: 0)
    }

    /// 건물이 터질 때 퍼지는 원
    private func blast(_ x: Double, _ y: Double, progress: Double) {
        guard progress > 0 else { return }
        let p: Double = min(progress, 1)
        dot(x, y, r: 10 + p * 34, fill: Theme.orange.opacity(0.9 - p * 0.5), line: 0)
        dot(x, y, r: 6 + p * 22, fill: Theme.yellow.opacity(1 - p * 0.4), line: 0)
        dot(x, y, r: 3 + p * 10, fill: .white, line: 0)
    }

    // MARK: 5대5 팀 전략 — 위에서 본 세 갈래 길

    private func lanePoint(_ lane: Int, _ f: Double) -> CGPoint {
        let home = CGPoint(x: 52, y: 226)
        let away = CGPoint(x: 338, y: 74)
        if lane == 1 {
            return CGPoint(x: lerp(home.x, away.x, f), y: lerp(home.y, away.y, f))
        }
        // 위 길은 왼쪽 위 모서리, 아래 길은 오른쪽 아래 모서리를 돈다
        let corner = lane == 0 ? CGPoint(x: home.x, y: away.y) : CGPoint(x: away.x, y: home.y)
        let first: Double = lane == 0 ? Double(home.y - away.y) : Double(away.x - home.x)
        let second: Double = lane == 0 ? Double(away.x - home.x) : Double(home.y - away.y)
        let distance: Double = f * (first + second)
        if distance <= first {
            let p: Double = distance / first
            return CGPoint(x: lerp(home.x, corner.x, p), y: lerp(home.y, corner.y, p))
        }
        let p: Double = (distance - first) / second
        return CGPoint(x: lerp(corner.x, away.x, p), y: lerp(corner.y, away.y, p))
    }

    func moba() {
        rect(0, 0, 390, 270, fill: Color(hex: 0x1D2B4F))
        rect(22, 46, 346, 208, radius: 18, fill: Color(hex: 0x24406B), line: 4)
        // 강
        segment(70, 92, 320, 208, color: Theme.cyan.opacity(0.35), width: 16)
        // 길
        for lane in 0..<3 {
            let points: [CGPoint] = stride(from: 0.0, through: 1.0, by: 0.05).map { lanePoint(lane, $0) }
            stroke(points, color: Color(hex: 0xC9B98A), width: 15)
        }

        let direction: Double = frame.won ? 1 : -1
        var fronts: [Double] = []
        for lane in 0..<3 {
            let delay: Double = rnd(lane) * 0.18
            let push: Double = ease((frame.t - delay) / 0.72)
            let wobble: Double = sin(frame.time * 3 + Double(lane) * 2) * 0.012
            fronts.append(0.5 + direction * 0.37 * push + wobble)
        }

        // 포탑
        for lane in 0..<3 {
            for (index, at) in [0.2, 0.36, 0.64, 0.8].enumerated() {
                let isMine: Bool = index < 2
                let fallen: Bool = isMine ? fronts[lane] < at + 0.03 : fronts[lane] > at - 0.03
                let point = lanePoint(lane, at)
                if fallen {
                    dot(Double(point.x), Double(point.y), r: 6, fill: ink.opacity(0.55), line: 0)
                } else {
                    rect(Double(point.x) - 7, Double(point.y) - 9, 14, 18, radius: 4, fill: isMine ? mine : rival, line: 2.5)
                    dot(Double(point.x), Double(point.y) - 9, r: 4, fill: .white, line: 2)
                }
            }
        }

        // 본진
        let end: Double = (frame.t - 0.9) / 0.1
        let home = lanePoint(1, 0)
        let away = lanePoint(1, 1)
        rect(Double(home.x) - 18, Double(home.y) - 18, 36, 36, radius: 9, fill: (!frame.won && end > 0.5) ? ink : mine, line: 3.5)
        rect(Double(away.x) - 18, Double(away.y) - 18, 36, 36, radius: 9, fill: (frame.won && end > 0.5) ? ink : rival, line: 3.5)
        dot(Double(home.x), Double(home.y), r: 7, fill: .white, line: 2.5)
        dot(Double(away.x), Double(away.y), r: 7, fill: .white, line: 2.5)

        // 선수 다섯 명씩: 위 1, 가운데 2, 아래 2
        let lanes: [Int] = [0, 1, 1, 2, 2]
        for index in 0..<5 {
            let lane: Int = lanes[index]
            let rank: Double = (index == 2 || index == 4) ? 1 : 0
            let shakeX: Double = sin(frame.time * 7 + Double(index) * 1.7) * 2.5
            let shakeY: Double = cos(frame.time * 6 + Double(index) * 2.3) * 2.5
            let myPoint = lanePoint(lane, min(max(fronts[lane] - 0.035 - rank * 0.045, 0.02), 0.98))
            let foePoint = lanePoint(lane, min(max(fronts[lane] + 0.035 + rank * 0.045, 0.02), 0.98))
            dot(Double(myPoint.x) + shakeX, Double(myPoint.y) + shakeY + rank * 7, r: 7, fill: mine)
            dot(Double(foePoint.x) - shakeX, Double(foePoint.y) - shakeY - rank * 7, r: 7, fill: rival)
        }
        // 맞붙는 자리
        if frame.t < 0.92 {
            for lane in 0..<3 where sin(frame.time * 9 + Double(lane) * 2.1) > -0.2 {
                let point = lanePoint(lane, fronts[lane])
                spark(Double(point.x), Double(point.y), r: 9, color: Theme.yellow)
            }
        }
        let target = frame.won ? away : home
        blast(Double(target.x), Double(target.y), progress: end)
    }

    // MARK: 1대1 실시간 전략 — 양쪽 기지와 부대

    func rts() {
        rect(0, 0, 390, 270, fill: Color(hex: 0x233A3A))
        for index in 0..<7 {
            let x: Double = 30 + Double(index) * 55
            let y: Double = index % 2 == 0 ? 70 : 215
            rect(x, y, 34, 14, radius: 7, fill: Color(hex: 0x2C4A46))
        }
        // 자원
        for index in 0..<3 {
            let y: Double = 216 + Double(index) * 12
            rect(70 + Double(index) * 9, y, 10, 10, radius: 2, fill: Theme.cyan, line: 2)
            rect(310 - Double(index) * 9, y, 10, 10, radius: 2, fill: Theme.cyan, line: 2)
        }

        let direction: Double = frame.won ? 1 : -1
        let push: Double = ease((frame.t - 0.12) / 0.74)
        let front: Double = 195 + direction * 118 * push
        let end: Double = (frame.t - 0.9) / 0.1

        // 기지
        let myDown: Bool = !frame.won && end > 0.5
        let foeDown: Bool = frame.won && end > 0.5
        rect(10, 104, 50, 74, radius: 8, fill: myDown ? ink : mine, line: 3.5)
        rect(20, 90, 30, 22, radius: 6, fill: myDown ? ink : mine, line: 3.5)
        rect(330, 104, 50, 74, radius: 8, fill: foeDown ? ink : rival, line: 3.5)
        rect(340, 90, 30, 22, radius: 6, fill: foeDown ? ink : rival, line: 3.5)
        rect(24, 124, 22, 16, radius: 3, fill: .white, line: 2.5)
        rect(344, 124, 22, 16, radius: 3, fill: .white, line: 2.5)

        // 부대: 지는 쪽은 빠르게 줄어든다
        let total: Int = 12
        let loserAlive: Int = Int((Double(total) * (1 - ease(frame.t / 0.88))).rounded(.up))
        let winnerAlive: Int = total - Int(frame.t * (3 + rnd(3) * 3))
        let myAlive: Int = frame.won ? winnerAlive : loserAlive
        let foeAlive: Int = frame.won ? loserAlive : winnerAlive
        for index in 0..<total {
            let row: Double = Double(index % 4)
            let column: Double = Double(index / 4)
            let jx: Double = sin(frame.time * 5 + Double(index) * 1.3) * 2
            let jy: Double = cos(frame.time * 4 + Double(index) * 2.1) * 2
            let y: Double = 96 + row * 26 + column * 5
            if index < myAlive {
                let x: Double = max(front - 18 - column * 17, 66)
                rect(x - 6 + jx, y - 6 + jy, 12, 12, radius: 3, fill: mine, line: 2.5)
                if column == 0, frame.t < 0.92, sin(frame.time * 13 + Double(index) * 2) > 0.2 {
                    segment(x + 8, y, x + 26, y + jy, color: .white, width: 2)
                }
            }
            if index < foeAlive {
                let x: Double = min(front + 18 + column * 17, 324)
                dot(x - jx, y - jy, r: 6.5, fill: rival)
                if column == 0, frame.t < 0.92, sin(frame.time * 11 + Double(index) * 3) > 0.2 {
                    segment(x - 8, y, x - 26, y - jy, color: Theme.yellow, width: 2)
                }
            }
        }
        if frame.t > 0.08, frame.t < 0.92 {
            spark(front, 110 + rnd(5) * 60 + sin(frame.time * 8) * 14, r: 10, color: Theme.yellow)
        }
        // 불타는 기지
        let baseX: Double = frame.won ? 355 : 35
        if frame.t > 0.78 {
            let flicker: Double = sin(frame.time * 14) * 3
            dot(baseX - 10, 112 + flicker, r: 8, fill: Theme.orange, line: 0)
            dot(baseX + 8, 132 - flicker, r: 6, fill: Theme.yellow, line: 0)
        }
        blast(baseX, 138, progress: end)
    }

    // MARK: 택티컬 FPS — 위에서 본 맵

    func fps() {
        rect(0, 0, 390, 270, fill: Color(hex: 0x2B2F45))
        rect(14, 46, 362, 210, radius: 12, fill: Color(hex: 0x3A405E), line: 4)
        // 벽
        let walls: [CGRect] = [
            CGRect(x: 96, y: 46, width: 16, height: 70),
            CGRect(x: 96, y: 170, width: 16, height: 86),
            CGRect(x: 168, y: 104, width: 54, height: 46),
            CGRect(x: 186, y: 198, width: 16, height: 58),
            CGRect(x: 250, y: 46, width: 14, height: 40),
        ]
        for wall in walls {
            rect(Double(wall.minX), Double(wall.minY), Double(wall.width), Double(wall.height), radius: 4, fill: Color(hex: 0x1F2236), line: 3)
        }
        // 폭탄 설치 구역
        let site = Path(roundedRect: CGRect(x: 282, y: 104, width: 78, height: 92), cornerRadius: 8)
        context.stroke(site, with: .color(Theme.yellow), style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
        label("A", x: 321, y: 150, size: 30, color: Theme.yellow.opacity(0.55))

        let mineAttacks: Bool = frame.set % 2 == 0
        let attackColor: Color = mineAttacks ? mine : rival
        let defendColor: Color = mineAttacks ? rival : mine
        let attackWins: Bool = mineAttacks == frame.won

        func attacker(_ index: Int, _ t: Double) -> CGPoint {
            let p: Double = ease(t / 0.7)
            let startY: Double = 76 + Double(index) * 38
            let endX: Double = 236 + rnd(10 + index) * 50
            let endY: Double = 80 + Double(index) * 34
            let bend: Double = sin(p * .pi) * (index % 2 == 0 ? -16 : 16)
            return CGPoint(x: lerp(40, endX, p), y: lerp(startY, endY, p) + bend)
        }
        func defender(_ index: Int) -> CGPoint {
            let x: Double = 292 + rnd(20 + index) * 60
            let y: Double = 70 + Double(index) * 38
            return CGPoint(x: x + sin(frame.time * 3 + Double(index)) * 3, y: y + cos(frame.time * 2.5 + Double(index)) * 3)
        }

        // 쓰러지는 순서와 시각: 진 팀은 다섯 명 모두, 이긴 팀은 1~3명
        let winnerLosses: Int = 1 + Int(rnd(7) * 3)
        func deathTime(loser: Bool, index: Int) -> Double? {
            if loser { return 0.24 + Double(index) * 0.155 }
            return index < winnerLosses ? 0.3 + Double(index) * 0.2 : nil
        }

        var attackAlive: Int = 0
        var defendAlive: Int = 0
        for index in 0..<5 {
            // 공격 팀
            let attackDeath: Double? = deathTime(loser: !attackWins, index: index)
            if let at = attackDeath, frame.t >= at {
                cross(attacker(index, at), color: attackColor)
                if frame.t - at < 0.06 { shot(from: defender((index + 2) % 5), to: attacker(index, at)) }
            } else {
                attackAlive += 1
                let point = attacker(index, frame.t)
                dot(Double(point.x), Double(point.y), r: 7.5, fill: attackColor)
            }
            // 수비 팀
            let defendDeath: Double? = deathTime(loser: attackWins, index: index)
            if let at = defendDeath, frame.t >= at {
                cross(defender(index), color: defendColor)
                if frame.t - at < 0.06 { shot(from: attacker((index + 2) % 5, at), to: defender(index)) }
            } else {
                defendAlive += 1
                let point = defender(index)
                dot(Double(point.x), Double(point.y), r: 7.5, fill: defendColor)
            }
        }
        let myAlive: Int = mineAttacks ? attackAlive : defendAlive
        let foeAlive: Int = mineAttacks ? defendAlive : attackAlive
        label("\(myAlive)", x: 34, y: 66, size: 22, color: mine)
        label("\(foeAlive)", x: 356, y: 66, size: 22, color: rival)
    }

    private func cross(_ point: CGPoint, color: Color) {
        let x = Double(point.x)
        let y = Double(point.y)
        segment(x - 6, y - 6, x + 6, y + 6, color: ink, width: 6)
        segment(x - 6, y + 6, x + 6, y - 6, color: ink, width: 6)
        segment(x - 6, y - 6, x + 6, y + 6, color: color.opacity(0.75), width: 3)
        segment(x - 6, y + 6, x + 6, y - 6, color: color.opacity(0.75), width: 3)
    }

    private func shot(from: CGPoint, to: CGPoint) {
        segment(Double(from.x), Double(from.y), Double(to.x), Double(to.y), color: Theme.yellow, width: 3)
        spark(Double(to.x), Double(to.y), r: 12, color: .white)
        dot(Double(from.x), Double(from.y), r: 5, fill: Theme.yellow, line: 0)
    }

    // MARK: 대전 격투 — 옆에서 본 무대

    func fighting() {
        rect(0, 0, 390, 270, fill: Color(hex: 0x241A52))
        // 관중
        rect(0, 150, 390, 30, fill: Color(hex: 0x3A2C7A))
        for index in 0..<15 {
            let bob: Double = sin(frame.time * 4 + Double(index) * 1.4) * 2.5
            dot(8 + Double(index) * 27, 156 + (index % 2 == 0 ? 0 : 5) + bob, r: 10, fill: ink, line: 0)
        }
        rect(0, 180, 390, 90, fill: floorLight)
        segment(0, 180, 390, 180, color: ink, width: 4)
        segment(0, 214, 390, 214, color: floor.opacity(0.5), width: 3)

        // 주고받는 여섯 번의 공격: 지는 쪽이 네 대, 이기는 쪽이 두 대 맞는다
        let hits: Int = 6
        let slot: Double = 0.8 / Double(hits)
        let first: Int = 1 + Int(rnd(1) * 2)
        let second: Int = 3 + Int(rnd(2) * 2)
        var myHealth: Double = 1
        var foeHealth: Double = 1
        var myLunge: Double = 0
        var foeLunge: Double = 0
        var sparkOnMe: Bool? = nil
        for index in 0..<hits {
            let at: Double = 0.08 + slot * Double(index)
            let onWinner: Bool = index == first || index == second
            let hitsMe: Bool = onWinner == frame.won
            if frame.t >= at {
                if hitsMe { myHealth -= onWinner ? 0.22 : 0.25 } else { foeHealth -= onWinner ? 0.22 : 0.25 }
            }
            let local: Double = (frame.t - at) / slot
            if local > -0.45, local < 0.45 {
                let amount: Double = 1 - abs(local) / 0.45
                if hitsMe { foeLunge = amount; myLunge = local >= 0 ? -amount * 0.35 : 0 } else { myLunge = amount; foeLunge = local >= 0 ? -amount * 0.35 : 0 }
                if local >= 0, local < 0.3 { sparkOnMe = hitsMe }
            }
        }
        myHealth = max(myHealth, 0)
        foeHealth = max(foeHealth, 0)
        let knockout: Double = min(max((frame.t - (0.08 + slot * 5)) / 0.1, 0), 1)

        let bounce: Double = abs(sin(frame.time * 5)) * 3
        let myX: Double = 138 + myLunge * 44
        let foeX: Double = 252 - foeLunge * 44
        fighter(x: myX, lift: knockout > 0 ? 0 : bounce, facing: 1, color: mine,
                punch: max(myLunge, 0), fallen: frame.won ? 0 : knockout)
        fighter(x: foeX, lift: knockout > 0 ? 0 : 3 - bounce, facing: -1, color: rival,
                punch: max(foeLunge, 0), fallen: frame.won ? knockout : 0)
        if let onMe = sparkOnMe {
            spark(onMe ? myX + 8 : foeX - 8, 112, r: 16, color: Theme.yellow)
        }

        // 체력
        healthBar(x: 16, health: myHealth, color: mine, fromLeft: true)
        healthBar(x: 214, health: foeHealth, color: rival, fromLeft: false)
        if knockout > 0.3 {
            label("K.O.", x: 195, y: 108, size: 46, color: Theme.yellow)
        }
    }

    private func healthBar(x: Double, health: Double, color: Color, fromLeft: Bool) {
        let width: Double = 160
        rect(x, 50, width, 16, radius: 8, fill: ink, line: 3)
        let filled: Double = max((width - 6) * health, 0)
        if filled > 1 {
            let start: Double = fromLeft ? x + 3 : x + width - 3 - filled
            rect(start, 53, filled, 10, radius: 5, fill: health > 0.3 ? color : Theme.red)
        }
    }

    private func fighter(x: Double, lift: Double, facing: Double, color: Color, punch: Double, fallen: Double) {
        var local = context
        local.translateBy(x: x, y: 182 - lift)
        local.rotate(by: .degrees(-facing * fallen * 82))
        let painter = MatchPainter(context: local, frame: frame, mine: mine, rival: rival)
        // 다리
        painter.rect(-13, -30, 11, 30, radius: 5, fill: ink)
        painter.rect(2, -30, 11, 30, radius: 5, fill: ink)
        // 뒤쪽 팔
        painter.segment(-facing * 6, -62, -facing * 14, -44, color: ink, width: 11)
        // 몸
        painter.rect(-17, -74, 34, 48, radius: 11, fill: color, line: 3.5)
        painter.rect(-17, -42, 34, 8, fill: ink)
        // 머리
        painter.dot(facing * 2, -92, r: 18, fill: Color(hex: 0xFFD9B8), line: 3.5)
        painter.rect(-16 + facing * 2, -106, 32, 9, radius: 4, fill: color, line: 3)
        painter.dot(facing * 9, -92, r: 2.6, fill: ink, line: 0)
        // 내지르는 팔
        let reach: Double = 20 + punch * 30
        painter.segment(facing * 8, -62, facing * reach, -62 - punch * 6, color: ink, width: 12)
        painter.dot(facing * reach, -62 - punch * 6, r: 8, fill: .white, line: 3)
    }
}
