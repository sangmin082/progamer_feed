import Foundation
import Observation

/// 화면에서 재생 중인 경기
struct MatchPlayback: Equatable {
    let result: MatchResult
    /// 지금까지 공개한 세트 수
    var revealed = 0
    /// 진행 중인 세트가 시작된 시각 (중계 화면 재생 위치)
    var setStartedAt = Date()
    /// 길게 보여 주는 경기인가 (직접 누른 경기와 결승). 빨리 감기를 누르면 꺼진다.
    var slow = false

    /// 한 세트를 보여 주는 시간 (초)
    var setDuration: Double { slow ? 3.4 : 0.85 }
    /// 마지막 세트까지 다 보여 줬는가
    var finished: Bool { revealed >= result.sets.count }

    var myScore: Int { result.sets.prefix(revealed).filter { $0 }.count }
    var theirScore: Int { result.sets.prefix(revealed).filter { !$0 }.count }
    /// 가장 최근에 공개한 세트의 중계
    var line: String? { revealed > 0 ? result.lines[revealed - 1] : nil }
    var lineWon: Bool { revealed > 0 && result.sets[revealed - 1] }
}

/// 승급·우승·방치 보상 같은 큰 소식 (화면 가운데 팝업)
struct Announcement: Identifiable, Equatable {
    let id = UUID()
    let art: String
    let title: String
    let message: String
    var button = "좋아!"
    var confetti = false
    /// 광고를 보면 한 번 더 받을 수 있는 골드 (방치 보상)
    var adBonus: Double?
}

/// 경기 직후 장면 위에 찍히는 도장
struct Stamp: Identifiable, Equatable {
    let id = UUID()
    let won: Bool
}

/// 구매 단위
enum BuyAmount: Int, CaseIterable {
    case one = 1, ten = 10, max = 1000

    var label: String {
        switch self {
        case .one: return "×1"
        case .ten: return "×10"
        case .max: return "최대"
        }
    }
}

@MainActor
@Observable
final class GameModel {
    private static let saveKey = "save.v1"
    private static let autoKey = "autoMatch"

    var state: GameState
    var playback: MatchPlayback?
    /// 직전 경기 결과 (다음 경기 전까지 경기 판에 남겨 둔다)
    var lastResult: MatchResult?
    var stamp: Stamp?
    var announcement: Announcement?
    var buyAmount: BuyAmount = .one
    /// 승률이 충분하면 알아서 경기를 치른다
    var autoMatch: Bool
    var mood: Mood = .idle
    /// 손이 움직일 때마다 1씩 오른다 (탭, 자동 연습, 경기 중 타자)
    var beat = 0
    /// 경기가 끝날 때마다 1씩 오른다 (전면 광고 빈도 계산용 신호)
    var matchesFinished = 0
    /// 자동 연습이 한 번 칠 때마다 1씩 오른다 (화면에 숫자를 띄우는 신호)
    var autoPulse = 0

    @ObservationIgnored private let defaults: UserDefaults
    /// UI 테스트에서는 저장 데이터를 읽지도 쓰지도 않는다
    @ObservationIgnored private let persistent: Bool
    @ObservationIgnored private var rng = SystemRandomNumberGenerator()
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private var lastTick = Date()
    @ObservationIgnored private var sinceSave = 0.0
    @ObservationIgnored private var sinceMatch = 0.0
    @ObservationIgnored private var moodUntil = Date.distantPast
    @ObservationIgnored private var autoCarry = 0.0

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let testStage: Int? = defaults.object(forKey: "uiTestStage") != nil ? defaults.integer(forKey: "uiTestStage") : nil
        let testing = defaults.bool(forKey: "uiTestFresh") || testStage != nil
        persistent = !testing
        if testing {
            let discipline = defaults.string(forKey: "uiTestDiscipline").flatMap(Discipline.init(rawValue:)) ?? .moba
            state = testStage.map { Self.sampleState(stage: $0, discipline: discipline) } ?? GameState()
            autoMatch = false
        } else {
            if let data = defaults.data(forKey: Self.saveKey),
               let saved = try? JSONDecoder().decode(GameState.self, from: data) {
                state = saved
            } else {
                state = GameState()
            }
            autoMatch = defaults.bool(forKey: Self.autoKey)
        }
    }

    /// 스크린샷용: 해당 스테이지까지 키운 것처럼 보이는 상태
    private static func sampleState(stage: Int, discipline: Discipline) -> GameState {
        var state = GameState()
        state.start(nickname: "불꽃상민", discipline: discipline)
        state.stage = stage
        state.bestStage = stage
        state.wins = stage + stage / 3
        state.losses = stage / 3
        state.legacy = stage / 10
        state.streamLevel = stage
        state.sponsorLevel = stage / 8
        state.tapLevel = stage / 3
        state.autoTapLevel = min(stage / 4, Balance.autoTapMaxLevel)
        state.gearLevels = Array(repeating: stage / 6, count: Stat.allCases.count)
        state.mastery = stage >= 18 ? ["fps": 2, "rts": 1] : [:]
        // 지나온 리그 수만큼 특성을 골라 둔다
        for index in 0..<min(stage / Balance.stagesPerTier, 9) {
            state.offerTraits()
            let offer = state.offeredTraits
            if !offer.isEmpty { state.chooseTrait(offer[index % offer.count].id) }
        }
        state.fans = Balance.fans(stage: stage) * 30
        // 다음 상대를 넉넉히 이길 만큼 훈련해 둔다
        var level = 1
        while state.power < state.opponent.power * 1.7, level < 2000 {
            level += 1
            state.statLevels = Array(repeating: level, count: Stat.allCases.count)
        }
        state.gold = Balance.statCost(level: level) * 14
        state.totalGold = state.gold * 40
        return state
    }

    // MARK: 생명 주기

    /// 앱이 화면에 올라올 때: 방치 보상을 주고 시계를 돌린다.
    func resume() {
        guard loop == nil else { return }
        let now = Date()
        let away = state.lastSeen.map { now.timeIntervalSince1970 - $0 } ?? 0
        let earned = state.collectOffline(now: now.timeIntervalSince1970)
        if earned > 0, away >= 60, announcement == nil {
            announcement = Announcement(
                art: "icCoin",
                title: "다녀오셨어요!",
                message: "자리를 비운 동안 연봉·방송·자동 연습으로\n\(earned.short) 골드를 벌었습니다.",
                button: "받기",
                adBonus: earned
            )
        }
        lastTick = now
        loop = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(200))
                self?.tick()
            }
        }
    }

    /// 앱이 내려갈 때: 시계를 멈추고 저장한다.
    func pause() {
        guard loop != nil else { return }
        loop?.cancel()
        loop = nil
        tick()
        save()
    }

    private func tick() {
        let now = Date()
        let elapsed = min(max(now.timeIntervalSince(lastTick), 0), 2)
        lastTick = now
        guard state.started else { return }
        state.advance(seconds: elapsed)

        // 자동 연습: 수입은 advance가 이미 더했고, 여기서는 손과 숫자만 움직인다 (틱당 한 번까지)
        autoCarry = min(autoCarry + state.autoTapsPerSecond * elapsed, 2)
        var moved = false
        if autoCarry >= 1 {
            autoCarry -= 1
            autoPulse += 1
            moved = true
        }
        if playback != nil || moved {
            // 경기 중에는 손이 쉬지 않는다
            beat += 1
        }
        if playback == nil, mood != .idle, now >= moodUntil {
            mood = .idle
        }

        sinceSave += elapsed
        if sinceSave >= 5 { save() }

        sinceMatch += elapsed
        if autoMatch, playback == nil, announcement == nil, state.traitOffer.isEmpty,
           sinceMatch >= 1.8, state.matchWinChance >= 0.4 {
            startMatch()
        }
    }

    func save() {
        sinceSave = 0
        guard persistent else { return }
        state.lastSeen = Date().timeIntervalSince1970
        defaults.set(autoMatch, forKey: Self.autoKey)
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: Self.saveKey)
        }
    }

    // MARK: 행동

    func start(nickname: String, discipline: Discipline) {
        state.start(nickname: nickname, discipline: discipline)
        save()
    }

    /// 연습 한 번. 번 골드를 돌려준다.
    func tap() -> Double {
        beat += 1
        if playback == nil {
            mood = .focus
            moodUntil = Date().addingTimeInterval(0.7)
        }
        return state.tap()
    }

    func buy(_ upgrade: Upgrade) {
        if state.buy(upgrade, limit: buyAmount.rawValue) > 0 {
            Haptics.tap()
        }
    }

    /// 경기를 시작한다. 직접 누른 경기와 결승은 중계를 길게 보여 주고, 자동 경기는 짧게 넘긴다.
    func startMatch(manual: Bool = false) {
        // 특성을 고르기 전에는 다음 경기를 시작하지 않는다
        guard playback == nil, state.started, state.traitOffer.isEmpty else { return }
        let result = state.simulateMatch(using: &rng)
        lastResult = nil
        stamp = nil
        mood = .focus
        playback = MatchPlayback(result: result, slow: manual || result.opponent.isFinal)
        Task { [weak self] in
            for _ in result.sets {
                let started = Date()
                self?.playback?.setStartedAt = started
                // 도중에 빨리 감기를 누르면 남은 시간이 줄어든다
                while let duration = self?.playback?.setDuration, Date().timeIntervalSince(started) < duration {
                    try? await Task.sleep(for: .milliseconds(50))
                }
                self?.playback?.revealed += 1
            }
            try? await Task.sleep(for: .milliseconds(700))
            self?.finishMatch(result)
        }
    }

    /// 길게 보여 주던 경기를 빠르게 넘긴다
    func fastForward() {
        playback?.slow = false
    }

    private func finishMatch(_ result: MatchResult) {
        let tierBefore = state.tier
        state.apply(result)
        playback = nil
        lastResult = result
        matchesFinished += 1
        sinceMatch = 0
        mood = result.won ? .win : .lose
        moodUntil = Date().addingTimeInterval(2.2)

        let newStamp = Stamp(won: result.won)
        stamp = newStamp
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1500))
            if self?.stamp == newStamp { self?.stamp = nil }
        }

        if result.championship {
            announcement = Announcement(
                art: "icTrophy",
                title: "월드 챔피언!",
                message: "\(state.nickname) 선수가 세계 정상에 올랐습니다.\n통산 \(state.titles)번째 우승!\n다음 시즌 방어전이 기다립니다.",
                button: "특성 고르기",
                confetti: true
            )
        } else if result.promoted {
            announcement = Announcement(
                art: "icStar",
                title: "\(state.tier.name) 진출!",
                message: "\(tierBefore.name) 우승!\n이제 \(state.tier.playerTitle)입니다.\n팀 연봉 초당 +\(state.salaryPerSecond.short) 골드",
                button: "특성 고르기",
                confetti: true
            )
        }
        if result.won { Haptics.success() } else { Haptics.failure() }
        save()
    }

    /// 승급 특성 세 장 중 하나를 고른다
    func chooseTrait(_ trait: Trait) {
        guard state.chooseTrait(trait.id) else { return }
        Haptics.success()
        save()
    }

    /// 꾸미기 아이템을 착용한다 (없으면 골드로 산다)
    func wear(_ item: Cosmetic) {
        guard state.wear(item) else { return }
        Haptics.tap()
        save()
    }

    func setGender(_ gender: Gender) {
        guard state.gender != gender else { return }
        state.gender = gender
        Haptics.tap()
        save()
    }

    /// 광고 보상: 일정 시간 모든 골드 수입 2배
    func addBoost() {
        state.addBoost()
        Haptics.success()
        save()
    }

    /// 광고 보상: 방치 보상을 한 번 더 받는다
    func claimAdBonus(_ amount: Double) {
        state.grant(gold: amount)
        Haptics.success()
        save()
    }

    func retire(nickname: String, discipline: Discipline) {
        guard state.canRetire, playback == nil else { return }
        state.retire(nickname: nickname, discipline: discipline)
        lastResult = nil
        stamp = nil
        mood = .idle
        save()
    }
}
