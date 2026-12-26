import SwiftUI

struct CareerView: View {
    @Environment(GameModel.self) private var model
    @State private var retiring = false

    var body: some View {
        let state = model.state
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    ArtIcon("icTrophy", size: 30)
                    Text("선수 기록")
                        .font(.display(18))
                    Spacer()
                    Chip(text: "\(state.retirements + 1)번째 선수", size: 12)
                }
                .padding(.bottom, 6)
                record("통산 전적", "\(state.wins)승 \(state.losses)패")
                record("월드 챔피언십 우승", "\(state.titles)회")
                record("최고 기록", bestRecord(state.bestStage))
                record("통산 수입", "\(state.totalGold.short) 골드", last: true)
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .panel(radius: 18)

            traitPanel(state)
            masteryPanel(state)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    ArtIcon("icStar", size: 30)
                    Text("명성 \(state.legacy)")
                        .font(.display(18))
                    Spacer()
                    Text("수입 +\(Int(Balance.legacyGoldBonus * Double(state.legacy) * 100))% · 전투력 +\(Int(Balance.legacyPowerBonus * Double(state.legacy) * 100))%")
                        .font(.label(12))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Text("은퇴하면 성적만큼 명성과 이 종목 마스터리를 얻고, 다음 선수는 그만큼 더 빨리 큽니다. 골드·능력치·장비·특성은 처음으로 돌아가요.")
                    .font(.label(13))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    retiring = true
                } label: {
                    Text(state.canRetire ? "은퇴하기 (명성 +\(state.legacyGain) · 마스터리 +\(state.masteryGain))" : "아마추어 리그를 우승하면 은퇴할 수 있어요")
                        .font(.display(15))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                }
                .buttonStyle(ChunkyButtonStyle(fill: Theme.pink, text: .white))
                .disabled(!state.canRetire || model.playback != nil)
                .accessibilityIdentifier("retireButton")
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .panel(radius: 18)
        }
        .fullScreenCover(isPresented: $retiring) {
            StartView(
                title: "새 선수 영입",
                subtitle: "\(state.nickname) 선수는 은퇴합니다\n명성 +\(state.legacyGain) · \(state.discipline.name) 마스터리 +\(state.masteryGain)",
                buttonTitle: "은퇴하고 새로 시작",
                mastery: Dictionary(uniqueKeysWithValues: Discipline.allCases.map { item in
                    (item, state.mastery(of: item) + (item == state.discipline ? state.masteryGain : 0))
                }),
                onCancel: { retiring = false }
            ) { name, discipline in
                model.retire(nickname: name, discipline: discipline)
                retiring = false
            }
        }
    }

    /// 이번 선수가 고른 특성
    private func traitPanel(_ state: GameState) -> some View {
        let traits = state.chosenTraits
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ArtIcon("icPower", size: 30)
                Text("선수 특성")
                    .font(.display(18))
                Spacer()
                Chip(text: "\(traits.count)개", size: 12)
            }
            if traits.isEmpty {
                Text("리그를 우승할 때마다 특성 세 장 중 하나를 고릅니다. 같은 종목이라도 고르는 특성에 따라 다른 선수가 돼요.")
                    .font(.label(13))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(Array(traits.enumerated()), id: \.offset) { _, trait in
                    HStack(spacing: 8) {
                        ArtIcon(trait.art, size: 24)
                        Text(trait.name)
                            .font(.display(14))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 4)
                        Text(trait.detail)
                            .font(.label(13))
                            .foregroundStyle(Theme.good)
                            .lineLimit(1)
                    }
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .panel(radius: 18)
    }

    /// 종목별 마스터리 (은퇴해도 남는 영구 보너스)
    private func masteryPanel(_ state: GameState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ArtIcon("icCrest", size: 30)
                Text("종목 마스터리")
                    .font(.display(18))
                Spacer()
                if state.isAllRounder {
                    Chip(text: "올라운더 전투력 +\(Int(Balance.allRounderPowerBonus * 100))%", color: Theme.mint, size: 12)
                }
            }
            ForEach(Discipline.allCases) { item in
                let points = state.mastery(of: item)
                HStack(spacing: 8) {
                    ArtIcon(item.art, size: 24)
                        .saturation(points > 0 ? 1 : 0)
                        .opacity(points > 0 ? 1 : 0.5)
                    Text(item.name)
                        .font(.display(14))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    if item == state.discipline {
                        Chip(text: "현재", color: Theme.yellow, size: 10)
                            .fixedSize()
                    }
                    Spacer(minLength: 4)
                    Text(points > 0 ? "Lv.\(points) · \(item.masteryText(points: points))" : "은퇴하면 \(item.masteryTarget) 증가")
                        .font(.label(13))
                        .foregroundStyle(points > 0 ? Theme.good : Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            Text(state.isAllRounder
                 ? "마스터리는 어떤 종목 선수를 키우든 계속 적용됩니다."
                 : "그 종목 선수로 은퇴하면 쌓이고, 어떤 종목을 키우든 적용됩니다. 네 종목을 모두 채우면 전투력 +\(Int(Balance.allRounderPowerBonus * 100))%.")
                .font(.label(12))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .panel(radius: 18)
    }

    private func record(_ title: String, _ value: String, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .font(.label(14))
                    .foregroundStyle(Theme.muted)
                Spacer()
                Text(value)
                    .font(.display(15))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.vertical, 6)
            if !last {
                Rectangle()
                    .fill(Theme.ink.opacity(0.12))
                    .frame(height: 1.5)
            }
        }
    }

    private func bestRecord(_ stage: Int) -> String {
        guard stage > 0 else { return "아직 없음" }
        // bestStage는 '다음에 싸울 스테이지'이므로, 마지막으로 이긴 스테이지는 하나 앞이다
        let cleared = stage - 1
        let tier = Tier(rawValue: min(cleared / Balance.stagesPerTier, Tier.allCases.count - 1)) ?? .worlds
        let position = cleared % Balance.stagesPerTier + 1
        return position == Balance.stagesPerTier ? "\(tier.name) 우승" : "\(tier.name) \(position)승"
    }
}
