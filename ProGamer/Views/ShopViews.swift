import SwiftUI

/// 목록 맨 위: 설명 한 줄과 구매 단위(×1 / ×10 / 최대)
private struct BuyAmountBar: View {
    @Environment(GameModel.self) private var model
    let caption: String

    var body: some View {
        HStack(spacing: 6) {
            Text(caption)
                .font(.label(13))
                .foregroundStyle(Theme.faint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            ForEach(BuyAmount.allCases, id: \.self) { amount in
                Button {
                    model.buyAmount = amount
                } label: {
                    Text(amount.label)
                        .font(.label(13))
                        .frame(width: 44, height: 26)
                }
                .buttonStyle(ChunkyButtonStyle(
                    fill: amount == model.buyAmount ? Theme.yellow : Theme.tabOff,
                    text: amount == model.buyAmount ? Theme.ink : Theme.faint,
                    radius: 9, line: 2.5, depth: 2
                ))
                .accessibilityAddTraits(amount == model.buyAmount ? .isSelected : [])
            }
        }
        .padding(.bottom, 1)
    }
}

/// 아이콘 타일
private struct IconTile: View {
    let art: String
    let tint: Color

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        ArtIcon(art, size: 36)
            .frame(width: 50, height: 50)
            .background(tint, in: shape)
            .overlay { shape.strokeBorder(Theme.ink, lineWidth: 3) }
    }
}

/// 살 수 있는 항목 한 줄
private struct UpgradeRow: View {
    @Environment(GameModel.self) private var model
    let upgrade: Upgrade
    let art: String
    let tint: Color
    let name: String
    let detail: String
    var dimmed = false
    let identifier: String

    var body: some View {
        let state = model.state
        let plan = state.purchase(of: upgrade, limit: model.buyAmount.rawValue)
        let affordable = plan.count > 0
        let price = affordable ? plan.cost : state.cost(of: upgrade)
        /// 최고 레벨이라 더 살 수 없음
        let maxed = !price.isFinite
        HStack(spacing: 10) {
            IconTile(art: art, tint: tint)
                .saturation(dimmed ? 0.2 : 1)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(name)
                        .font(.display(16))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Chip(text: "Lv.\(state.level(of: upgrade))", size: 11)
                        .fixedSize()
                }
                Text(detail)
                    .font(.label(13))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 2)
            Button {
                model.buy(upgrade)
            } label: {
                VStack(spacing: 0) {
                    if maxed {
                        Text("최고 레벨")
                            .font(.label(13))
                    } else {
                        Text(affordable && plan.count > 1 ? "+\(plan.count)" : "강화")
                            .font(.label(12))
                        HStack(spacing: 3) {
                            ArtIcon("icCoin", size: 14)
                                .saturation(affordable ? 1 : 0)
                            Text(price.short)
                                .font(.display(14))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                    }
                }
                .padding(.horizontal, 4)
                .frame(width: 86, height: 44)
            }
            .buttonStyle(ChunkyButtonStyle(fill: Theme.mint, radius: 13, depth: 3))
            .disabled(!affordable)
            .accessibilityIdentifier(identifier)
            .accessibilityLabel(maxed ? "\(name), 최고 레벨" : "\(name) 강화, \(price.short) 골드")
        }
        .foregroundStyle(Theme.ink)
        .padding(.leading, 8)
        .padding(.trailing, 9)
        .padding(.top, 7)
        .padding(.bottom, 5)
        .panel(radius: 17, depth: 3)
        .opacity(dimmed ? 0.7 : 1)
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
                    art: stat.art,
                    tint: stat.tint,
                    name: stat.trainingName,
                    detail: weight > 0
                        ? "\(stat.name) \(state.value(stat).short) · 비중 \(Int((weight * 100).rounded()))%"
                        : "\(stat.name) · 이 종목에서는 안 쓰여요",
                    dimmed: weight == 0,
                    identifier: "buy-stat-\(stat.rawValue)"
                )
            }
            Text("\(Balance.milestoneEvery)레벨마다 능력치가 크게 뜁니다")
                .font(.label(12))
                .foregroundStyle(Theme.faint.opacity(0.7))
        }
    }
}

struct GearList: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        let state = model.state
        VStack(spacing: 8) {
            BuyAmountBar(caption: "장비 1레벨마다 능력치 +\(Int(Balance.gearBonusPerLevel * 100))%")
            ForEach(Stat.allCases) { stat in
                let bonus = Int((Balance.gearBonusPerLevel * Double(state.gearLevel(stat)) * 100).rounded())
                UpgradeRow(
                    upgrade: .gear(stat),
                    art: stat.gearArt,
                    tint: stat.tint,
                    name: stat.gearName,
                    detail: "\(stat.name) +\(bonus)%",
                    dimmed: state.discipline.weight(stat) == 0,
                    identifier: "buy-gear-\(stat.rawValue)"
                )
            }
        }
    }
}

struct IncomeList: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        let state = model.state
        VStack(spacing: 8) {
            BuyAmountBar(caption: "꺼 둬도 최대 8시간 쌓여요")
            BoostRow()
            HStack(spacing: 10) {
                IconTile(art: "icSalary", tint: Color(hex: 0xC4F5DA))
                VStack(alignment: .leading, spacing: 3) {
                    Text("팀 연봉")
                        .font(.display(16))
                    Text(state.salaryPerSecond > 0 ? "리그가 오를 때마다 인상" : "PC방 대회를 우승하면 입단!")
                        .font(.label(13))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Spacer(minLength: 2)
                VStack(spacing: 0) {
                    Text("초당")
                        .font(.label(12))
                        .foregroundStyle(Theme.muted)
                    Text("+\(state.salaryPerSecond.short)")
                        .font(.display(16))
                        .foregroundStyle(Theme.good)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .frame(width: 86)
            }
            .foregroundStyle(Theme.ink)
            .padding(.leading, 8)
            .padding(.trailing, 9)
            .padding(.top, 7)
            .padding(.bottom, 5)
            .panel(radius: 17, depth: 3)
            .accessibilityElement(children: .combine)

            UpgradeRow(
                upgrade: .tap,
                art: "icTap",
                tint: Color(hex: 0xFFE9A8),
                name: "연습 강도",
                detail: "탭 수입 +\(Int((Balance.tapBonusPerLevel * Double(state.tapLevel) * 100).rounded()))% · 한 번에 \(state.tapGold.short)",
                identifier: "buy-tap"
            )
            UpgradeRow(
                upgrade: .autoTap,
                art: "icAuto",
                tint: Color(hex: 0xD6CCFF),
                name: "자동 연습",
                detail: state.autoTapLevel > 0
                    ? "초당 \(state.autoTapsPerSecond.short)번 자동 탭 · 초당 +\(state.autoTapPerSecond.short)"
                    : "손을 떼도 알아서 연습해요",
                identifier: "buy-autotap"
            )
            UpgradeRow(
                upgrade: .stream,
                art: "icStream",
                tint: Color(hex: 0xFFC9D6),
                name: "개인 방송",
                detail: "초당 +\(state.streamPerSecond.short) 골드",
                identifier: "buy-stream"
            )
            UpgradeRow(
                upgrade: .sponsor,
                art: "icSponsor",
                tint: Color(hex: 0xBEEBFF),
                name: "스폰서 계약",
                detail: "모든 수입 +\(Int((Balance.sponsorBonusPerLevel * Double(state.sponsorLevel) * 100).rounded()))%",
                identifier: "buy-sponsor"
            )
            HStack(spacing: 4) {
                ArtIcon("icFan", size: 14)
                Text("팬이 많을수록 모든 수입이 늘어요 (지금 +\(Int(((state.fanMultiplier - 1) * 100).rounded()))%)")
                    .font(.label(12))
                    .foregroundStyle(Theme.faint.opacity(0.7))
            }
        }
    }
}

/// 광고를 보면 일정 시간 모든 골드 수입이 2배
private struct BoostRow: View {
    @Environment(GameModel.self) private var model
    @Environment(AdsManager.self) private var ads

    var body: some View {
        let state = model.state
        let minutes = Int(Balance.boostSecondsPerAd / 60)
        let available = ads.rewardedReady && state.canAddBoost
        HStack(spacing: 10) {
            IconTile(art: "icBoost", tint: Color(hex: 0xFFD0E0))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("골드 2배 부스트")
                        .font(.display(16))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    if state.boostActive {
                        Chip(text: state.boostSeconds.clock, color: Theme.pink, size: 11)
                            .fixedSize()
                    }
                }
                Text(state.boostActive ? "연봉·방송·탭·상금 모두 2배 적용 중" : "광고 한 편에 \(minutes)분간 모든 골드 2배")
                    .font(.label(13))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 2)
            Button {
                ads.showRewarded { earned in
                    if earned { model.addBoost() }
                }
            } label: {
                VStack(spacing: 0) {
                    if !state.canAddBoost {
                        Text("가득 참")
                            .font(.label(13))
                    } else if !ads.rewardedReady {
                        Text("광고 준비 중")
                            .font(.label(12))
                    } else {
                        Text("광고 보기")
                            .font(.label(12))
                        Text("+\(minutes)분")
                            .font(.display(14))
                    }
                }
                .frame(width: 86, height: 40)
            }
            .buttonStyle(ChunkyButtonStyle(
                fill: available ? Theme.pink : Color(hex: 0xD9D2F2),
                text: available ? .white : Theme.muted.opacity(0.7),
                radius: 13,
                line: 3,
                depth: 4
            ))
            .disabled(!available)
            .accessibilityIdentifier("boostButton")
            .accessibilityLabel("광고 보고 \(minutes)분간 골드 2배")
        }
        .foregroundStyle(Theme.ink)
        .padding(.leading, 8)
        .padding(.trailing, 9)
        .padding(.top, 7)
        .padding(.bottom, 5)
        .panel(radius: 17, depth: 3)
    }
}
