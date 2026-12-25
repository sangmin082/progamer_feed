import SwiftUI

struct CareerView: View {
    @Environment(GameModel.self) private var model
    @State private var retiring = false

    var body: some View {
        let state = model.state
        VStack(spacing: 8) {
            VStack(spacing: 0) {
                record("통산 전적", "\(state.wins)승 \(state.losses)패")
                record("월드 챔피언십 우승", "\(state.titles)회")
                record("최고 기록", bestRecord(state.bestStage))
                record("통산 수입", "\(state.totalGold.short) 골드")
                record("키운 선수", "\(state.retirements + 1)명째")
            }
            .card()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("명성 \(state.legacy)", systemImage: "star.circle.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.gold)
                    Spacer()
                    Text("수입 +\(Int(Balance.legacyGoldBonus * Double(state.legacy) * 100))% · 전투력 +\(Int(Balance.legacyPowerBonus * Double(state.legacy) * 100))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.dim)
                }
                Text("은퇴하면 지금까지의 성적만큼 명성을 얻고, 새 선수는 그 명성만큼 더 빨리 성장합니다. 골드·능력치·장비는 처음으로 돌아갑니다.")
                    .font(.caption)
                    .foregroundStyle(Theme.dim)
                Button {
                    retiring = true
                } label: {
                    Text(state.canRetire ? "은퇴하고 새 선수 키우기 (명성 +\(state.legacyGain))" : "아마추어 리그를 우승하면 은퇴할 수 있어요")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(state.canRetire ? Theme.violet : Theme.cardRaised, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(state.canRetire ? .white : Theme.dim)
                }
                .disabled(!state.canRetire || model.playback != nil)
                .accessibilityIdentifier("retireButton")
            }
            .card()
            .padding(.bottom, 8)
        }
        .sheet(isPresented: $retiring) {
            StartView(
                title: "새 선수 영입",
                subtitle: "\(state.nickname) 선수는 은퇴합니다 (명성 +\(state.legacyGain)).\n종목을 바꿔 다시 시작할 수 있어요.",
                buttonTitle: "은퇴하고 새로 시작"
            ) { name, discipline in
                model.retire(nickname: name, discipline: discipline)
                retiring = false
            }
            .preferredColorScheme(.dark)
        }
    }

    private func record(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(Theme.dim)
            Spacer()
            Text(value)
                .font(.subheadline.bold().monospacedDigit())
        }
        .padding(.vertical, 5)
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
