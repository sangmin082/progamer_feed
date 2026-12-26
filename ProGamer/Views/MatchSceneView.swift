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
    /// 지금까지 딴 세트
    let myScore: Int
    let theirScore: Int
    let setsToWin: Int
}

extension MatchPlayback {
    func frame(at date: Date) -> MatchFrame {
        let sets = result.sets
        let time = date.timeIntervalSinceReferenceDate
        let need = result.opponent.setsToWin
        guard revealed < sets.count else {
            return MatchFrame(set: max(sets.count - 1, 0), t: 1, won: sets.last ?? false, time: time,
                              myScore: myScore, theirScore: theirScore, setsToWin: need)
        }
        let progress = date.timeIntervalSince(setStartedAt) / setDuration
        return MatchFrame(set: revealed, t: min(max(progress, 0), 1), won: sets[revealed], time: time,
                          myScore: myScore, theirScore: theirScore, setsToWin: need)
    }
}

/// 경기 중계 화면. 세트 결과는 이미 정해져 있고, 그 결과에 맞는 장면을 종목별로 그려서 재생한다.
/// 좌표는 선수 방과 같은 390×270 기준. 아래쪽 가운데는 중계 말풍선 자리라 비워 둔다.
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

struct MatchPainter {
    var context: GraphicsContext
    let frame: MatchFrame
    let mine: Color
    let rival: Color

    let ink = Theme.ink
    let skin = Color(hex: 0xFFD9B8)

    // MARK: 도구

    /// 세트마다 달라지는 고정 난수 0..<1
    func rnd(_ index: Int) -> Double {
        let x: Double = sin(Double(index) * 127.1 + Double(frame.set) * 311.7 + 13.37) * 43758.5453
        return x - x.rounded(.down)
    }

    /// 항상 같은 고정 난수 0..<1 (배경용)
    func hash(_ index: Int) -> Double {
        let x: Double = sin(Double(index) * 91.7 + 4.21) * 15731.743
        return x - x.rounded(.down)
    }

    func frac(_ value: Double) -> Double { value - value.rounded(.down) }

    func clamp(_ value: Double) -> Double { min(max(value, 0), 1) }

    func ease(_ value: Double) -> Double {
        let c: Double = clamp(value)
        return c * c * (3 - 2 * c)
    }

    func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }

    func mix(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
        CGPoint(x: lerp(Double(a.x), Double(b.x), t), y: lerp(Double(a.y), Double(b.y), t))
    }

    /// 옮기고 돌린 좌표계에서 그리는 화가
    func moved(x: Double, y: Double, rotate: Double = 0, scale: Double = 1, opacity: Double = 1) -> MatchPainter {
        var local = context
        local.translateBy(x: x, y: y)
        if rotate != 0 { local.rotate(by: .degrees(rotate)) }
        if scale != 1 { local.scaleBy(x: scale, y: scale) }
        if opacity < 1 { local.opacity = max(opacity, 0) }
        return MatchPainter(context: local, frame: frame, mine: mine, rival: rival)
    }

    func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, radius: Double = 0, fill: Color, line: Double = 0) {
        let path = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: radius)
        context.fill(path, with: .color(fill))
        if line > 0 { context.stroke(path, with: .color(ink), lineWidth: line) }
    }

    func dot(_ x: Double, _ y: Double, r: Double, fill: Color, line: Double = 2.5) {
        let path = Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        context.fill(path, with: .color(fill))
        if line > 0 { context.stroke(path, with: .color(ink), lineWidth: line) }
    }

    func oval(_ x: Double, _ y: Double, rx: Double, ry: Double, fill: Color) {
        context.fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)), with: .color(fill))
    }

    func ring(_ x: Double, _ y: Double, rx: Double, ry: Double, color: Color, width: Double) {
        context.stroke(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)), with: .color(color), lineWidth: width)
    }

    func poly(_ points: [CGPoint], fill: Color, line: Double = 0) {
        guard let first = points.first else { return }
        var path = Path()
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        path.closeSubpath()
        context.fill(path, with: .color(fill))
        if line > 0 { context.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: line, lineJoin: .round)) }
    }

    func stroke(_ points: [CGPoint], color: Color, width: Double) {
        guard let first = points.first else { return }
        var path = Path()
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    func segment(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, color: Color, width: Double) {
        stroke([CGPoint(x: x1, y: y1), CGPoint(x: x2, y: y2)], color: color, width: width)
    }

    /// 외곽선 있는 굵은 글자
    func label(_ text: String, x: Double, y: Double, size: CGFloat, color: Color) {
        let outline = Text(text).font(.display(size)).foregroundColor(ink)
        for offset in [CGPoint(x: -2, y: 0), CGPoint(x: 2, y: 0), CGPoint(x: 0, y: -2), CGPoint(x: 0, y: 2.5)] {
            context.draw(outline, at: CGPoint(x: x + offset.x, y: y + offset.y))
        }
        context.draw(Text(text).font(.display(size)).foregroundColor(color), at: CGPoint(x: x, y: y))
    }

    /// HUD용 작은 글자
    func text(_ value: String, x: Double, y: Double, size: CGFloat, color: Color) {
        context.draw(Text(value).font(.display(size)).foregroundColor(color), at: CGPoint(x: x, y: y))
    }

    /// 부딪히는 자리의 별 모양 불꽃
    func spark(_ x: Double, _ y: Double, r: Double, color: Color) {
        for index in 0..<8 {
            let angle: Double = Double(index) * .pi / 4 + frame.time * 6
            let inner: Double = r * 0.35
            segment(x + cos(angle) * inner, y + sin(angle) * inner, x + cos(angle) * r, y + sin(angle) * r, color: color, width: 3)
        }
        dot(x, y, r: r * 0.3, fill: .white, line: 0)
    }

    /// 건물이 터질 때 퍼지는 원
    func blast(_ x: Double, _ y: Double, progress: Double, size: Double = 1) {
        guard progress > 0 else { return }
        let p: Double = min(progress, 1)
        dot(x, y, r: (10 + p * 34) * size, fill: Theme.orange.opacity(0.9 - p * 0.5), line: 0)
        dot(x, y, r: (6 + p * 22) * size, fill: Theme.yellow.opacity(1 - p * 0.4), line: 0)
        dot(x, y, r: (3 + p * 10) * size, fill: .white, line: 0)
    }

    /// 깜빡이는 불길
    func flames(_ x: Double, _ y: Double, size: Double = 1) {
        let flicker: Double = sin(frame.time * 14 + x) * 2.5
        dot(x - 5 * size, y + flicker, r: 6 * size, fill: Theme.orange, line: 0)
        dot(x + 4 * size, y - 3 - flicker, r: 4.5 * size, fill: Theme.yellow, line: 0)
        dot(x, y - 8 + flicker, r: 3 * size, fill: Theme.red, line: 0)
    }

    /// HUD 바탕 판
    func plate(_ x: Double, _ y: Double, _ w: Double, _ h: Double) {
        rect(x, y, w, h, radius: min(h / 2, 9), fill: ink.opacity(0.82))
    }

    // MARK: - 5대5 팀 전략: 세 갈래 길과 정글이 있는 지도

    private func lanePoint(_ lane: Int, _ f: Double) -> CGPoint {
        let home = CGPoint(x: 44, y: 228)
        let away = CGPoint(x: 346, y: 42)
        if lane == 1 {
            return mix(home, away, f)
        }
        // 위 길은 왼쪽 위 모서리, 아래 길은 오른쪽 아래 모서리를 돈다
        let corner = lane == 0 ? CGPoint(x: home.x, y: away.y) : CGPoint(x: away.x, y: home.y)
        let first: Double = lane == 0 ? Double(home.y - away.y) : Double(away.x - home.x)
        let second: Double = lane == 0 ? Double(away.x - home.x) : Double(home.y - away.y)
        let distance: Double = f * (first + second)
        if distance <= first {
            return mix(home, corner, distance / first)
        }
        return mix(corner, away, (distance - first) / second)
    }

    func moba() {
        let t: Double = frame.t
        let time: Double = frame.time
        rect(0, 0, 390, 270, fill: Color(hex: 0x1C3A2A))

        // 숲
        for index in 0..<110 {
            let x: Double = hash(index) * 390
            let y: Double = hash(index + 200) * 270
            let r: Double = 6 + hash(index + 400) * 6
            dot(x, y, r: r, fill: Color(hex: index % 3 == 0 ? 0x2F6B41 : 0x275A37), line: 0)
            dot(x - r * 0.25, y - r * 0.3, r: r * 0.45, fill: Color(hex: 0x3B7F4E).opacity(0.6), line: 0)
        }

        // 강과 대형 몬스터 둥지
        let river: [CGPoint] = [pt(60, 56), pt(128, 96), pt(195, 135), pt(262, 174), pt(330, 214)]
        stroke(river, color: Color(hex: 0x23607F), width: 26)
        stroke(river, color: Color(hex: 0x3C93BE), width: 17)
        for index in 0..<6 {
            let p: Double = frac(time * 0.12 + Double(index) / 6)
            let at = mix(river[0], river[4], p)
            segment(Double(at.x) - 5, Double(at.y) - 3, Double(at.x) + 5, Double(at.y) + 3, color: Color.white.opacity(0.35), width: 2)
        }
        let pits: [CGPoint] = [pt(128, 96), pt(262, 174)]
        let fightPit: Int = rnd(9) < 0.5 ? 0 : 1

        // 정글 길과 몬스터 캠프
        let myPaths: [[CGPoint]] = [
            [pt(44, 100), pt(82, 118), pt(100, 160), pt(130, 176)],
            [pt(120, 228), pt(170, 192), pt(235, 202), pt(280, 228)],
            [pt(170, 192), pt(166, 158)],
        ]
        for path in myPaths {
            stroke(path, color: Color(hex: 0x66784A), width: 8)
            stroke(path.map { pt(390 - Double($0.x), 270 - Double($0.y)) }, color: Color(hex: 0x66784A), width: 8)
        }
        let myCamps: [CGPoint] = [pt(82, 118), pt(100, 160), pt(170, 192), pt(235, 202)]
        let campColors: [Color] = [Theme.red, Theme.cyan, Theme.orange, Theme.violet]
        for (index, camp) in myCamps.enumerated() {
            for mirrored in [false, true] {
                let x: Double = mirrored ? 390 - Double(camp.x) : Double(camp.x)
                let y: Double = mirrored ? 270 - Double(camp.y) : Double(camp.y)
                dot(x, y, r: 11, fill: Color(hex: 0x4C7A4B), line: 0)
                // 정글러가 돌 때마다 캠프가 비었다가 다시 찬다
                let cleared: Bool = frac(time * 0.16 + Double(index) * 0.25 + (mirrored ? 0.4 : 0)) < 0.3
                if !cleared {
                    dot(x, y, r: 5, fill: campColors[index], line: 2)
                    dot(x - 6, y + 4, r: 2.6, fill: campColors[index], line: 1.5)
                }
            }
        }
        for (index, pit) in pits.enumerated() {
            dot(Double(pit.x), Double(pit.y), r: 18, fill: Color(hex: 0x1B4A63), line: 3)
            let taken: Bool = index == fightPit && t > 0.6
            if !taken {
                let bob: Double = sin(time * 3 + Double(index)) * 1.5
                dot(Double(pit.x), Double(pit.y) + bob, r: 9, fill: index == 0 ? Theme.violet : Theme.orange, line: 2.5)
                dot(Double(pit.x) - 3, Double(pit.y) - 2 + bob, r: 1.8, fill: .white, line: 0)
                dot(Double(pit.x) + 3, Double(pit.y) - 2 + bob, r: 1.8, fill: .white, line: 0)
            }
        }

        // 길
        for lane in 0..<3 {
            let points: [CGPoint] = stride(from: 0.0, through: 1.0, by: 0.05).map { lanePoint(lane, $0) }
            stroke(points, color: Color(hex: 0x8A7B55), width: 16)
            stroke(points, color: Color(hex: 0xCDBB8A), width: 11)
        }

        // 본진 바닥
        rect(8, 192, 74, 70, radius: 16, fill: mine.opacity(0.4), line: 3)
        rect(308, 8, 74, 70, radius: 16, fill: rival.opacity(0.4), line: 3)

        // 길마다 맞붙는 위치: 초반 라인전 → 한타 → 이긴 쪽이 밀고 들어간다
        let direction: Double = frame.won ? 1 : -1
        let early: Double = ease(t / 0.34)
        let late: Double = ease((t - 0.62) / 0.3)
        var fronts: [Double] = []
        for lane in 0..<3 {
            let reach: Double = lane == 1 ? 0.42 : 0.3
            let sway: Double = sin(time * 2.5 + Double(lane) * 2) * 0.01
            fronts.append(0.5 + direction * (0.05 * early + reach * late) + sway)
        }

        // 포탑
        for lane in 0..<3 {
            for (index, at) in [0.14, 0.26, 0.38, 0.62, 0.74, 0.86].enumerated() {
                let isMine: Bool = index < 3
                let fallen: Bool = isMine ? fronts[lane] < at + 0.02 : fronts[lane] > at - 0.02
                let point = lanePoint(lane, at)
                let x = Double(point.x)
                let y = Double(point.y)
                if fallen {
                    dot(x, y, r: 6, fill: ink.opacity(0.6), line: 0)
                } else {
                    dot(x, y + 3, r: 7, fill: Color(hex: 0x6F7488), line: 2.5)
                    poly([pt(x, y - 12), pt(x + 6, y - 3), pt(x, y + 3), pt(x - 6, y - 3)], fill: isMine ? mine : rival, line: 2.5)
                }
            }
        }

        // 본진 건물
        let end: Double = (t - 0.92) / 0.08
        let home = lanePoint(1, 0)
        let away = lanePoint(1, 1)
        for isMine in [true, false] {
            let core = isMine ? home : away
            let dead: Bool = (isMine != frame.won) && end > 0.5
            dot(Double(core.x), Double(core.y), r: 14, fill: dead ? ink : Color(hex: 0x6F7488), line: 3)
            dot(Double(core.x), Double(core.y), r: 8, fill: dead ? ink : (isMine ? mine : rival), line: 2.5)
            if !dead { dot(Double(core.x) - 2, Double(core.y) - 2, r: 2.5, fill: .white, line: 0) }
        }

        // 미니언
        for lane in 0..<3 {
            for wave in 0..<2 {
                let phase: Double = frac(time * 0.22 + Double(wave) * 0.5 + Double(lane) * 0.13)
                for unit in 0..<3 {
                    let back: Double = Double(unit) * 0.016
                    let mineAt = lanePoint(lane, clamp(lerp(0.06, fronts[lane] - 0.03, phase) - back))
                    let foeAt = lanePoint(lane, clamp(lerp(0.94, fronts[lane] + 0.03, phase) + back))
                    dot(Double(mineAt.x), Double(mineAt.y), r: 2.8, fill: mine, line: 1.2)
                    dot(Double(foeAt.x), Double(foeAt.y), r: 2.8, fill: rival, line: 1.2)
                }
            }
        }

        // 선수 다섯 명씩: 위, 정글, 가운데, 아래 둘
        let gather: Double = ease((t - 0.34) / 0.1)
        let push: Double = ease((t - 0.62) / 0.1)
        let pit = pits[fightPit]
        var myKills: Int = 0
        var foeKills: Int = 0
        // 한타에서 쓰러지는 시각 (없으면 살아남는다)
        let loserDeaths: [Double?] = [0.44, nil, 0.5, 0.56, nil]
        let winnerDeaths: [Double?] = [nil, nil, nil, nil, 0.52]
        for isMine in [true, false] {
            let side: Double = isMine ? -1 : 1
            let isLoser: Bool = isMine != frame.won
            let color: Color = isMine ? mine : rival
            let core = isMine ? home : away
            for index in 0..<5 {
                let death: Double? = isLoser ? loserDeaths[index] : winnerDeaths[index]
                if let death, t >= death {
                    if isMine { foeKills += 1 } else { myKills += 1 }
                }
                let offset: Double = Double(index) - 2
                let position: CGPoint
                if let death, t >= death {
                    // 쓰러졌다가 본진에서 다시 나온다
                    if t < (isLoser ? 0.8 : 0.86) { continue }
                    position = pt(Double(core.x) - side * (14 + offset * 4), Double(core.y) + offset * 7)
                } else {
                    let laning: CGPoint
                    if index == 1 {
                        let center = isMine ? pt(92, 140) : pt(298, 130)
                        laning = pt(Double(center.x) + cos(time * 1.1 + side) * 20, Double(center.y) + sin(time * 1.4 + side) * 20)
                    } else {
                        let lane: Int = index == 0 ? 0 : (index == 2 ? 1 : 2)
                        let behind: Double = 0.035 + (index == 4 ? 0.04 : 0)
                        laning = lanePoint(lane, clamp(fronts[lane] + side * behind))
                    }
                    let fight = pt(Double(pit.x) + side * (13 + Double(index % 2) * 11), Double(pit.y) + offset * 8 - side * 4)
                    let pushing: CGPoint
                    if isLoser {
                        pushing = pt(Double(core.x) - side * (16 + offset * 3), Double(core.y) + offset * 8)
                    } else {
                        let along = lanePoint(1, clamp(fronts[1] + side * (0.03 + Double(index) * 0.012)))
                        pushing = pt(Double(along.x) + offset * 3, Double(along.y) + offset * 5)
                    }
                    position = mix(mix(laning, fight, gather), pushing, push)
                }
                let shakeX: Double = sin(time * 7 + Double(index) * 1.7 + side) * 1.8
                let shakeY: Double = cos(time * 6 + Double(index) * 2.3) * 1.8
                let x: Double = Double(position.x) + shakeX
                let y: Double = Double(position.y) + shakeY
                dot(x, y, r: 7.5, fill: color, line: 2.5)
                dot(x, y, r: 3, fill: Color.white.opacity(0.85), line: 0)
                let health: Double = isLoser ? lerp(0.9, 0.35, gather) : lerp(0.95, 0.7, gather)
                rect(x - 8, y - 14, 16, 4, radius: 2, fill: ink)
                rect(x - 7, y - 13, 14 * health, 2, radius: 1, fill: health > 0.5 ? Theme.mint : Theme.red)
            }
        }
        if frame.won, end > 0 { myKills += 2 }
        if !frame.won, end > 0 { foeKills += 2 }

        // 한타와 밀어붙이는 자리의 효과
        if t > 0.38, t < 0.62 {
            let pulse: Double = frac(time * 2.2)
            ring(Double(pit.x), Double(pit.y), rx: 10 + pulse * 18, ry: 10 + pulse * 18, color: mine.opacity(1 - pulse), width: 3)
            ring(Double(pit.x), Double(pit.y), rx: 6 + frac(time * 2.2 + 0.5) * 18, ry: 6 + frac(time * 2.2 + 0.5) * 18,
                 color: rival.opacity(1 - frac(time * 2.2 + 0.5)), width: 3)
            spark(Double(pit.x) + sin(time * 9) * 8, Double(pit.y) + cos(time * 7) * 6, r: 11, color: Theme.yellow)
        } else if t < 0.92 {
            for lane in 0..<3 where sin(time * 9 + Double(lane) * 2.1) > 0 {
                let point = lanePoint(lane, fronts[lane])
                spark(Double(point.x), Double(point.y), r: 7, color: Theme.yellow)
            }
        }
        let target = frame.won ? away : home
        blast(Double(target.x), Double(target.y), progress: end)

        // 점수판: 처치 수와 경기 시간
        plate(133, 6, 124, 24)
        dot(148, 18, r: 6, fill: mine, line: 0)
        dot(242, 18, r: 6, fill: rival, line: 0)
        text("\(myKills)", x: 168, y: 18, size: 16, color: .white)
        text("\(foeKills)", x: 222, y: 18, size: 16, color: .white)
        let seconds: Int = 95 + Int(t * 1450)
        text("\(seconds / 60):" + (seconds % 60 < 10 ? "0" : "") + "\(seconds % 60)", x: 195, y: 18, size: 11, color: Theme.faint)
    }

    // MARK: - 1대1 실시간 전략: 기지, 자원, 일꾼, 부대

    /// 내 기지(왼쪽 아래)에서 상대 기지(오른쪽 위)로 가는 축 위의 점
    private func axis(_ s: Double, along: Double = 0, side: Double = 0) -> CGPoint {
        let x: Double = 86 + 220 * s + 0.887 * along + 0.462 * side
        let y: Double = 206 - 142 * s - 0.462 * along + 0.887 * side
        return CGPoint(x: x, y: y)
    }

    private func building(_ center: CGPoint, w: Double, h: Double, team: Color, kind: Int, burning: Bool, destroyed: Bool) {
        let x = Double(center.x)
        let y = Double(center.y)
        if destroyed {
            oval(x, y + 2, rx: w * 0.5, ry: h * 0.4, fill: ink.opacity(0.65))
            dot(x - w * 0.2, y, r: 3, fill: Color(hex: 0x5A5145), line: 0)
            dot(x + w * 0.15, y + 3, r: 2.5, fill: Color(hex: 0x5A5145), line: 0)
            flames(x, y - 2, size: 0.7)
            return
        }
        oval(x + 3, y + h * 0.5, rx: w * 0.55, ry: 5, fill: ink.opacity(0.3))
        rect(x - w / 2, y - h / 2, w, h, radius: 6, fill: Color(hex: 0x8A8DA3), line: 3)
        rect(x - w / 2 + 4, y - h / 2 + 3, w - 8, h * 0.45, radius: 4, fill: Color(hex: 0xB5B8CC))
        rect(x - w / 2 + 1.5, y + h / 2 - 7, w - 3, 5.5, radius: 2, fill: team)
        if kind == 0 {
            dot(x, y - 3, r: 8, fill: team, line: 2.5)
            dot(x - 2, y - 5, r: 2.5, fill: .white, line: 0)
        } else if kind == 1 {
            rect(x - 9, y - 6, 7, 7, radius: 2, fill: ink)
            rect(x + 2, y - 6, 7, 7, radius: 2, fill: ink)
        }
        if burning { flames(x + w * 0.2, y - h * 0.4) }
    }

    func rts() {
        let t: Double = frame.t
        let time: Double = frame.time
        // 땅
        rect(0, 0, 390, 270, fill: Color(hex: 0x51483C))
        for index in 0..<44 {
            let x: Double = hash(index + 30) * 390
            let y: Double = hash(index + 90) * 270
            oval(x, y, rx: 10 + hash(index) * 14, ry: 5 + hash(index + 7) * 7,
                 fill: Color(hex: index % 2 == 0 ? 0x483F35 : 0x5B5245))
        }
        // 양쪽 고지대와 내려가는 길
        let myHill: [CGPoint] = [pt(0, 136), pt(112, 136), pt(170, 190), pt(170, 270), pt(0, 270)]
        func flip(_ point: CGPoint) -> CGPoint { pt(390 - Double(point.x), 270 - Double(point.y)) }
        for isMine in [true, false] {
            let hill: [CGPoint] = isMine ? myHill : myHill.map(flip)
            poly(hill, fill: Color(hex: 0x6C6152))
            stroke(Array(hill.prefix(4)), color: Color(hex: 0x2B241D), width: 6)
            let ramp: [CGPoint] = [pt(124, 144), pt(158, 176), pt(184, 158), pt(150, 126)]
            poly(isMine ? ramp : ramp.map(flip), fill: Color(hex: 0x7C705E))
        }

        // 부대 위치: 집결 → 중앙 교전 → 이긴 쪽이 상대 기지로 진격
        let meet: Double = ease(t / 0.2)
        let march: Double = ease((t - 0.6) / 0.22)
        var mySpot: Double = lerp(0.2, 0.43, meet)
        var foeSpot: Double = lerp(0.8, 0.57, meet)
        if frame.won {
            mySpot += march * 0.4
            foeSpot += march * 0.16
        } else {
            foeSpot -= march * 0.4
            mySpot -= march * 0.16
        }
        let total: Int = 13
        let loss: Double = ease((t - 0.2) / 0.4)
        let loserAlive: Int = max(total - Int(11 * loss) - Int(2.99 * ease((t - 0.62) / 0.14)), 0)
        let winnerAlive: Int = total - Int(5 * loss)

        // 기지: 자원, 건물, 일꾼
        for isMine in [true, false] {
            let team: Color = isMine ? mine : rival
            let isLoser: Bool = isMine != frame.won
            func place(_ x: Double, _ y: Double) -> CGPoint { isMine ? pt(x, y) : pt(390 - x, 270 - y) }
            let minerals: [CGPoint] = [place(16, 196), place(14, 218), place(22, 238), place(38, 254), place(60, 262), place(84, 264)]
            for mineral in minerals {
                let x = Double(mineral.x)
                let y = Double(mineral.y)
                poly([pt(x, y - 8), pt(x + 7, y - 1), pt(x + 3, y + 7), pt(x - 5, y + 6), pt(x - 7, y - 2)], fill: Color(hex: 0x4FC3F7), line: 2)
                segment(x - 2, y - 4, x + 2, y + 1, color: Color.white.opacity(0.8), width: 1.5)
            }
            let gas = place(134, 252)
            dot(Double(gas.x), Double(gas.y), r: 9, fill: Color(hex: 0x3A3F36), line: 2.5)
            dot(Double(gas.x), Double(gas.y), r: 5, fill: Theme.mint, line: 0)
            dot(Double(gas.x) + 2, Double(gas.y) - 9 - frac(time * 0.8) * 8, r: 3, fill: Theme.mint.opacity(0.5 - frac(time * 0.8) * 0.5), line: 0)

            // 지는 쪽 건물은 차례로 무너진다
            func down(_ at: Double) -> Bool { isLoser && t >= at }
            func hot(_ at: Double) -> Bool { isLoser && t >= at - 0.07 }
            let main = place(86, 212)
            building(place(54, 164), w: 30, h: 24, team: team, kind: 1, burning: hot(0.88), destroyed: down(0.88))
            building(place(132, 198), w: 30, h: 24, team: team, kind: 1, burning: hot(0.8), destroyed: down(0.8))
            for (index, spot) in [place(142, 228), place(156, 240), place(110, 244)].enumerated() {
                building(spot, w: 13, h: 12, team: team, kind: 2, burning: false, destroyed: down(0.83 + Double(index) * 0.02))
            }
            building(main, w: 46, h: 36, team: team, kind: 0, burning: hot(0.95), destroyed: down(0.95))

            // 일꾼이 자원과 본진 사이를 오간다
            if !(isLoser && t > 0.82) {
                for (index, mineral) in minerals.enumerated() {
                    let phase: Double = frac(time * 0.35 + Double(index) * 0.17)
                    let going: Bool = phase < 0.5
                    let p: Double = going ? phase * 2 : (1 - phase) * 2
                    let at = mix(main, mineral, p)
                    dot(Double(at.x), Double(at.y), r: 3.4, fill: team, line: 1.5)
                    if !going { dot(Double(at.x) + 2.5, Double(at.y) - 3, r: 2, fill: Color(hex: 0x4FC3F7), line: 0) }
                }
            }
        }

        // 교전 중 폭발
        if t > 0.18, t < 0.64 {
            for index in 0..<4 {
                let phase: Double = frac(time * 1.4 + Double(index) * 0.27)
                let at = axis(0.5 + (rnd(index + 20) - 0.5) * 0.14, side: (rnd(index + 30) - 0.5) * 70)
                dot(Double(at.x), Double(at.y), r: 3 + phase * 9, fill: Theme.orange.opacity(0.9 - phase * 0.9), line: 0)
                dot(Double(at.x), Double(at.y), r: 1 + phase * 4, fill: Theme.yellow.opacity(1 - phase), line: 0)
            }
        }

        // 부대: 보병 8, 전차 3, 비행 2. 앞줄부터 쓰러진다.
        let fighting: Bool = (t > 0.18 && t < 0.64) || t > 0.78
        for isMine in [true, false] {
            let team: Color = isMine ? mine : rival
            let isLoser: Bool = isMine != frame.won
            let alive: Int = isLoser ? loserAlive : winnerAlive
            let spot: Double = isMine ? mySpot : foeSpot
            let facing: Double = isMine ? 1 : -1
            for index in 0..<total where index >= total - alive {
                let row: Double = Double(index / 4)
                let column: Double = Double(index % 4) - 1.5
                let jitterX: Double = sin(time * 5 + Double(index) * 1.3 + facing) * (fighting ? 2 : 0.8)
                let jitterY: Double = cos(time * 4 + Double(index) * 2.1) * (fighting ? 2 : 0.8)
                let at = axis(spot, along: -facing * (10 + row * 15), side: column * 17 + row * 4)
                let x: Double = Double(at.x) + jitterX
                let y: Double = Double(at.y) + jitterY
                // 바라보는 방향
                let dx: Double = 0.887 * facing
                let dy: Double = -0.462 * facing
                let firing: Bool = fighting && sin(time * 12 + Double(index) * 2.3 + facing) > 0.35
                let shotColor: Color = isMine ? .white : Theme.yellow
                if index >= 11 {
                    // 비행 유닛
                    let hover: Double = sin(time * 3 + Double(index)) * 2
                    oval(x + 6, y + 14, rx: 8, ry: 3.5, fill: ink.opacity(0.3))
                    if isMine { ring(x, y + 13, rx: 10, ry: 4.5, color: Theme.mint, width: 1.5) }
                    poly([pt(x + dx * 11, y + dy * 11 + hover), pt(x - dx * 7 - dy * 8, y - dy * 7 + dx * 8 + hover), pt(x - dx * 3, y - dy * 3 + hover),
                          pt(x - dx * 7 + dy * 8, y - dy * 7 - dx * 8 + hover)], fill: team, line: 2.5)
                    if firing { segment(x + dx * 12, y + dy * 12 + hover, x + dx * 34, y + dy * 34, color: shotColor, width: 2) }
                } else if index >= 8 {
                    // 전차
                    if isMine { ring(x, y + 4, rx: 12, ry: 6, color: Theme.mint, width: 1.5) }
                    rect(x - 9, y - 6, 18, 12, radius: 3, fill: team, line: 2.5)
                    segment(x, y, x + dx * 14, y + dy * 14, color: ink, width: 5)
                    dot(x, y, r: 4.5, fill: Color.white.opacity(0.8), line: 2)
                    if firing {
                        segment(x + dx * 15, y + dy * 15, x + dx * 40, y + dy * 40, color: shotColor, width: 3)
                        dot(x + dx * 15, y + dy * 15, r: 3.5, fill: Theme.yellow, line: 0)
                    }
                } else {
                    // 보병
                    if isMine { ring(x, y + 3, rx: 7, ry: 3.5, color: Theme.mint, width: 1.5) }
                    dot(x, y, r: 4.6, fill: team, line: 2)
                    segment(x, y, x + dx * 7, y + dy * 7, color: ink, width: 2.5)
                    if firing { segment(x + dx * 8, y + dy * 8, x + dx * 24, y + dy * 24, color: shotColor, width: 1.8) }
                }
            }
        }
        // 기지가 무너지는 순간
        let fallen = frame.won ? pt(304, 58) : pt(86, 212)
        blast(Double(fallen.x), Double(fallen.y), progress: (t - 0.95) / 0.05, size: 1.1)

        // 미니맵
        rect(8, 8, 58, 44, radius: 5, fill: ink)
        rect(11, 11, 52, 38, radius: 3, fill: Color(hex: 0x2F2A24))
        func mini(_ point: CGPoint) -> CGPoint { pt(11 + Double(point.x) / 390 * 52, 11 + Double(point.y) / 270 * 38) }
        let miniHome = mini(pt(86, 212))
        let miniAway = mini(pt(304, 58))
        rect(Double(miniHome.x) - 3, Double(miniHome.y) - 3, 6, 6, fill: mine)
        rect(Double(miniAway.x) - 3, Double(miniAway.y) - 3, 6, 6, fill: rival)
        let miniMine = mini(axis(mySpot))
        let miniFoe = mini(axis(foeSpot))
        if (frame.won ? winnerAlive : loserAlive) > 0 { dot(Double(miniMine.x), Double(miniMine.y), r: 2.4, fill: mine, line: 0) }
        if (frame.won ? loserAlive : winnerAlive) > 0 { dot(Double(miniFoe.x), Double(miniFoe.y), r: 2.4, fill: rival, line: 0) }
        // 자원과 인구
        plate(72, 8, 168, 20)
        poly([pt(84, 12), pt(89, 18), pt(84, 24), pt(79, 18)], fill: Color(hex: 0x4FC3F7))
        text("\(50 + Int(t * 60) * 8)", x: 106, y: 18, size: 11, color: .white)
        dot(130, 18, r: 4.5, fill: Theme.mint, line: 0)
        text("\(25 + Int(t * 40) * 4)", x: 150, y: 18, size: 11, color: .white)
        let supply: Int = 60 + (frame.won ? winnerAlive : loserAlive) * 6
        text("인구 \(supply)/200", x: 202, y: 18, size: 11, color: Theme.yellow)
    }

    // MARK: - 택티컬 FPS: 1인칭 화면

    private func soldier(_ world: MatchPainter, x: Double, y: Double, appear: Double, fall: Double, firing: Bool) {
        guard appear > 0, fall < 1 else { return }
        let body = world.moved(x: x, y: y + (1 - appear) * 26 + fall * 14, rotate: fall * 70, opacity: 1 - fall * 0.8)
        body.rect(-13, -8, 26, 36, radius: 8, fill: rival, line: 3)
        body.rect(-13, 4, 26, 6, fill: ink)
        body.dot(0, -20, r: 11, fill: skin, line: 3)
        body.rect(-13, -33, 26, 13, radius: 6, fill: Color(hex: 0x3A3F5C), line: 3)
        body.rect(-8, -22, 16, 5, radius: 2, fill: ink)
        body.segment(-8, 6, -24, 2, color: ink, width: 6)
        if firing {
            body.spark(-28, 1, r: 10, color: Theme.yellow)
        }
    }

    func fps() {
        let t: Double = frame.t
        let time: Double = frame.time
        // 적이 나오는 자리: 문, 상자 뒤, 기둥 옆
        let spots: [CGPoint] = [pt(195, 136), pt(273, 132), pt(128, 138)]
        let order: [Int] = [0, 1, 2, 0, 1]
        let killTimes: [Double] = [0.14, 0.3, 0.46, 0.62, 0.78]
        let myKillCount: Int = frame.won ? 5 : 2
        /// 내가 맞는 시각
        let hitTimes: [Double] = frame.won ? [0.4, 0.72] : [0.5, 0.64, 0.78]
        let hitDamage: [Int] = frame.won ? [28, 25] : [36, 34, 30]
        let dead: Bool = !frame.won && t >= 0.78

        // 지금 겨누는 곳: 다음 적이 나오는 자리로 조준이 옮겨 간다
        var aim: CGPoint = pt(195, 128)
        var previous: CGPoint = pt(195, 128)
        for index in 0..<5 {
            let target = spots[order[index]]
            let move: Double = ease((t - (killTimes[index] - 0.11)) / 0.07)
            aim = mix(previous, target, move)
            if t < killTimes[index] + 0.03 { break }
            previous = target
        }
        let swayX: Double = sin(time * 1.7) * 2.2
        let swayY: Double = cos(time * 2.3) * 1.4
        let world = moved(x: 195 - Double(aim.x) + swayX, y: 128 - Double(aim.y) + swayY + (dead ? 26 : 0), rotate: dead ? -7 : 0)

        // 하늘과 먼 건물
        world.rect(-200, -120, 790, 300, fill: Color(hex: 0x8FD3F4))
        for index in 0..<7 {
            let x: Double = -160 + Double(index) * 105
            let h: Double = 30 + world.hash(index + 3) * 40
            world.rect(x, 62 - h, 70, h + 10, fill: Color(hex: 0xC8B79A))
        }
        // 바닥
        world.poly([pt(-200, 290), pt(60, 170), pt(330, 170), pt(590, 290), pt(590, 400), pt(-200, 400)], fill: Color(hex: 0xE2CFA4))
        for index in 0..<7 {
            let x: Double = 60 + Double(index) * 45
            let far: Double = 195 + (x - 195) * 3.2
            world.segment(x, 170, far, 300, color: Color(hex: 0xC9B48A), width: 2)
        }
        // 양옆 벽
        world.poly([pt(-200, -70), pt(60, 62), pt(60, 170), pt(-200, 290)], fill: Color(hex: 0xB09B74), line: 3)
        world.poly([pt(590, -70), pt(330, 62), pt(330, 170), pt(590, 290)], fill: Color(hex: 0x9C8864), line: 3)
        world.poly([pt(-110, 6), pt(-30, 42), pt(-30, 120), pt(-110, 110)], fill: Color(hex: 0x3A3350), line: 3)
        // 정면 벽, 문, 창문
        world.rect(60, 62, 270, 108, fill: Color(hex: 0xC9B48A), line: 3)
        world.rect(60, 62, 270, 10, fill: Color(hex: 0xA8936D))
        world.rect(174, 92, 42, 78, radius: 3, fill: Color(hex: 0x2A2233), line: 3)
        world.rect(246, 86, 40, 26, radius: 3, fill: Color(hex: 0x2A2233), line: 3)
        world.label("A", x: 100, y: 108, size: 34, color: Theme.red.opacity(0.85))
        world.segment(84, 130, 116, 130, color: Theme.red.opacity(0.7), width: 4)

        // 적 (가림막보다 먼저 그려서 몸이 가려지게)
        var feed: [Bool] = [] // true = 내가 처치
        for index in 0..<5 {
            let spot = spots[order[index]]
            let at: Double = killTimes[index]
            if index < myKillCount {
                let appear: Double = clamp((t - (at - 0.1)) / 0.05)
                let fall: Double = clamp((t - at) / 0.07)
                soldier(world, x: Double(spot.x), y: Double(spot.y), appear: appear, fall: fall, firing: false)
                if t >= at { feed.append(true) }
            } else if index < 4 {
                // 내가 못 잡은 적은 남아서 나를 쏜다
                let appear: Double = clamp((t - (at - 0.08)) / 0.05)
                var firing: Bool = false
                for hit in hitTimes where t >= hit && t < hit + 0.05 { firing = true }
                soldier(world, x: Double(spot.x), y: Double(spot.y), appear: appear, fall: 0, firing: firing)
            }
        }
        if dead { feed.append(false) }

        // 가림막: 기둥과 상자
        world.rect(92, 92, 24, 78, fill: Color(hex: 0xA8936D), line: 3)
        world.rect(250, 146, 48, 40, radius: 3, fill: Color(hex: 0x9B6B3D), line: 3)
        world.segment(254, 150, 294, 182, color: ink.opacity(0.5), width: 2.5)
        world.segment(294, 150, 254, 182, color: ink.opacity(0.5), width: 2.5)
        world.rect(-40, 200, 110, 90, radius: 4, fill: Color(hex: 0x8A5E34), line: 4)
        world.segment(-34, 206, 64, 284, color: ink.opacity(0.5), width: 3)

        // 내 사격
        var firing: Bool = false
        for index in 0..<myKillCount where t >= killTimes[index] - 0.012 && t < killTimes[index] + 0.03 { firing = true }
        if !frame.won {
            // 조준이 늦어 빗나가는 사격
            for miss in [0.47, 0.6, 0.72] where t >= miss && t < miss + 0.03 { firing = true }
        }
        let kick: Double = firing ? 1 : 0
        if !dead {
            if firing {
                segment(220, 198, 195 + sin(time * 40) * 3, 128, color: Theme.yellow.opacity(0.9), width: 2.5)
            }
            // 총
            let gun = moved(x: 320 + kick * 5, y: 262 + kick * 6 + sin(time * 2) * 1.5, rotate: 28)
            gun.rect(-8, -2, 80, 38, radius: 12, fill: Color(hex: 0x3A3F5C), line: 3)
            gun.rect(-112, -10, 48, 10, radius: 3, fill: Color(hex: 0x2B2F45), line: 3)
            gun.rect(-72, -17, 98, 25, radius: 5, fill: Color(hex: 0x4B5068), line: 3)
            gun.rect(-62, -26, 11, 10, radius: 2, fill: Color(hex: 0x2B2F45), line: 2.5)
            gun.rect(-30, 6, 15, 28, radius: 3, fill: Color(hex: 0x2B2F45), line: 3)
            gun.dot(-6, 6, r: 10, fill: skin, line: 3)
            if firing { spark(220, 198, r: 17, color: Theme.yellow) }
            // 조준선
            let gap: Double = 5 + kick * 4
            for (dx, dy) in [(1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0)] {
                segment(195 + dx * gap, 128 + dy * gap, 195 + dx * (gap + 7), 128 + dy * (gap + 7), color: ink, width: 4)
                segment(195 + dx * gap, 128 + dy * gap, 195 + dx * (gap + 7), 128 + dy * (gap + 7), color: Theme.mint, width: 2)
            }
        }

        // 체력
        var health: Int = 100
        var flash: Double = 0
        for (index, hit) in hitTimes.enumerated() where t >= hit {
            health -= hitDamage[index]
            flash = max(flash, 1 - (t - hit) / 0.07)
        }
        health = max(health, 0)
        if flash > 0 { rect(0, 0, 390, 270, fill: Theme.red.opacity(0.38 * flash)) }
        if dead {
            rect(0, 0, 390, 270, fill: ink.opacity(0.5))
            label("전사", x: 195, y: 120, size: 40, color: Theme.red)
        } else if frame.won, t > 0.86 {
            label("라운드 승리", x: 195, y: 66, size: 26, color: Theme.yellow)
        }

        // 남은 인원과 시간
        let foeAlive: Int = 5 - feed.filter { $0 }.count
        let myAlive: Int = frame.won ? 5 - Int(t * 2.2) : max(5 - Int(t * 6.3), dead ? 0 : 1)
        plate(118, 6, 154, 22)
        for index in 0..<5 {
            dot(130 + Double(index) * 9, 17, r: 3.4, fill: index < myAlive ? mine : Color(hex: 0x4A4660), line: 0)
            dot(260 - Double(index) * 9, 17, r: 3.4, fill: index < foeAlive ? rival : Color(hex: 0x4A4660), line: 0)
        }
        let left: Int = max(100 - Int(t * 70), 0)
        text("\(left / 60):" + (left % 60 < 10 ? "0" : "") + "\(left % 60)", x: 195, y: 17, size: 12, color: .white)
        // 처치 기록
        for (index, mineKill) in feed.suffix(3).enumerated() {
            let y: Double = 10 + Double(index) * 17
            plate(318, y, 64, 14)
            rect(324, y + 3, 8, 8, radius: 2, fill: mineKill ? mine : rival)
            segment(338, y + 7, 360, y + 7, color: .white, width: 2)
            segment(354, y + 4, 360, y + 7, color: .white, width: 2)
            rect(368, y + 3, 8, 8, radius: 2, fill: mineKill ? rival : mine)
        }
        // 미니맵
        rect(8, 8, 50, 44, radius: 5, fill: ink)
        rect(11, 11, 44, 38, radius: 3, fill: Color(hex: 0x3A405E))
        rect(26, 11, 4, 16, fill: ink)
        rect(38, 30, 4, 19, fill: ink)
        dot(18, 40, r: 2.6, fill: mine, line: 0)
        poly([pt(18, 33), pt(21, 38), pt(15, 38)], fill: mine)
        for index in 0..<foeAlive where index < 3 {
            dot(46 - Double(index) * 5, 18 + Double(index) * 6, r: 2.2, fill: rival, line: 0)
        }
        // 체력과 탄약
        plate(10, 194, 84, 24)
        segment(22, 200, 22, 212, color: Theme.mint, width: 4)
        segment(16, 206, 28, 206, color: Theme.mint, width: 4)
        text("\(health)", x: 62, y: 206, size: 16, color: health > 35 ? .white : Theme.red)
        let shots: Int = Int(t * 26)
        plate(10, 168, 66, 20)
        text("\(max(30 - shots % 30, 1)) / 90", x: 43, y: 178, size: 11, color: Theme.yellow)
    }

    // MARK: - 대전 격투: 체력 바와 시간이 있는 대결 화면

    private func fighter(x: Double, lift: Double, facing: Double, color: Color, hair: Color,
                         punch: Double, kick: Double, hurt: Double, fallen: Double) {
        let body = moved(x: x - facing * hurt * 10, y: 232 - lift, rotate: -facing * (fallen * 84 + hurt * 12))
        // 그림자는 기울지 않게 따로
        oval(x, 234, rx: 24, ry: 5, fill: ink.opacity(0.35))
        // 뒷다리
        body.segment(-facing * 6, -34, -facing * 13, -2, color: ink, width: 12)
        body.dot(-facing * 14, 0, r: 6.5, fill: .white, line: 2.5)
        // 앞다리 (차기)
        let footX: Double = facing * (11 + kick * 40)
        let footY: Double = -2 - kick * 44
        body.segment(facing * 5, -34, footX, footY, color: ink, width: 12)
        body.dot(footX, footY, r: 6.5, fill: .white, line: 2.5)
        // 뒤쪽 팔
        body.segment(-facing * 9, -70, -facing * 1, -58, color: ink, width: 10)
        body.dot(-facing * 1, -58, r: 6, fill: color, line: 2.5)
        // 도복과 띠
        body.rect(-15, -80, 30, 48, radius: 9, fill: color, line: 3.5)
        body.segment(-facing * 6, -79, facing * 5, -52, color: Color.white.opacity(0.85), width: 3)
        body.rect(-15, -47, 30, 7, fill: ink)
        body.segment(-facing * 4, -42, -facing * 12, -30, color: ink, width: 4)
        // 머리와 머리카락
        body.dot(facing * 2, -96, r: 16, fill: skin, line: 3.5)
        body.poly([pt(-15 + facing * 2, -98), pt(-13 + facing * 2, -116), pt(-5 + facing * 2, -109), pt(1 + facing * 2, -121),
                   pt(7 + facing * 2, -109), pt(15 + facing * 2, -115), pt(15 + facing * 2, -99), pt(facing * 2, -104)], fill: hair, line: 3)
        body.dot(facing * 9, -94, r: 2.6, fill: ink, line: 0)
        if hurt > 0.3 { body.segment(facing * 5, -86, facing * 12, -84, color: ink, width: 2.5) }
        // 앞쪽 팔 (지르기)
        let fistX: Double = facing * (17 + punch * 36)
        let fistY: Double = -76 + punch * 9
        body.segment(facing * 8, -70, fistX, fistY, color: ink, width: 11)
        body.dot(fistX, fistY, r: 7.5, fill: color, line: 3)
    }

    func fighting() {
        let t: Double = frame.t
        let time: Double = frame.time
        // 해 질 녘 거리
        rect(0, 0, 390, 270, fill: Color(hex: 0x2B1F5E))
        rect(0, 80, 390, 110, fill: Color(hex: 0x7A3B7A).opacity(0.55))
        dot(294, 116, r: 46, fill: Color(hex: 0xFF8A3D), line: 0)
        dot(294, 116, r: 35, fill: Color(hex: 0xFFB84D), line: 0)
        for index in 0..<9 {
            let x: Double = Double(index) * 46 - 12
            let h: Double = 46 + hash(index + 50) * 62
            rect(x, 184 - h, 40, h, fill: Color(hex: 0x1F1647))
            for window in 0..<3 where hash(index * 7 + window) > 0.45 {
                rect(x + 7 + Double(window % 2) * 16, 184 - h + 10 + Double(window) * 14, 8, 7, fill: Theme.yellow.opacity(0.75))
            }
        }
        // 구경꾼과 울타리
        for index in 0..<16 {
            let bob: Double = sin(time * 4 + Double(index) * 1.4) * 2.5
            dot(6 + Double(index) * 25.5, 172 + (index % 2 == 0 ? 0 : 4) + bob, r: 9, fill: Color(hex: 0x120B2E), line: 0)
        }
        rect(0, 178, 390, 8, fill: Color(hex: 0x120B2E))
        // 바닥
        rect(0, 186, 390, 84, fill: Color(hex: 0x6B4A8F))
        for index in 0..<11 {
            let x: Double = Double(index) * 39
            segment(x, 186, 195 + (x - 195) * 1.7, 270, color: ink.opacity(0.22), width: 2)
        }
        segment(0, 186, 390, 186, color: ink, width: 4)
        segment(0, 212, 390, 212, color: ink.opacity(0.18), width: 2)

        // 여섯 번의 공격: 지는 쪽이 네 대, 이기는 쪽이 두 대. 마지막은 이긴 쪽의 필살기.
        let hits: Int = 6
        let slot: Double = 0.8 / Double(hits)
        let first: Int = 1 + Int(rnd(1) * 2)
        let second: Int = 3 + Int(rnd(2) * 2)
        var myHealth: Double = 1
        var foeHealth: Double = 1
        var myLunge: Double = 0, foeLunge: Double = 0
        var myPunch: Double = 0, foePunch: Double = 0
        var myKick: Double = 0, foeKick: Double = 0
        var myHurt: Double = 0, foeHurt: Double = 0
        var impact: CGPoint? = nil
        var combo: Int = 0
        var comboMine: Bool = true
        var comboShown: Bool = false
        var ball: CGPoint? = nil
        var lastAttackerMine: Bool? = nil
        var run: Int = 0
        for index in 0..<hits {
            let at: Double = 0.08 + slot * Double(index)
            let onWinner: Bool = index == first || index == second
            let hitsMe: Bool = onWinner == frame.won
            let special: Bool = index == hits - 1
            let kicking: Bool = index % 3 == 1
            if t >= at {
                let damage: Double = onWinner ? 0.22 : 0.25
                if hitsMe { myHealth -= damage } else { foeHealth -= damage }
                run = lastAttackerMine == !hitsMe ? run + 1 : 1
                lastAttackerMine = !hitsMe
                if t < at + slot * 0.7 {
                    combo = run
                    comboMine = !hitsMe
                    comboShown = true
                }
            }
            let local: Double = (t - at) / slot
            if special {
                // 기를 모아 쏜다
                if local > -0.8, local < 0.3 {
                    if hitsMe { foePunch = 1 } else { myPunch = 1 }
                    if local < 0 {
                        let p: Double = (local + 0.8) / 0.8
                        let fromX: Double = hitsMe ? 252 - 50 : 138 + 50
                        let toX: Double = hitsMe ? 138 + 12 : 252 - 12
                        ball = pt(lerp(fromX, toX, p), 160)
                    } else {
                        impact = pt(hitsMe ? 146 : 244, 160)
                        if hitsMe { myHurt = 1 } else { foeHurt = 1 }
                    }
                }
            } else if local > -0.45, local < 0.45 {
                let amount: Double = 1 - abs(local) / 0.45
                if hitsMe {
                    foeLunge = amount
                    if kicking { foeKick = amount } else { foePunch = amount }
                    if local >= 0 { myHurt = amount }
                } else {
                    myLunge = amount
                    if kicking { myKick = amount } else { myPunch = amount }
                    if local >= 0 { foeHurt = amount }
                }
                if local >= 0, local < 0.3 {
                    impact = pt(hitsMe ? 150 : 240, kicking ? 190 : 162)
                }
            }
        }
        myHealth = max(myHealth, 0)
        foeHealth = max(foeHealth, 0)
        let knockout: Double = clamp((t - (0.08 + slot * 5)) / 0.1)
        let bounce: Double = abs(sin(time * 5)) * 3
        let myX: Double = 138 + myLunge * 52
        let foeX: Double = 252 - foeLunge * 52
        fighter(x: myX, lift: knockout > 0 ? 0 : bounce, facing: 1, color: mine, hair: Color(hex: 0x2A1E5C),
                punch: myPunch, kick: myKick, hurt: frame.won ? myHurt : max(myHurt, 0) * (1 - knockout),
                fallen: frame.won ? 0 : knockout)
        fighter(x: foeX, lift: knockout > 0 ? 0 : 3 - bounce, facing: -1, color: rival, hair: Color(hex: 0x4A1F1F),
                punch: foePunch, kick: foeKick, hurt: frame.won ? max(foeHurt, 0) * (1 - knockout) : foeHurt,
                fallen: frame.won ? knockout : 0)
        if let ball {
            let x = Double(ball.x)
            dot(x, 160, r: 15, fill: Theme.cyan.opacity(0.45), line: 0)
            dot(x, 160, r: 10, fill: .white, line: 0)
            ring(x, 160, rx: 13 + sin(time * 20) * 2, ry: 13 + sin(time * 20) * 2, color: Theme.yellow, width: 3)
        }
        if let impact {
            spark(Double(impact.x), Double(impact.y), r: 17, color: Theme.yellow)
        }

        // 체력 바, 시간, 라운드 표시
        rect(12, 9, 162, 20, radius: 5, fill: ink)
        rect(216, 9, 162, 20, radius: 5, fill: ink)
        let width: Double = 156
        rect(15, 12, width, 14, radius: 3, fill: Color(hex: 0x5A2B3B))
        rect(219, 12, width, 14, radius: 3, fill: Color(hex: 0x5A2B3B))
        if myHealth > 0.01 {
            rect(15 + width * (1 - myHealth), 12, width * myHealth, 14, radius: 3, fill: myHealth > 0.3 ? Theme.yellow : Theme.red)
        }
        if foeHealth > 0.01 {
            rect(219, 12, width * foeHealth, 14, radius: 3, fill: foeHealth > 0.3 ? Theme.yellow : Theme.red)
        }
        dot(195, 19, r: 18, fill: ink, line: 0)
        ring(195, 19, rx: 15, ry: 15, color: Theme.yellow, width: 2)
        text("\(max(99 - Int(t * 62), 0))", x: 195, y: 19, size: 16, color: .white)
        text("1P", x: 24, y: 39, size: 11, color: mine)
        text("2P", x: 366, y: 39, size: 11, color: rival)
        for index in 0..<frame.setsToWin {
            dot(166 - Double(index) * 12, 38, r: 4, fill: index < frame.myScore ? Theme.yellow : Color(hex: 0x4A4660), line: 1.5)
            dot(224 + Double(index) * 12, 38, r: 4, fill: index < frame.theirScore ? Theme.yellow : Color(hex: 0x4A4660), line: 1.5)
        }
        // 기 게이지
        let myGauge: Double = clamp(t * (frame.won ? 1.3 : 0.8))
        let foeGauge: Double = clamp(t * (frame.won ? 0.8 : 1.3))
        rect(12, 208, 74, 9, radius: 4, fill: ink)
        rect(304, 208, 74, 9, radius: 4, fill: ink)
        rect(14, 210, 70 * myGauge, 5, radius: 2, fill: Theme.cyan)
        rect(376 - 70 * foeGauge, 210, 70 * foeGauge, 5, radius: 2, fill: Theme.cyan)

        if comboShown, combo >= 2, knockout == 0 {
            label("\(combo) HIT", x: comboMine ? 70 : 320, y: 76, size: 24, color: Theme.orange)
        }
        if knockout > 0.3 {
            label("K.O.", x: 195, y: 96, size: 50, color: Theme.yellow)
        }
    }
}
