import Foundation

/// 골드로 살 수 있는 것들
public enum Upgrade: Hashable, Sendable {
    case stat(Stat)
    case gear(Stat)
    case stream
    case sponsor
    /// 연습 강도 (탭 수입)
    case tap
    /// 자동 연습 (자동 탭)
    case autoTap
}

public struct Opponent: Equatable, Sendable {
    public let name: String
    public let power: Double
    public let isFinal: Bool
    public let setsToWin: Int
}

public struct MatchResult: Equatable, Sendable {
    public let opponent: Opponent
    /// 세트별 승패 (true = 내가 이김)
    public let sets: [Bool]
    /// 세트별 한 줄 중계
    public let lines: [String]
    public let won: Bool
    public let prize: Double
    public let fans: Double
    /// 이 승리로 다음 리그로 올라갔는가
    public let promoted: Bool
    /// 월드 챔피언십 우승인가
    public let championship: Bool
}

/// 특성 효과를 종류별로 곱해 둔 값 (모두 1에서 시작)
struct TraitTotals {
    var stats = Array(repeating: 1.0, count: Stat.allCases.count)
    var power = 1.0
    var tap = 1.0
    var autoTap = 1.0
    var salary = 1.0
    var stream = 1.0
    var prize = 1.0
    var fans = 1.0
    var trainingCost = 1.0
}

/// 게임의 모든 진행 상태. UI와 시계에 의존하지 않아 리눅스에서도 테스트할 수 있다.
public struct GameState: Codable, Equatable, Sendable {
    public var started = false
    public var nickname = ""
    public var discipline: Discipline = .moba
    public var gold = 0.0
    public var fans = 0.0
    /// `Stat.rawValue` 순서. 1부터 시작한다.
    public var statLevels = Array(repeating: 1, count: Stat.allCases.count)
    public var gearLevels = Array(repeating: 0, count: Stat.allCases.count)
    public var streamLevel = 0
    public var sponsorLevel = 0
    public var tapLevel = 0
    public var autoTapLevel = 0
    /// 광고 부스트가 남은 시간 (초)
    public var boostSeconds = 0.0
    /// 이번 선수가 고른 특성 (`Trait.id`, 고른 순서)
    public var traits: [String] = []
    /// 골라야 할 특성 세 장. 비어 있으면 고를 것이 없다.
    public var traitOffer: [String] = []
    /// 종목(`Discipline.rawValue`)별 마스터리. 은퇴해도 남는다.
    public var mastery: [String: Int] = [:]
    public var gender: Gender = .male
    /// 산 꾸미기 아이템 (`Cosmetic.id`). 은퇴해도 남는다.
    public var ownedCosmetics: [String] = []
    /// 부위(`CosmeticSlot.rawValue`)별로 착용한 아이템
    public var equippedCosmetics: [String: String] = [:]
    /// 지금 상대할 차례인 스테이지 (0부터)
    public var stage = 0
    /// 은퇴로 쌓은 명성
    public var legacy = 0
    public var retirements = 0
    public var wins = 0
    public var losses = 0
    public var titles = 0
    public var bestStage = 0
    public var totalGold = 0.0
    /// 마지막으로 저장한 시각 (1970년 기준 초). 방치 보상 계산에 쓴다.
    public var lastSeen: Double?

    public init() {}

    // 나중에 항목이 늘어도 옛 저장 데이터를 읽을 수 있게 빠진 키는 기본값으로 둔다.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func value<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback
        }
        let base = GameState()
        started = value(.started, base.started)
        nickname = value(.nickname, base.nickname)
        discipline = value(.discipline, base.discipline)
        gold = value(.gold, base.gold)
        fans = value(.fans, base.fans)
        statLevels = Self.padded(value(.statLevels, base.statLevels), fill: 1)
        gearLevels = Self.padded(value(.gearLevels, base.gearLevels), fill: 0)
        streamLevel = value(.streamLevel, base.streamLevel)
        sponsorLevel = value(.sponsorLevel, base.sponsorLevel)
        tapLevel = max(0, value(.tapLevel, base.tapLevel))
        autoTapLevel = min(max(0, value(.autoTapLevel, base.autoTapLevel)), Balance.autoTapMaxLevel)
        boostSeconds = min(max(0, value(.boostSeconds, base.boostSeconds)), Balance.boostMaxSeconds)
        traits = value(.traits, base.traits).filter { Trait.find($0) != nil }
        traitOffer = value(.traitOffer, base.traitOffer).filter { Trait.find($0) != nil }
        mastery = value(.mastery, base.mastery)
        gender = value(.gender, base.gender)
        ownedCosmetics = value(.ownedCosmetics, base.ownedCosmetics).filter { Cosmetic.find($0) != nil }
        equippedCosmetics = value(.equippedCosmetics, base.equippedCosmetics)
        stage = max(0, value(.stage, base.stage))
        legacy = value(.legacy, base.legacy)
        retirements = value(.retirements, base.retirements)
        wins = value(.wins, base.wins)
        losses = value(.losses, base.losses)
        titles = value(.titles, base.titles)
        bestStage = value(.bestStage, base.bestStage)
        totalGold = value(.totalGold, base.totalGold)
        lastSeen = value(.lastSeen, base.lastSeen)
    }

    private static func padded(_ levels: [Int], fill: Int) -> [Int] {
        let count = Stat.allCases.count
        let fixed = levels.prefix(count).map { max(fill, $0) }
        return fixed + Array(repeating: fill, count: count - fixed.count)
    }

    // MARK: 시작

    public mutating func start(nickname: String, discipline: Discipline) {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        self.nickname = trimmed.isEmpty ? "신인" : String(trimmed.prefix(12))
        self.discipline = discipline
        started = true
    }

    // MARK: 능력치와 전투력

    public func level(_ stat: Stat) -> Int { statLevels[stat.rawValue] }
    public func gearLevel(_ stat: Stat) -> Int { gearLevels[stat.rawValue] }

    /// 장비와 레벨 보너스를 반영한 능력치 값
    public func value(_ stat: Stat) -> Double {
        value(stat, totals: traitTotals)
    }

    private func value(_ stat: Stat, totals: TraitTotals) -> Double {
        Balance.statValue(level: level(stat))
            * (1 + Balance.gearBonusPerLevel * Double(gearLevel(stat)))
            * totals.stats[stat.rawValue]
    }

    public var powerMultiplier: Double { powerMultiplier(totals: traitTotals) }

    private func powerMultiplier(totals: TraitTotals) -> Double {
        (1 + Balance.legacyPowerBonus * Double(legacy))
            * totals.power
            * (isAllRounder ? 1 + Balance.allRounderPowerBonus : 1)
    }

    // MARK: 특성과 마스터리

    var traitTotals: TraitTotals {
        var totals = TraitTotals()
        for id in traits {
            guard let trait = Trait.find(id) else { continue }
            switch trait.effect {
            case .stat(let stat, let value): totals.stats[stat.rawValue] *= 1 + value
            case .power(let value): totals.power *= 1 + value
            case .tap(let value): totals.tap *= 1 + value
            case .autoTap(let value): totals.autoTap *= 1 + value
            case .salary(let value): totals.salary *= 1 + value
            case .stream(let value): totals.stream *= 1 + value
            case .prize(let value): totals.prize *= 1 + value
            case .fans(let value): totals.fans *= 1 + value
            case .trainingDiscount(let value): totals.trainingCost *= 1 - value
            }
        }
        return totals
    }

    /// 이번 선수가 고른 특성
    public var chosenTraits: [Trait] { traits.compactMap(Trait.find) }

    /// 지금 골라야 하는 특성 세 장 (없으면 빈 배열)
    public var offeredTraits: [Trait] { traitOffer.compactMap(Trait.find) }

    /// 고를 특성 세 장을 뽑아 둔다. 이미 뽑아 둔 것이 있으면 그대로 둔다.
    public mutating func offerTraits() {
        guard traitOffer.isEmpty else { return }
        let seed = UInt64(retirements) &* 1_000_003 &+ UInt64(traits.count) &* 7919 &+ UInt64(stage) &* 31
            &+ UInt64(Discipline.allCases.firstIndex(of: discipline) ?? 0)
        traitOffer = Trait.offer(for: discipline, seed: seed).map(\.id)
    }

    /// 뽑아 둔 세 장 중 하나를 고른다.
    @discardableResult
    public mutating func chooseTrait(_ id: String) -> Bool {
        guard traitOffer.contains(id) else { return false }
        traits.append(id)
        traitOffer = []
        return true
    }

    public func mastery(of discipline: Discipline) -> Int { max(0, mastery[discipline.rawValue] ?? 0) }

    private func masteryMultiplier(_ discipline: Discipline) -> Double {
        1 + discipline.masteryBonusPerPoint * Double(mastery(of: discipline))
    }

    /// 네 종목을 모두 한 번 이상 은퇴까지 키웠는가
    public var isAllRounder: Bool { Discipline.allCases.allSatisfy { mastery(of: $0) > 0 } }

    /// 지금 은퇴하면 이번 종목에 쌓이는 마스터리
    public var masteryGain: Int { canRetire ? max(1, stage / Balance.stagesPerTier - 1) : 0 }

    public var power: Double {
        let totals = traitTotals
        return Stat.allCases.reduce(0.0) { $0 + discipline.weight($1) * value($1, totals: totals) } * powerMultiplier(totals: totals)
    }

    // MARK: 리그

    public var tier: Tier {
        Tier(rawValue: min(stage / Balance.stagesPerTier, Tier.allCases.count - 1)) ?? .worlds
    }

    /// 월드 챔피언십을 몇 번째 치르는 중인가 (1부터). 그 전 단계에서는 0.
    public var worldsSeason: Int {
        let first = (Tier.allCases.count - 1) * Balance.stagesPerTier
        return stage < first ? 0 : (stage - first) / Balance.stagesPerTier + 1
    }

    /// 현재 리그 안에서 몇 번째 상대인가 (0부터)
    public var stageInTier: Int { stage % Balance.stagesPerTier }

    public var opponent: Opponent {
        let isFinal = Balance.isFinal(stage: stage)
        return Opponent(
            name: Self.opponentName(stage: stage, team: discipline == .moba || discipline == .fps),
            power: Balance.opponentPower(stage: stage),
            isFinal: isFinal,
            setsToWin: isFinal ? 3 : 2
        )
    }

    private static let nameHeads = ["불꽃", "번개", "강철", "그림자", "폭풍", "얼음", "황금", "심해", "새벽", "붉은", "은빛", "야생"]
    private static let nameTails = ["늑대", "매", "호랑이", "용", "여우", "곰", "상어", "독수리", "표범", "까마귀", "전갈"]

    static func opponentName(stage: Int, team: Bool) -> String {
        // 스테이지마다 항상 같은 이름이 나오도록 스테이지 번호로 고른다
        let head = nameHeads[(stage * 7 + 3) % nameHeads.count]
        let tail = nameTails[(stage * 5 + 1) % nameTails.count]
        return team ? "팀 \(head)\(tail)" : "\(head)\(tail)"
    }

    public var setWinChance: Double {
        Balance.setWinChance(power: power, opponent: opponent.power)
    }

    public var matchWinChance: Double {
        Balance.matchWinChance(setChance: setWinChance, setsToWin: opponent.setsToWin)
    }

    // MARK: 수입

    public var fanMultiplier: Double { 1 + 0.05 * log2(1 + fans / 10) }

    public var boostActive: Bool { boostSeconds > 0 }

    /// 부스트를 더 쌓을 수 있는가 (가득 차면 광고를 볼 이유가 없다)
    public var canAddBoost: Bool { boostSeconds < Balance.boostMaxSeconds - 1 }

    /// 광고 한 번만큼 부스트 시간을 늘린다.
    public mutating func addBoost() {
        boostSeconds = min(boostSeconds + Balance.boostSecondsPerAd, Balance.boostMaxSeconds)
    }

    public var goldMultiplier: Double {
        (1 + Balance.sponsorBonusPerLevel * Double(sponsorLevel))
            * (1 + Balance.legacyGoldBonus * Double(legacy))
            * fanMultiplier
            * (boostActive ? Balance.boostMultiplier : 1)
    }

    public var salaryPerSecond: Double {
        Balance.salary(stage: stage) * discipline.salaryBonus * goldMultiplier
            * traitTotals.salary * masteryMultiplier(.moba)
    }

    public var streamPerSecond: Double {
        Balance.streamIncome(level: streamLevel) * goldMultiplier * traitTotals.stream
    }

    /// 가만히 있어도 들어오는 수입 (연봉 + 방송)
    public var goldPerSecond: Double { salaryPerSecond + streamPerSecond }

    public var tapMultiplier: Double { 1 + Balance.tapBonusPerLevel * Double(tapLevel) }

    public var tapGold: Double {
        (goldMultiplier + goldPerSecond * Balance.tapShare) * discipline.tapBonus * tapMultiplier
            * traitTotals.tap * masteryMultiplier(.fps)
    }

    /// 초당 자동 탭 횟수
    public var autoTapsPerSecond: Double { Balance.autoTapPerLevel * Double(autoTapLevel) * traitTotals.autoTap }

    public var autoTapPerSecond: Double { autoTapsPerSecond * tapGold }

    /// 손을 대지 않아도 초당 들어오는 총수입 (연봉 + 방송 + 자동 연습)
    public var incomePerSecond: Double { goldPerSecond + autoTapPerSecond }

    private mutating func earn(_ amount: Double) {
        gold += amount
        totalGold += amount
    }

    @discardableResult
    public mutating func tap() -> Double {
        let amount = tapGold
        earn(amount)
        return amount
    }

    /// 시간이 흐른 만큼 자동 수입을 더한다.
    @discardableResult
    public mutating func advance(seconds: Double) -> Double {
        guard seconds > 0 else { return 0 }
        // 부스트가 도중에 끝나면 남은 시간은 보통 수입으로 계산한다
        let boosted = min(seconds, boostSeconds)
        var amount = incomePerSecond * boosted
        boostSeconds -= boosted
        amount += incomePerSecond * (seconds - boosted)
        earn(amount)
        return amount
    }

    /// 보너스 골드를 그대로 더한다 (광고 보상 등).
    public mutating func grant(gold amount: Double) {
        guard amount > 0 else { return }
        earn(amount)
    }

    /// 앱을 꺼 둔 동안의 수입 (최대 8시간). 더한 금액을 돌려준다.
    @discardableResult
    public mutating func collectOffline(now: Double) -> Double {
        defer { lastSeen = now }
        guard started, let last = lastSeen, now > last else { return 0 }
        return advance(seconds: min(now - last, Balance.offlineCapSeconds))
    }

    // MARK: 구매

    public func level(of upgrade: Upgrade) -> Int {
        switch upgrade {
        case .stat(let stat): return level(stat)
        case .gear(let stat): return gearLevel(stat)
        case .stream: return streamLevel
        case .sponsor: return sponsorLevel
        case .tap: return tapLevel
        case .autoTap: return autoTapLevel
        }
    }

    public func cost(of upgrade: Upgrade) -> Double {
        switch upgrade {
        case .stat(let stat): return Balance.statCost(level: level(stat)) * traitTotals.trainingCost
        case .gear(let stat): return Balance.gearCost(level: gearLevel(stat))
        case .stream: return Balance.streamCost(level: streamLevel)
        case .sponsor: return Balance.sponsorCost(level: sponsorLevel)
        case .tap: return Balance.tapCost(level: tapLevel)
        case .autoTap: return Balance.autoTapCost(level: autoTapLevel)
        }
    }

    /// 지금 가진 골드로 `limit`번까지 살 때의 횟수와 총액
    public func purchase(of upgrade: Upgrade, limit: Int) -> (count: Int, cost: Double) {
        var copy = self
        var count = 0
        var total = 0.0
        while count < limit {
            let price = copy.cost(of: upgrade)
            guard copy.gold >= price else { break }
            copy.gold -= price
            copy.raise(upgrade)
            total += price
            count += 1
        }
        return (count, total)
    }

    private mutating func raise(_ upgrade: Upgrade) {
        switch upgrade {
        case .stat(let stat): statLevels[stat.rawValue] += 1
        case .gear(let stat): gearLevels[stat.rawValue] += 1
        case .stream: streamLevel += 1
        case .sponsor: sponsorLevel += 1
        case .tap: tapLevel += 1
        case .autoTap: autoTapLevel += 1
        }
    }

    /// 최대 `limit`번 산다. 실제로 산 횟수를 돌려준다.
    @discardableResult
    public mutating func buy(_ upgrade: Upgrade, limit: Int = 1) -> Int {
        var count = 0
        while count < limit {
            let price = cost(of: upgrade)
            guard gold >= price else { break }
            gold -= price
            raise(upgrade)
            count += 1
        }
        return count
    }

    // MARK: 경기

    /// 현재 상대와의 경기 결과를 뽑는다. 상태는 바꾸지 않으므로, 중계를 다 보여 준 뒤 `apply`로 반영할 수 있다.
    public func simulateMatch<R: RandomNumberGenerator>(using rng: inout R) -> MatchResult {
        let foe = opponent
        let chance = setWinChance
        var sets: [Bool] = []
        var lines: [String] = []
        var mine = 0
        var theirs = 0
        while mine < foe.setsToWin, theirs < foe.setsToWin {
            let won = Double.random(in: 0..<1, using: &rng) < chance
            sets.append(won)
            if won { mine += 1 } else { theirs += 1 }
            let pool = won ? discipline.winLines : discipline.loseLines
            let line = pool.randomElement(using: &rng) ?? ""
            lines.append("\(sets.count)\(discipline.setWord) \(won ? "승" : "패") · \(line)")
        }
        let won = mine > theirs
        // 져도 출전료와 응원은 조금 받는다
        let share = won ? 1.0 : 0.1
        let lastTierStart = (Tier.allCases.count - 1) * Balance.stagesPerTier
        let totals = traitTotals
        return MatchResult(
            opponent: foe, sets: sets, lines: lines, won: won,
            prize: Balance.prize(stage: stage) * discipline.prizeBonus * goldMultiplier * share
                * totals.prize * masteryMultiplier(.rts),
            fans: Balance.fans(stage: stage) * discipline.fanBonus * share
                * totals.fans * masteryMultiplier(.fighting),
            promoted: won && foe.isFinal && stage < lastTierStart,
            championship: won && foe.isFinal && stage >= lastTierStart
        )
    }

    /// 경기 결과의 보상과 승급을 반영한다.
    public mutating func apply(_ result: MatchResult) {
        if result.won {
            wins += 1
            if result.championship { titles += 1 }
            stage += 1
            bestStage = max(bestStage, stage)
        } else {
            losses += 1
        }
        earn(result.prize)
        fans += result.fans
        // 리그를 우승할 때마다 특성 하나를 고른다
        if result.promoted || result.championship { offerTraits() }
    }

    /// 현재 상대와 한 경기를 치르고 바로 반영한다.
    @discardableResult
    public mutating func playMatch<R: RandomNumberGenerator>(using rng: inout R) -> MatchResult {
        let result = simulateMatch(using: &rng)
        apply(result)
        return result
    }

    // MARK: 은퇴

    public var canRetire: Bool { stage >= Balance.retireMinStage }

    /// 지금 은퇴하면 얻는 명성
    public var legacyGain: Int { Balance.legacyGain(stage: stage) }

    /// 은퇴하고 새 선수로 다시 시작한다. 명성과 통산 기록만 남는다.
    public mutating func retire(nickname: String, discipline: Discipline) {
        guard canRetire else { return }
        var next = GameState()
        next.legacy = legacy + legacyGain
        next.retirements = retirements + 1
        next.wins = wins
        next.losses = losses
        next.titles = titles
        next.bestStage = bestStage
        next.totalGold = totalGold
        next.lastSeen = lastSeen
        next.boostSeconds = boostSeconds
        next.mastery = mastery
        next.gender = gender
        next.ownedCosmetics = ownedCosmetics
        next.equippedCosmetics = equippedCosmetics
        next.mastery[self.discipline.rawValue] = mastery(of: self.discipline) + masteryGain
        next.start(nickname: nickname, discipline: discipline)
        self = next
    }
}
