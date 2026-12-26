import XCTest
@testable import ProGamerCore

/// 사람이 하듯 단순한 규칙으로 플레이하는 봇. 밸런스가 막히지 않는지 확인한다.
struct Bot {
    var state = GameState()
    var rng = SeededRNG(seed: 7)
    var clock = 0.0
    var tapsPerSecond = 3.0
    /// 리그(6스테이지 단위)에 처음 도달한 시각
    var reached: [Int: Double] = [:]

    init(discipline: Discipline, legacy: Int = 0) {
        state.legacy = legacy
        state.start(nickname: "봇", discipline: discipline)
    }

    private func powerGain(_ upgrade: Upgrade) -> Double {
        var copy = state
        copy.gold = .infinity
        copy.buy(upgrade)
        return copy.power - state.power
    }

    private func incomeGain(_ upgrade: Upgrade) -> Double {
        var copy = state
        copy.gold = .infinity
        copy.buy(upgrade)
        return income(copy) - income(state)
    }

    /// 봇이 실제로 버는 초당 수입: 자동 수입 + 손으로 치는 탭
    private func income(_ state: GameState) -> Double {
        state.incomePerSecond + tapsPerSecond * state.tapGold
    }

    private func gain(of trait: Trait) -> Double {
        var copy = state
        copy.chooseTrait(trait.id)
        return copy.power - state.power
    }

    mutating func shop() {
        while true {
            // 2분 안에 본전을 뽑는 수입 투자를 먼저 한다
            let income = [Upgrade.stream, .sponsor, .tap, .autoTap]
                .map { ($0, state.cost(of: $0) / max(incomeGain($0), 1e-9)) }
                .min { $0.1 < $1.1 }!
            if income.1 < 120 {
                if state.buy(income.0) == 0 { return }
                continue
            }
            let options = Stat.allCases.flatMap { [Upgrade.stat($0), .gear($0)] }
            let best = options.max { powerGain($0) / state.cost(of: $0) < powerGain($1) / state.cost(of: $1) }!
            if state.buy(best) == 0 { return }
        }
    }

    mutating func run(seconds: Double) {
        let end = clock + seconds
        while clock < end {
            clock += 1
            state.advance(seconds: 1)
            for _ in 0..<Int(tapsPerSecond) { state.tap() }
            shop()
            if Int(clock) % 5 == 0, state.matchWinChance >= 0.5 {
                _ = state.playMatch(using: &rng)
                // 특성은 전투력이 가장 많이 오르는 것으로, 차이가 없으면 첫 장
                if !state.offeredTraits.isEmpty {
                    let best = state.offeredTraits.max { gain(of: $0) < gain(of: $1) }!
                    state.chooseTrait(gain(of: best) > 0 ? best.id : state.offeredTraits[0].id)
                }
                let tier = state.stage / Balance.stagesPerTier
                if reached[tier] == nil { reached[tier] = clock }
            }
        }
    }
}

final class SimulationTests: XCTestCase {
    /// 첫 선수(명성 0)의 성장 속도가 너무 빠르지도, 막히지도 않는지 본다.
    func testFirstCareerPacing() {
        for discipline in Discipline.allCases {
            var bot = Bot(discipline: discipline)
            bot.run(seconds: 2 * 3600)
            let tier = bot.state.stage / Balance.stagesPerTier
            let times = bot.reached.sorted { $0.key < $1.key }.map { "T\($0.key)=\(Int($0.value / 60))분" }.joined(separator: " ")
            print("[\(discipline.rawValue)] 2시간: stage \(bot.state.stage) 초당 \(KoreanNumber.format(bot.state.incomePerSecond)) 탭Lv \(bot.state.tapLevel) 자동Lv \(bot.state.autoTapLevel) | \(times)")
            XCTAssertLessThan(bot.reached[1] ?? .infinity, 6 * 60, "\(discipline): 첫 승급이 6분 안에 와야 한다")
            XCTAssertGreaterThan(bot.reached[1] ?? 0, 45, "\(discipline): 첫 승급이 너무 빠르다")
            XCTAssertGreaterThanOrEqual(tier, 4, "\(discipline): 2시간이면 1부 리그에는 가야 한다")
            XCTAssertEqual(bot.state.titles, 0, "\(discipline): 2시간 만에 월드 챔피언이 되면 너무 쉽다")
        }
    }

    /// 은퇴로 얻은 명성이 다음 선수를 실제로 빠르게 만든다.
    func testLegacySpeedsUpNextCareer() {
        var rookie = Bot(discipline: .moba)
        var veteran = Bot(discipline: .moba, legacy: 10)
        rookie.run(seconds: 1800)
        veteran.run(seconds: 1800)
        XCTAssertGreaterThan(veteran.state.stage, rookie.state.stage)
    }

    /// 손을 대지 않아도(탭 없이) 진행이 멈추지 않는다.
    func testIdlePlayStillProgresses() {
        var bot = Bot(discipline: .rts)
        bot.tapsPerSecond = 3
        bot.run(seconds: 300)
        bot.tapsPerSecond = 0
        let before = bot.state.stage
        bot.run(seconds: 3600)
        XCTAssertGreaterThan(bot.state.stage, before)
    }
}
