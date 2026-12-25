import Foundation

/// 선수의 다섯 가지 능력치. rawValue는 `GameState.statLevels`의 인덱스로 쓴다.
public enum Stat: Int, Codable, CaseIterable, Identifiable, Sendable {
    case mechanics, strategy, mental, teamwork, focus

    public var id: Int { rawValue }

    public var name: String {
        switch self {
        case .mechanics: return "피지컬"
        case .strategy: return "전략"
        case .mental: return "멘탈"
        case .teamwork: return "팀워크"
        case .focus: return "집중력"
        }
    }

    /// 훈련 메뉴에 보이는 이름
    public var trainingName: String {
        switch self {
        case .mechanics: return "손 풀기 연습"
        case .strategy: return "리플레이 분석"
        case .mental: return "멘탈 코칭"
        case .teamwork: return "팀 스크림"
        case .focus: return "집중력 훈련"
        }
    }

    /// 이 능력치를 올려 주는 장비 이름
    public var gearName: String {
        switch self {
        case .mechanics: return "게이밍 마우스"
        case .strategy: return "전략 노트"
        case .mental: return "게이밍 의자"
        case .teamwork: return "헤드셋"
        case .focus: return "고주사율 모니터"
        }
    }

    public var symbol: String {
        switch self {
        case .mechanics: return "hand.tap.fill"
        case .strategy: return "brain.head.profile"
        case .mental: return "heart.fill"
        case .teamwork: return "person.3.fill"
        case .focus: return "scope"
        }
    }

    public var gearSymbol: String {
        switch self {
        case .mechanics: return "computermouse.fill"
        case .strategy: return "book.closed.fill"
        case .mental: return "chair.fill"
        case .teamwork: return "headphones"
        case .focus: return "display"
        }
    }
}

/// 선수가 뛰는 종목. 모두 가상의 종목이며, 종목마다 중요한 능력치와 수입 특성이 다르다.
public enum Discipline: String, Codable, CaseIterable, Identifiable, Sendable {
    case moba, rts, fps, fighting

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .moba: return "5대5 팀 전략"
        case .rts: return "1대1 실시간 전략"
        case .fps: return "택티컬 FPS"
        case .fighting: return "대전 격투"
        }
    }

    public var symbol: String {
        switch self {
        case .moba: return "shield.lefthalf.filled"
        case .rts: return "map.fill"
        case .fps: return "scope"
        case .fighting: return "figure.boxing"
        }
    }

    public var summary: String {
        switch self {
        case .moba: return "팀워크와 전략이 핵심. 팀 연봉이 50% 많다."
        case .rts: return "혼자 싸우는 두뇌 싸움. 대회 상금이 2배."
        case .fps: return "피지컬이 전부. 연습(탭) 수입이 50% 많다."
        case .fighting: return "피지컬과 멘탈의 승부. 팬이 2배로 늘어난다."
        }
    }

    /// 능력치별 전투력 비중 (합 1.0). 0인 능력치는 이 종목에서 쓸모가 없다.
    public var weights: [Double] {
        switch self {
        //              피지컬 전략  멘탈  팀워크 집중력
        case .moba:     return [0.20, 0.25, 0.15, 0.30, 0.10]
        case .rts:      return [0.30, 0.35, 0.20, 0.00, 0.15]
        case .fps:      return [0.40, 0.10, 0.15, 0.20, 0.15]
        case .fighting: return [0.35, 0.15, 0.30, 0.00, 0.20]
        }
    }

    public func weight(_ stat: Stat) -> Double { weights[stat.rawValue] }

    public var salaryBonus: Double { self == .moba ? 1.5 : 1 }
    public var prizeBonus: Double { self == .rts ? 2 : 1 }
    public var tapBonus: Double { self == .fps ? 1.5 : 1 }
    public var fanBonus: Double { self == .fighting ? 2 : 1 }

    /// 한 세트를 부르는 말
    public var setWord: String {
        switch self {
        case .moba, .rts: return "세트"
        case .fps: return "맵"
        case .fighting: return "라운드"
        }
    }

    public var winLines: [String] {
        switch self {
        case .moba: return ["한타 대승! 본진을 밀어냈다", "오브젝트를 전부 챙기며 완승", "초반 갱킹이 제대로 통했다", "후반 집중력으로 역전승"]
        case .rts: return ["초반 찌르기가 완벽하게 들어갔다", "물량으로 밀어붙여 GG를 받아냈다", "빌드 싸움에서 완승", "멀티 견제로 상대를 말려 죽였다"]
        case .fps: return ["1대3 클러치 성공!", "헤드샷 연발로 압도했다", "완벽한 사이트 장악", "연장 접전 끝에 승리"]
        case .fighting: return ["퍼펙트 승리!", "체력 한 칸 남기고 대역전", "콤보가 끝까지 들어갔다", "심리전에서 완전히 이겼다"]
        }
    }

    public var loseLines: [String] {
        switch self {
        case .moba: return ["한타에서 무너졌다", "대형 오브젝트를 뺏기고 밀렸다", "라인전부터 꼬였다", "백도어를 허용했다"]
        case .rts: return ["올인 러시를 막지 못했다", "정찰이 늦어 빌드가 갈렸다", "멀티가 전부 깨졌다", "컨트롤 싸움에서 밀렸다"]
        case .fps: return ["에임이 흔들렸다", "폭탄 설치를 막지 못했다", "상대 저격수에게 막혔다", "이코 라운드를 내줬다"]
        case .fighting: return ["가드가 뚫렸다", "구석에 몰려 그대로 패배", "기본기 싸움에서 밀렸다", "읽기 싸움에서 졌다"]
        }
    }
}

/// 리그 단계. 한 단계마다 `Balance.stagesPerTier`명의 상대가 있고 마지막 상대가 결승이다.
public enum Tier: Int, CaseIterable, Sendable {
    case pcBang, amateur, trainee, secondDivision, firstDivision, playoffs, international, worlds

    public var name: String {
        switch self {
        case .pcBang: return "PC방 대회"
        case .amateur: return "아마추어 리그"
        case .trainee: return "연습생 선발전"
        case .secondDivision: return "2부 리그"
        case .firstDivision: return "1부 리그"
        case .playoffs: return "플레이오프"
        case .international: return "국제 대회"
        case .worlds: return "월드 챔피언십"
        }
    }

    /// 이 단계에 있는 선수를 부르는 말
    public var playerTitle: String {
        switch self {
        case .pcBang: return "동네 고수"
        case .amateur: return "아마추어"
        case .trainee: return "연습생"
        case .secondDivision: return "2부 리그 선수"
        case .firstDivision: return "1부 리그 주전"
        case .playoffs: return "스타 플레이어"
        case .international: return "국가대표"
        case .worlds: return "월드 클래스"
        }
    }
}
