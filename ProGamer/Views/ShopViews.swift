import SwiftUI

/// 구매 단위(×1 / ×10 / 최대)를 고르는 줄
private struct BuyAmountBar: View {
    @Environment(GameModel.self) private var model
    let caption: String

    var body: some View {
        @Bindable var model = model
        HStack {
            Text(caption)
                .font(.caption)
                .foregroundStyle(Theme.dim)
            Spacer()
            Picker("구매 단위", selection: $model.buyAmount) {
                ForEach(BuyAmount.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(width: 170)
        }
    }
}

/// 살 수 있는 항목 한 줄
private struct UpgradeRow: View {
    @Environment(GameModel.self) private var model
    let upgrade: Upgrade
    let symbol: String
    let name: String
    let detail: String
    var dimmed = false
    let identifier: String

    var body: some View {
        let state = model.state
        let plan = state.purchase(of: upgrade, limit: model.buyAmount.rawValue)
        let affordable = plan.count > 0
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: 34, height: 34)
                .foregroundStyle(dimmed ? Theme.dim : Theme.accent)
                .background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(name)
                        .font(.subheadline.bold())
                        .lineLimit(1)
                    Text("Lv.\(state.level(of: upgrade))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.accent)
                }
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Theme.dim)
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            Button {
                model.buy(upgrade)
            } label: {
                VStack(spacing: 1) {
                    Text(affordable && plan.count > 1 ? "+\(plan.count)" : "강화")
                        .font(.caption.bold())
                    Text((affordable ? plan.cost : state.cost(of: upgrade)).short)
                        .font(.caption2.monospacedDigit())
                }
                .frame(width: 74)
                .padding(.vertical, 7)
                .background(affordable ? Theme.gold : Theme.cardRaised, in: RoundedRectangle(cornerRadius: 10))
                .foregroundStyle(affordable ? .black : Theme.dim)
            }
            .disabled(!affordable)
            .accessibilityIdentifier(identifier)
            .accessibilityLabel("\(name) 강화, \((affordable ? plan.cost : state.cost(of: upgrade)).short) 골드")
        }
        .card(padding: 10)
        .opacity(dimmed ? 0.6 : 1)
    }
}

struct TrainingList: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        let state = model.state
        VStack(spacing: 8) {
            BuyAmountBar(caption: "능력치 × 종목 비중 = 전투력")
            ForEach(Stat.allCases) { stat in
                let weight = state.discipline.weight(stat)
                UpgradeRow(
                    upgrade: .stat(stat),
                    symbol: stat.symbol,
                    name: stat.trainingName,
                    detail: weight > 0
                        ? "\(stat.name) \(state.value(stat).short) · 비중 \(Int((weight * 100).rounded()))%"
                        : "\(stat.name) · 이 종목에서는 쓰이지 않아요",
                    dimmed: weight == 0,
                    identifier: "buy-stat-\(stat.rawValue)"
                )
            }
            Text("\(Balance.milestoneEvery)레벨마다 능력치가 크게 뜁니다.")
                .font(.caption2)
                .foregroundStyle(Theme.dim)
                .padding(.bottom, 8)
        }
    }
}

struct GearList: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        let state = model.state
        VStack(spacing: 8) {
            BuyAmountBar(caption: "장비는 능력치를 레벨당 15%씩 올려 줍니다")
            ForEach(Stat.allCases) { stat in
                let bonus = Int((Balance.gearBonusPerLevel * Double(state.gearLevel(stat)) * 100).rounded())
                UpgradeRow(
                    upgrade: .gear(stat),
                    symbol: stat.gearSymbol,
                    name: stat.gearName,
                    detail: "\(stat.name) +\(bonus)% (레벨당 +\(Int(Balance.gearBonusPerLevel * 100))%)",
                    dimmed: state.discipline.weight(stat) == 0,
                    identifier: "buy-gear-\(stat.rawValue)"
                )
            }
        }
        .padding(.bottom, 8)
    }
}

struct IncomeList: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        let state = model.state
        VStack(spacing: 8) {
            BuyAmountBar(caption: "꺼 둔 동안에도 최대 8시간 쌓입니다")
            HStack(spacing: 10) {
                Image(systemName: "building.2.fill")
                    .font(.title3)
                    .frame(width: 34, height: 34)
                    .foregroundStyle(Theme.accent)
                    .background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 2) {
                    Text("팀 연봉")
                        .font(.subheadline.bold())
                    Text(state.salaryPerSecond > 0
                         ? "\(state.tier.name) · 리그가 오를 때마다 인상"
                         : "PC방 대회를 우승해 팀에 들어가면 연봉이 나옵니다")
                        .font(.caption)
                        .foregroundStyle(Theme.dim)
                }
                Spacer(minLength: 4)
                Text("초당 \(state.salaryPerSecond.short)")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(Theme.gold)
            }
            .card(padding: 10)

            UpgradeRow(
                upgrade: .stream,
                symbol: "video.fill",
                name: "개인 방송",
                detail: "초당 \(state.streamPerSecond.short) 골드 · 시청자가 늘수록 수입 증가",
                identifier: "buy-stream"
            )
            UpgradeRow(
                upgrade: .sponsor,
                symbol: "signature",
                name: "스폰서 계약",
                detail: "모든 수입 +\(Int((Balance.sponsorBonusPerLevel * Double(state.sponsorLevel) * 100).rounded()))%",
                identifier: "buy-sponsor"
            )
            Text("팬이 많을수록 모든 수입이 늘어납니다 (현재 +\(Int(((state.fanMultiplier - 1) * 100).rounded()))%).")
                .font(.caption2)
                .foregroundStyle(Theme.dim)
                .padding(.bottom, 8)
        }
    }
}
