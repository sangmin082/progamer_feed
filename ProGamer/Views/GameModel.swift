import Foundation
import Observation

/// 화면에서 재생 중인 경기
struct MatchPlayback: Equatable {
    let result: MatchResult
    /// 지금까지 공개한 세트 수
    var revealed = 0

    var finished: Bool { revealed >= result.sets.count }
    var myScore: Int { result.sets.prefix(revealed).filter { $0 }.count }
    var theirScore: Int { result.sets.prefix(revealed).filter { !$0 }.count }
}

/// 승급·우승 같은 큰 소식
struct Announcement: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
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
    /// 직전 경기 결과 (다음 경기 전까지 경기장에 남겨 둔다)
    var lastResult: MatchResult?
    var announcement: Announcement?
    /// 꺼 둔 동안 번 골드 (알림으로 보여 준 뒤 nil)
    var offlineGold: Double?
    var buyAmount: BuyAmount = .one
    /// 승률이 충분하면 알아서 경기를 치른다
    var autoMatch: Bool

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var rng = SystemRandomNumberGenerator()
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private var lastTick = Date()
    @ObservationIgnored private var sinceSave = 0.0
    @ObservationIgnored private var sinceMatch = 0.0

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.saveKey),
           let saved = try? JSONDecoder().decode(GameState.self, from: data) {
            state = saved
        } else {
            state = GameState()
        }
        autoMatch = defaults.bool(forKey: Self.autoKey)
    }

    // MARK: 생명 주기

    /// 앱이 화면에 올라올 때: 방치 보상을 주고 시계를 돌린다.
    func resume() {
        guard loop == nil else { return }
        let now = Date()
        let away = state.lastSeen.map { now.timeIntervalSince1970 - $0 } ?? 0
        let earned = state.collectOffline(now: now.timeIntervalSince1970)
        if earned > 0, away >= 60 { offlineGold = earned }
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

        sinceSave += elapsed
        if sinceSave >= 5 { save() }

        sinceMatch += elapsed
        if autoMatch, playback == nil, announcement == nil, sinceMatch >= 1.5, state.matchWinChance >= 0.4 {
            startMatch()
        }
    }

    func save() {
        sinceSave = 0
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

    func tap() -> Double {
        state.tap()
    }

    func buy(_ upgrade: Upgrade) {
        if state.buy(upgrade, limit: buyAmount.rawValue) > 0 {
            Haptics.tap()
        }
    }

    func startMatch() {
        guard playback == nil, state.started else { return }
        let result = state.simulateMatch(using: &rng)
        lastResult = nil
        playback = MatchPlayback(result: result)
        Task { [weak self] in
            for _ in result.sets {
                try? await Task.sleep(for: .milliseconds(700))
                self?.playback?.revealed += 1
            }
            try? await Task.sleep(for: .milliseconds(500))
            self?.finishMatch(result)
        }
    }

    private func finishMatch(_ result: MatchResult) {
        let tierBefore = state.tier
        state.apply(result)
        playback = nil
        lastResult = result
        sinceMatch = 0
        if result.championship {
            announcement = Announcement(
                title: "월드 챔피언!",
                message: "\(state.nickname) 선수가 세계 정상에 올랐습니다. 통산 \(state.titles)번째 우승! 다음 시즌 방어전이 기다립니다."
            )
        } else if result.promoted {
            announcement = Announcement(
                title: "\(state.tier.name) 진출!",
                message: "\(tierBefore.name) 우승! 이제 \(state.tier.playerTitle)입니다. 팀 연봉이 초당 \(state.salaryPerSecond.short) 골드로 올랐습니다."
            )
        }
        if result.won { Haptics.success() } else { Haptics.failure() }
        save()
    }

    func retire(nickname: String, discipline: Discipline) {
        guard state.canRetire, playback == nil else { return }
        state.retire(nickname: nickname, discipline: discipline)
        lastResult = nil
        save()
    }
}
