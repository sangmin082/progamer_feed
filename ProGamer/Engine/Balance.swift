import Foundation

/// 성장 곡선과 보상 수치. 숫자만 모아 두어 밸런스를 한곳에서 고친다.
public enum Balance {
    public static let stagesPerTier = 6

    // 능력치
    public static let statBaseCost = 10.0
    public static let statCostGrowth = 1.07
    /// 레벨 1의 능력치 값과 레벨마다 늘어나는 비율
    public static let statBaseValue = 10.0
    public static let statValueGrowth = 1.035
    /// 이 레벨마다 능력치 값(과 방송 수입)이 한 번 더 뛴다
    public static let milestoneEvery = 25
    public static let milestoneBonus = 1.5
    public static let gearBonusPerLevel = 0.15
    public static let gearBaseCost = 300.0
    public static let gearCostGrowth = 1.9

    // 상대
    public static let opponentBasePower = 13.0
    public static let opponentGrowth = 1.19
    public static let finalPowerBonus = 1.25
    /// 세트 승률 곡선의 가파르기
    public static let winCurve = 3.0

    // 수입
    public static let prizeBase = 30.0
    public static let prizeGrowth = 1.10
    public static let finalPrizeBonus = 4.0
    public static let fanBase = 5.0
    public static let fanGrowth = 1.12
    public static let salaryBase = 1.5
    public static let salaryGrowthPerTier = 1.77
    public static let streamBaseIncome = 0.5
    public static let streamBaseCost = 20.0
    public static let streamCostGrowth = 1.12
    public static let sponsorBonusPerLevel = 0.25
    public static let sponsorBaseCost = 2_000.0
    public static let sponsorCostGrowth = 2.2
    /// 탭 한 번 = 초당 수입의 이 비율 + 1
    public static let tapShare = 0.25
    /// 광고 부스트: 켜져 있는 동안 모든 골드 수입에 곱한다
    public static let boostMultiplier = 2.0
    /// 광고 한 번에 늘어나는 부스트 시간 (초)
    public static let boostSecondsPerAd = 600.0
    /// 부스트를 쌓아 둘 수 있는 최대 시간 (초)
    public static let boostMaxSeconds = 1800.0
    /// 연습 강도: 레벨마다 탭 수입이 이만큼 는다
    public static let tapBonusPerLevel = 0.12
    public static let tapBaseCost = 60.0
    public static let tapCostGrowth = 1.4
    /// 자동 연습: 레벨마다 초당 자동 탭 횟수
    public static let autoTapPerLevel = 0.4
    public static let autoTapMaxLevel = 10
    public static let autoTapBaseCost = 250.0
    public static let autoTapCostGrowth = 2.0

    // 은퇴(환생)
    public static let retireMinStage = 12
    public static let legacyGoldBonus = 0.2
    public static let legacyPowerBonus = 0.1
    /// 네 종목 모두 마스터리가 1 이상이면 받는 전투력 보너스
    public static let allRounderPowerBonus = 0.15
    public static let offlineCapSeconds = 8.0 * 3600

    public static func milestoneMultiplier(level: Int) -> Double {
        pow(milestoneBonus, Double(level / milestoneEvery))
    }

    public static func statValue(level: Int) -> Double {
        statBaseValue * pow(statValueGrowth, Double(level - 1)) * milestoneMultiplier(level: level)
    }

    public static func statCost(level: Int) -> Double {
        statBaseCost * pow(statCostGrowth, Double(level - 1))
    }

    public static func gearCost(level: Int) -> Double {
        gearBaseCost * pow(gearCostGrowth, Double(level))
    }

    public static func streamCost(level: Int) -> Double {
        streamBaseCost * pow(streamCostGrowth, Double(level))
    }

    public static func sponsorCost(level: Int) -> Double {
        sponsorBaseCost * pow(sponsorCostGrowth, Double(level))
    }

    public static func tapCost(level: Int) -> Double {
        tapBaseCost * pow(tapCostGrowth, Double(level))
    }

    /// 최고 레벨이면 무한대(더 살 수 없음)
    public static func autoTapCost(level: Int) -> Double {
        level >= autoTapMaxLevel ? .infinity : autoTapBaseCost * pow(autoTapCostGrowth, Double(level))
    }

    public static func streamIncome(level: Int) -> Double {
        streamBaseIncome * Double(level) * milestoneMultiplier(level: level)
    }

    public static func isFinal(stage: Int) -> Bool {
        stage % stagesPerTier == stagesPerTier - 1
    }

    public static func opponentPower(stage: Int) -> Double {
        opponentBasePower * pow(opponentGrowth, Double(stage)) * (isFinal(stage: stage) ? finalPowerBonus : 1)
    }

    public static func prize(stage: Int) -> Double {
        prizeBase * pow(prizeGrowth, Double(stage)) * (isFinal(stage: stage) ? finalPrizeBonus : 1)
    }

    public static func fans(stage: Int) -> Double {
        fanBase * pow(fanGrowth, Double(stage)) * (isFinal(stage: stage) ? 3 : 1)
    }

    /// 리그 단계별 초당 연봉. PC방 대회는 무급이다. 월드 챔피언십 이후로도 시즌마다 오른다.
    public static func salary(stage: Int) -> Double {
        let tier = stage / stagesPerTier
        guard tier > 0 else { return 0 }
        return salaryBase * pow(salaryGrowthPerTier, Double(tier - 1))
    }

    /// 한 세트를 이길 확률
    public static func setWinChance(power: Double, opponent: Double) -> Double {
        guard power > 0, opponent > 0 else { return power > 0 ? 0.98 : 0.02 }
        let ratio = pow(power / opponent, winCurve)
        return min(0.98, max(0.02, ratio / (ratio + 1)))
    }

    /// `setsToWin`선승제에서 경기를 이길 확률
    public static func matchWinChance(setChance p: Double, setsToWin n: Int) -> Double {
        // 상대가 k세트를 딴 상태로 n번째 세트를 이기는 경우의 합
        var total = 0.0
        for k in 0..<n {
            total += binomial(n - 1 + k, k) * pow(p, Double(n)) * pow(1 - p, Double(k))
        }
        return total
    }

    private static func binomial(_ n: Int, _ k: Int) -> Double {
        guard k > 0 else { return 1 }
        var result = 1.0
        for i in 1...k { result *= Double(n - k + i) / Double(i) }
        return result
    }

    public static func legacyGain(stage: Int) -> Int {
        guard stage >= retireMinStage else { return 0 }
        return Int(pow(Double(stage) / Double(stagesPerTier), 1.6))
    }
}

/// 테스트와 재현 가능한 시뮬레이션에 쓰는 난수 생성기 (SplitMix64)
public struct SeededRNG: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// 큰 수를 만·억·조 단위로 줄여 쓴다.
public enum KoreanNumber {
    private static let units = ["", "만", "억", "조", "경", "해", "자", "양", "구", "간", "정", "재", "극"]

    public static func format(_ value: Double) -> String {
        guard value.isFinite else { return "∞" }
        if value < 0 { return "-" + format(-value) }
        if value < 10_000 {
            let whole = Int(value)
            // 작은 수는 소수 한 자리까지 보여 준다 (초당 수입 0.5 등)
            if value < 100, value != Double(whole) {
                let text = String(format: "%.1f", value)
                return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
            }
            return grouped(whole)
        }
        var scaled = value
        var index = 0
        while scaled >= 10_000, index < units.count - 1 {
            scaled /= 10_000
            index += 1
        }
        if scaled >= 10_000 { return String(format: "%.2e", value) }
        // 반올림으로 "10000.0만"이 되는 일을 막는다
        let text = scaled >= 1_000 ? String(Int(scaled)) : scaled >= 100 ? String(format: "%.1f", floor(scaled * 10) / 10) : String(format: "%.2f", floor(scaled * 100) / 100)
        return text + units[index]
    }

    private static func grouped(_ value: Int) -> String {
        let digits = String(value)
        var out = ""
        for (i, ch) in digits.enumerated() {
            if i > 0, (digits.count - i) % 3 == 0 { out.append(",") }
            out.append(ch)
        }
        return out
    }
}
