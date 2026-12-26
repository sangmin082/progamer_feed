import Foundation

/// 특성이 올려 주는 것. 숫자는 늘어나는 비율(0.3 = +30%).
public enum TraitEffect: Equatable, Sendable {
    case stat(Stat, Double)
    case power(Double)
    case tap(Double)
    case autoTap(Double)
    case salary(Double)
    case stream(Double)
    case prize(Double)
    case fans(Double)
    /// 훈련 비용 할인 (0.1 = 10% 싸짐)
    case trainingDiscount(Double)
}

/// 리그를 우승할 때마다 셋 중 하나를 고르는 선수 특성. 같은 특성을 여러 번 고르면 곱으로 쌓인다.
public struct Trait: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let effect: TraitEffect
    /// 이 종목 선수에게만 나오는 특성이면 그 종목
    public let discipline: Discipline?

    public var detail: String {
        func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }
        switch effect {
        case .stat(let stat, let value): return "\(stat.name) +\(percent(value))"
        case .power(let value): return "전투력 +\(percent(value))"
        case .tap(let value): return "탭 수입 +\(percent(value))"
        case .autoTap(let value): return "자동 연습 속도 +\(percent(value))"
        case .salary(let value): return "팀 연봉 +\(percent(value))"
        case .stream(let value): return "방송 수입 +\(percent(value))"
        case .prize(let value): return "대회 상금 +\(percent(value))"
        case .fans(let value): return "팬 획득 +\(percent(value))"
        case .trainingDiscount(let value): return "훈련 비용 -\(percent(value))"
        }
    }

    public static let all: [Trait] = [
        // 누구에게나 나오는 특성
        Trait(id: "steady", name: "꾸준함의 미학", effect: .power(0.08), discipline: nil),
        Trait(id: "grinder", name: "연습 벌레", effect: .tap(0.3), discipline: nil),
        Trait(id: "macro", name: "쉬지 않는 손", effect: .autoTap(0.25), discipline: nil),
        Trait(id: "negotiator", name: "협상의 달인", effect: .salary(0.3), discipline: nil),
        Trait(id: "streamer", name: "방송 천재", effect: .stream(0.4), discipline: nil),
        Trait(id: "bigstage", name: "큰 경기 체질", effect: .prize(0.6), discipline: nil),
        Trait(id: "fanservice", name: "팬 서비스 장인", effect: .fans(0.6), discipline: nil),
        Trait(id: "efficient", name: "효율 훈련법", effect: .trainingDiscount(0.10), discipline: nil),
        // 5대5 팀 전략
        Trait(id: "shotcaller", name: "오더 담당", effect: .stat(.strategy, 0.20), discipline: .moba),
        Trait(id: "teamfight", name: "한타의 신", effect: .stat(.teamwork, 0.20), discipline: .moba),
        Trait(id: "franchise", name: "프랜차이즈 스타", effect: .salary(0.5), discipline: .moba),
        // 1대1 실시간 전략
        Trait(id: "fasthands", name: "번개 같은 손", effect: .stat(.mechanics, 0.20), discipline: .rts),
        Trait(id: "buildmaster", name: "빌드 장인", effect: .stat(.strategy, 0.20), discipline: .rts),
        Trait(id: "finalist", name: "우승 청부사", effect: .prize(1.0), discipline: .rts),
        // 택티컬 FPS
        Trait(id: "aim", name: "에임 괴물", effect: .stat(.mechanics, 0.15), discipline: .fps),
        Trait(id: "teamcall", name: "팀의 목소리", effect: .stat(.teamwork, 0.25), discipline: .fps),
        Trait(id: "aimtrainer", name: "에임 연습 중독", effect: .tap(0.3), discipline: .fps),
        // 대전 격투
        Trait(id: "combo", name: "콤보 장인", effect: .stat(.mechanics, 0.20), discipline: .fighting),
        Trait(id: "reads", name: "읽기의 달인", effect: .stat(.mental, 0.20), discipline: .fighting),
        Trait(id: "crowd", name: "관중의 사랑", effect: .fans(1.0), discipline: .fighting),
    ]

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    public static func find(_ id: String) -> Trait? { byID[id] }

    /// 고를 수 있는 세 장. 첫 장은 반드시 종목 전용 특성이다. 같은 seed면 항상 같은 세 장이 나온다
    /// (앱을 껐다 켜서 다시 뽑을 수 없게).
    public static func offer(for discipline: Discipline, seed: UInt64) -> [Trait] {
        var rng = SeededRNG(seed: seed)
        let own = all.filter { $0.discipline == discipline }
        let common = all.filter { $0.discipline == nil }
        guard let first = own.randomElement(using: &rng) else { return [] }
        let rest = (own.filter { $0 != first } + common).shuffled(using: &rng)
        return [first] + rest.prefix(2)
    }
}

/// 은퇴한 종목마다 쌓이는 영구 보너스. 어떤 종목 선수를 키우든 적용된다.
public extension Discipline {
    /// 마스터리 1당 늘어나는 비율
    var masteryBonusPerPoint: Double {
        switch self {
        case .moba, .fps: return 0.10
        case .rts, .fighting: return 0.15
        }
    }

    /// 이 종목 마스터리가 올려 주는 것
    var masteryTarget: String {
        switch self {
        case .moba: return "팀 연봉"
        case .rts: return "대회 상금"
        case .fps: return "탭 수입"
        case .fighting: return "팬 획득"
        }
    }

    func masteryText(points: Int) -> String {
        "\(masteryTarget) +\(Int((masteryBonusPerPoint * Double(points) * 100).rounded()))%"
    }
}
