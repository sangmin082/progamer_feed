import XCTest
@testable import ProGamerCore

final class EngineTests: XCTestCase {
    private func newGame(_ discipline: Discipline = .moba) -> GameState {
        var state = GameState()
        state.start(nickname: "테스터", discipline: discipline)
        return state
    }

    func testStartTrimsNickname() {
        var state = GameState()
        state.start(nickname: "   ", discipline: .fps)
        XCTAssertEqual(state.nickname, "신인")
        XCTAssertTrue(state.started)
        state.start(nickname: "아주아주아주아주긴닉네임입니다", discipline: .fps)
        XCTAssertEqual(state.nickname.count, 12)
    }

    func testWeightsSumToOne() {
        for discipline in Discipline.allCases {
            XCTAssertEqual(discipline.weights.count, Stat.allCases.count)
            XCTAssertEqual(discipline.weights.reduce(0, +), 1, accuracy: 1e-9)
        }
    }

    func testStartingPowerIsSameForEveryDiscipline() {
        for discipline in Discipline.allCases {
            XCTAssertEqual(newGame(discipline).power, Balance.statBaseValue, accuracy: 1e-9)
        }
    }

    func testUselessStatDoesNotAddPower() {
        var state = newGame(.rts)
        state.gold = 1e9
        let before = state.power
        state.buy(.stat(.teamwork), limit: 10)
        XCTAssertEqual(state.power, before, accuracy: 1e-9)
        state.buy(.stat(.strategy), limit: 10)
        XCTAssertGreaterThan(state.power, before)
    }

    func testBuySpendsGoldAndStopsWhenBroke() {
        var state = newGame()
        state.gold = 25
        let plan = state.purchase(of: .stat(.mechanics), limit: 100)
        XCTAssertEqual(plan.count, 2) // 10 + 10.7
        XCTAssertEqual(state.buy(.stat(.mechanics), limit: 100), 2)
        XCTAssertEqual(state.level(.mechanics), 3)
        XCTAssertEqual(state.gold, 25 - plan.cost, accuracy: 1e-9)
        XCTAssertEqual(state.buy(.stat(.mechanics)), 0)
    }

    func testCostsGrowWithLevel() {
        var state = newGame()
        state.gold = 1e12
        for upgrade in [Upgrade.stat(.focus), .gear(.focus), .stream, .sponsor, .tap, .autoTap] {
            let before = state.cost(of: upgrade)
            XCTAssertEqual(state.buy(upgrade), 1)
            XCTAssertGreaterThan(state.cost(of: upgrade), before)
        }
    }

    func testIncome() {
        var state = newGame()
        XCTAssertEqual(state.goldPerSecond, 0)
        XCTAssertEqual(state.tap(), 1, accuracy: 1e-9)
        state.gold = 1e6
        state.buy(.stream, limit: 5)
        XCTAssertGreaterThan(state.goldPerSecond, 0)
        let before = state.gold
        let earned = state.advance(seconds: 10)
        XCTAssertEqual(earned, state.goldPerSecond * 10, accuracy: 1e-9)
        XCTAssertEqual(state.gold, before + earned, accuracy: 1e-9)
        XCTAssertGreaterThan(state.tapGold, 1)
    }

    func testTapUpgradeRaisesTapGold() {
        var state = newGame()
        state.gold = 1e9
        let before = state.tapGold
        XCTAssertEqual(state.buy(.tap, limit: 5), 5)
        XCTAssertEqual(state.tapGold, before * (1 + Balance.tapBonusPerLevel * 5), accuracy: 1e-9)
        XCTAssertEqual(state.tap(), state.tapGold, accuracy: 1e-9)
    }

    func testAutoTapEarnsWithoutTapping() {
        var state = newGame()
        XCTAssertEqual(state.advance(seconds: 10), 0) // 처음에는 자동 수입이 없다
        state.gold = 1e12
        XCTAssertEqual(state.buy(.autoTap, limit: 4), 4)
        XCTAssertEqual(state.autoTapsPerSecond, Balance.autoTapPerLevel * 4, accuracy: 1e-9)
        XCTAssertEqual(state.advance(seconds: 10), state.autoTapsPerSecond * state.tapGold * 10, accuracy: 1e-9)
        // 연습 강도를 올리면 자동 연습 수입도 같이 오른다
        let before = state.incomePerSecond
        state.buy(.tap)
        XCTAssertGreaterThan(state.incomePerSecond, before)

        // 최고 레벨에서 멈춘다
        state.gold = .greatestFiniteMagnitude
        state.buy(.autoTap, limit: 1000)
        XCTAssertEqual(state.autoTapLevel, Balance.autoTapMaxLevel)
        XCTAssertEqual(state.buy(.autoTap), 0)
        XCTAssertFalse(state.cost(of: .autoTap).isFinite)
        XCTAssertEqual(state.purchase(of: .autoTap, limit: 10).count, 0)
    }

    func testBoostDoublesIncomeUntilItRunsOut() {
        var state = newGame()
        state.streamLevel = 10
        let base = state.incomePerSecond
        let baseTap = state.tapGold
        XCTAssertGreaterThan(base, 0)

        state.addBoost()
        XCTAssertTrue(state.boostActive)
        XCTAssertEqual(state.boostSeconds, Balance.boostSecondsPerAd)
        XCTAssertEqual(state.incomePerSecond, base * 2, accuracy: 1e-9)
        XCTAssertEqual(state.tapGold, baseTap * 2, accuracy: 1e-9)

        // 부스트가 100초 남았을 때 300초가 흐르면 100초만 2배
        state.boostSeconds = 100
        XCTAssertEqual(state.advance(seconds: 300), base * 2 * 100 + base * 200, accuracy: 1e-6)
        XCTAssertFalse(state.boostActive)
        XCTAssertEqual(state.incomePerSecond, base, accuracy: 1e-9)

        // 최대 시간까지만 쌓인다
        for _ in 0..<10 { state.addBoost() }
        XCTAssertEqual(state.boostSeconds, Balance.boostMaxSeconds)
        XCTAssertFalse(state.canAddBoost)
    }

    func testGrantAddsGold() {
        var state = newGame()
        state.grant(gold: 500)
        XCTAssertEqual(state.gold, 500)
        XCTAssertEqual(state.totalGold, 500)
        state.grant(gold: -10)
        XCTAssertEqual(state.gold, 500)
    }

    func testPromotionOffersThreeTraitsAndChoosingAppliesOne() {
        var state = newGame(.fps)
        state.statLevels = Array(repeating: 400, count: Stat.allCases.count)
        var rng = SeededRNG(seed: 5)
        while state.stage < Balance.stagesPerTier { state.playMatch(using: &rng) }

        let offer = state.offeredTraits
        XCTAssertEqual(offer.count, 3)
        XCTAssertEqual(Set(offer.map(\.id)).count, 3)
        XCTAssertEqual(offer[0].discipline, .fps) // 첫 장은 종목 전용
        XCTAssertTrue(offer.allSatisfy { $0.discipline == nil || $0.discipline == .fps })

        // 다시 뽑아도 같은 세 장 (껐다 켜서 바꿀 수 없다)
        var again = state
        again.traitOffer = []
        again.offerTraits()
        XCTAssertEqual(again.traitOffer, state.traitOffer)

        XCTAssertFalse(state.chooseTrait("없는특성"))
        XCTAssertTrue(state.chooseTrait(offer[1].id))
        XCTAssertEqual(state.chosenTraits, [offer[1]])
        XCTAssertTrue(state.offeredTraits.isEmpty)
        XCTAssertFalse(state.chooseTrait(offer[0].id))
    }

    func testTraitEffects() {
        var state = newGame(.moba)
        state.stage = 6
        state.streamLevel = 5
        state.autoTapLevel = 2
        let before = state

        func with(_ id: String) -> GameState {
            var copy = before
            copy.traits = [id]
            return copy
        }
        XCTAssertEqual(with("shotcaller").value(.strategy), before.value(.strategy) * 1.2, accuracy: 1e-9)
        XCTAssertEqual(with("shotcaller").value(.mental), before.value(.mental), accuracy: 1e-9)
        XCTAssertEqual(with("steady").power, before.power * 1.08, accuracy: 1e-9)
        XCTAssertEqual(with("negotiator").salaryPerSecond, before.salaryPerSecond * 1.3, accuracy: 1e-9)
        XCTAssertEqual(with("streamer").streamPerSecond, before.streamPerSecond * 1.4, accuracy: 1e-9)
        XCTAssertEqual(with("macro").autoTapsPerSecond, before.autoTapsPerSecond * 1.25, accuracy: 1e-9)
        XCTAssertEqual(with("efficient").cost(of: .stat(.focus)), before.cost(of: .stat(.focus)) * 0.9, accuracy: 1e-9)
        XCTAssertEqual(with("efficient").cost(of: .gear(.focus)), before.cost(of: .gear(.focus)), accuracy: 1e-9)

        // 같은 특성을 두 번 고르면 곱으로 쌓인다
        var twice = before
        twice.traits = ["steady", "steady"]
        XCTAssertEqual(twice.power, before.power * 1.08 * 1.08, accuracy: 1e-9)
    }

    func testRetirementBuildsMasteryForThatDiscipline() {
        var state = newGame(.fps)
        XCTAssertEqual(state.masteryGain, 0)
        state.stage = 20 // 2부 리그 → 마스터리 2
        state.traits = ["steady"]
        XCTAssertEqual(state.masteryGain, 2)
        state.retire(nickname: "다음", discipline: .moba)

        XCTAssertEqual(state.mastery(of: .fps), 2)
        XCTAssertEqual(state.mastery(of: .moba), 0)
        XCTAssertTrue(state.traits.isEmpty) // 특성은 선수마다 새로
        XCTAssertFalse(state.isAllRounder)

        // FPS 마스터리는 어떤 종목 선수든 탭 수입을 올린다
        var plain = state
        plain.mastery = [:]
        XCTAssertEqual(state.tapGold, plain.tapGold * 1.2, accuracy: 1e-9)

        // 네 종목을 모두 은퇴까지 키우면 전투력 보너스
        state.mastery = ["moba": 1, "rts": 1, "fps": 2, "fighting": 1]
        XCTAssertTrue(state.isAllRounder)
        XCTAssertEqual(state.power, plain.power * (1 + Balance.allRounderPowerBonus), accuracy: 1e-9)
    }

    func testOfflineIncomeIsCapped() {
        var state = newGame()
        state.gold = 1e6
        state.buy(.stream, limit: 10)
        XCTAssertEqual(state.collectOffline(now: 1_000), 0) // 첫 실행에는 기준 시각이 없다
        let perSecond = state.goldPerSecond
        XCTAssertEqual(state.collectOffline(now: 1_600), perSecond * 600, accuracy: 1e-6)
        XCTAssertEqual(state.collectOffline(now: 1_600 + 100 * 3600), perSecond * Balance.offlineCapSeconds, accuracy: 1e-6)
        // 시계가 뒤로 가도 손해나 이득이 없다
        XCTAssertEqual(state.collectOffline(now: 5), 0)
    }

    func testWinChance() {
        XCTAssertEqual(Balance.setWinChance(power: 10, opponent: 10), 0.5, accuracy: 1e-9)
        XCTAssertGreaterThan(Balance.setWinChance(power: 20, opponent: 10), 0.85)
        XCTAssertEqual(Balance.setWinChance(power: 1e9, opponent: 1), 0.98, accuracy: 1e-9)
        XCTAssertEqual(Balance.matchWinChance(setChance: 0.5, setsToWin: 2), 0.5, accuracy: 1e-9)
        XCTAssertEqual(Balance.matchWinChance(setChance: 0.5, setsToWin: 3), 0.5, accuracy: 1e-9)
        // 2선승: p^2 (3 - 2p)
        XCTAssertEqual(Balance.matchWinChance(setChance: 0.7, setsToWin: 2), 0.49 * 1.6, accuracy: 1e-9)
        XCTAssertGreaterThan(Balance.matchWinChance(setChance: 0.7, setsToWin: 3), Balance.matchWinChance(setChance: 0.7, setsToWin: 2))
    }

    func testMatchWinAdvancesAndPays() {
        var state = newGame()
        state.statLevels = Array(repeating: 200, count: 5) // 압도적인 전투력
        var rng = SeededRNG(seed: 1)
        var promotedAt: [Int] = []
        for _ in 0..<400 where state.stage < 12 {
            let stage = state.stage
            let result = state.playMatch(using: &rng)
            XCTAssertEqual(result.sets.count, result.lines.count)
            if result.won {
                XCTAssertEqual(state.stage, stage + 1)
                XCTAssertGreaterThan(result.prize, 0)
                if result.promoted { promotedAt.append(stage) }
            }
        }
        XCTAssertEqual(state.stage, 12)
        XCTAssertEqual(promotedAt, [5, 11])
        XCTAssertEqual(state.tier, .trainee)
        XCTAssertGreaterThan(state.salaryPerSecond, 0)
        XCTAssertGreaterThan(state.fans, 0)
        XCTAssertEqual(state.bestStage, 12)
    }

    func testMatchLossKeepsStage() {
        var state = newGame()
        state.stage = 40 // 상대가 안 되는 스테이지
        var rng = SeededRNG(seed: 2)
        let result = state.playMatch(using: &rng)
        XCTAssertFalse(result.won)
        XCTAssertEqual(state.stage, 40)
        XCTAssertEqual(state.losses, 1)
        XCTAssertEqual(result.sets, [false, false])
        XCTAssertGreaterThan(result.prize, 0)
    }

    func testFinalIsBestOfFiveAndWorldsGivesTitle() {
        var state = newGame()
        state.statLevels = Array(repeating: 600, count: 5)
        state.stage = 47 // 월드 챔피언십 결승
        XCTAssertTrue(state.opponent.isFinal)
        XCTAssertEqual(state.opponent.setsToWin, 3)
        XCTAssertEqual(state.tier, .worlds)
        XCTAssertEqual(state.worldsSeason, 1)
        var rng = SeededRNG(seed: 3)
        var result = state.playMatch(using: &rng)
        while !result.won { result = state.playMatch(using: &rng) }
        XCTAssertTrue(result.championship)
        XCTAssertFalse(result.promoted)
        XCTAssertEqual(state.titles, 1)
        XCTAssertEqual(state.tier, .worlds)
        XCTAssertEqual(state.worldsSeason, 2)
    }

    func testRetireKeepsLegacyAndRecords() {
        var state = newGame()
        XCTAssertFalse(state.canRetire)
        state.retire(nickname: "x", discipline: .fps)
        XCTAssertEqual(state.nickname, "테스터") // 조건이 안 되면 아무 일도 없다

        state.stage = 24
        state.bestStage = 24
        state.wins = 30
        state.gold = 5_000
        state.statLevels = [50, 50, 50, 50, 50]
        let gain = state.legacyGain
        XCTAssertGreaterThan(gain, 0)
        state.retire(nickname: "2세대", discipline: .fighting)
        XCTAssertEqual(state.legacy, gain)
        XCTAssertEqual(state.retirements, 1)
        XCTAssertEqual(state.stage, 0)
        XCTAssertEqual(state.gold, 0)
        XCTAssertEqual(state.statLevels, [1, 1, 1, 1, 1])
        XCTAssertEqual(state.wins, 30)
        XCTAssertEqual(state.bestStage, 24)
        XCTAssertEqual(state.discipline, .fighting)
        XCTAssertGreaterThan(state.power, Balance.statBaseValue)
        XCTAssertGreaterThan(state.tapGold, 1)
    }

    func testSaveRoundTripAndOldSaves() throws {
        var state = newGame(.fps)
        state.gold = 1234.5
        state.stage = 9
        state.gearLevels[2] = 3
        let data = try JSONEncoder().encode(state)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), state)

        // 항목이 빠졌거나 배열 길이가 다른 옛 저장 데이터도 읽는다
        let old = #"{"started":true,"nickname":"옛날","discipline":"rts","gold":50,"statLevels":[3,4]}"#
        let loaded = try JSONDecoder().decode(GameState.self, from: Data(old.utf8))
        XCTAssertEqual(loaded.nickname, "옛날")
        XCTAssertEqual(loaded.statLevels, [3, 4, 1, 1, 1])
        XCTAssertEqual(loaded.gearLevels, [0, 0, 0, 0, 0])
        XCTAssertEqual(loaded.stage, 0)
    }

    func testOpponentsGetStronger() {
        var previous = 0.0
        for stage in 0..<60 where !Balance.isFinal(stage: stage) {
            XCTAssertGreaterThan(Balance.opponentPower(stage: stage), previous)
            previous = Balance.opponentPower(stage: stage)
        }
        XCTAssertEqual(GameState.opponentName(stage: 3, team: true), GameState.opponentName(stage: 3, team: true))
        XCTAssertTrue(GameState.opponentName(stage: 3, team: true).hasPrefix("팀 "))
    }

    func testKoreanNumber() {
        XCTAssertEqual(KoreanNumber.format(0), "0")
        XCTAssertEqual(KoreanNumber.format(0.5), "0.5")
        XCTAssertEqual(KoreanNumber.format(12), "12")
        XCTAssertEqual(KoreanNumber.format(5.04), "5")
        XCTAssertEqual(KoreanNumber.format(9.96), "10")
        XCTAssertEqual(KoreanNumber.format(48.26), "48.3")
        XCTAssertEqual(KoreanNumber.format(1234.7), "1,234")
        XCTAssertEqual(KoreanNumber.format(9_999.9), "9,999")
        XCTAssertEqual(KoreanNumber.format(10_000), "1.00만")
        XCTAssertEqual(KoreanNumber.format(123_456), "12.34만")
        XCTAssertEqual(KoreanNumber.format(99_999_999), "9999만")
        XCTAssertEqual(KoreanNumber.format(100_000_000), "1.00억")
        XCTAssertEqual(KoreanNumber.format(3.5e12), "3.50조")
        XCTAssertEqual(KoreanNumber.format(1.234e19), "1234경")
    }

    func testCosmeticsBuyEquipAndSurviveRetirement() throws {
        var state = GameState()
        state.start(nickname: "테스트", discipline: .moba)
        XCTAssertEqual(state.gender, .male)
        XCTAssertEqual(state.equipped(.outfit).key, "Cyan")
        let pink = try XCTUnwrap(Cosmetic.find("outfit-Pink"))
        state.gold = pink.price - 1
        XCTAssertFalse(state.wear(pink))
        XCTAssertEqual(state.equipped(.outfit).key, "Cyan")
        state.gold = pink.price + 10
        XCTAssertTrue(state.wear(pink))
        XCTAssertEqual(state.gold, 10)
        XCTAssertEqual(state.equipped(.outfit), pink)
        // 가진 것은 다시 돈이 들지 않는다
        XCTAssertTrue(state.wear(Cosmetic.basic(.outfit)))
        XCTAssertTrue(state.wear(pink))
        XCTAssertEqual(state.gold, 10)
        state.gender = .female

        let data = try JSONEncoder().encode(state)
        var loaded = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(loaded, state)
        loaded.stage = Balance.stagesPerTier * 3
        XCTAssertTrue(loaded.canRetire)
        loaded.retire(nickname: "다음", discipline: .rts)
        XCTAssertEqual(loaded.gender, .female)
        XCTAssertEqual(loaded.equipped(.outfit), pink)
    }

    func testCosmeticIdsAreUniqueAndEachSlotHasFreeDefault() {
        XCTAssertEqual(Set(Cosmetic.all.map(\.id)).count, Cosmetic.all.count)
        for slot in CosmeticSlot.allCases {
            XCTAssertEqual(Cosmetic.basic(slot).price, 0)
        }
    }
}
