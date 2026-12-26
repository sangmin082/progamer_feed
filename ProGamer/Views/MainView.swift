import SwiftUI

enum ShopTab: String, CaseIterable, Identifiable {
    case training = "훈련"
    case gear = "장비"
    case income = "수입"
    case style = "꾸미기"
    case career = "커리어"

    var id: String { rawValue }

    var art: String {
        switch self {
        case .training: return "icTabTraining"
        case .gear: return "icGearMouse"
        case .income: return "icCoin"
        case .style: return "icWardrobe"
        case .career: return "icTrophy"
        }
    }
}

struct MainView: View {
    @Environment(GameModel.self) private var model
    @Environment(AdsManager.self) private var ads
    @State private var tab: ShopTab = .training

    var body: some View {
        VStack(spacing: 10) {
            HUDView()
            PracticeScene()
            MatchPanel()
            TabBar(tab: $tab)
            ScrollView {
                Group {
                    switch tab {
                    case .training: TrainingList()
                    case .gear: GearList()
                    case .income: IncomeList()
                    case .style: WardrobeView()
                    case .career: CareerView()
                    }
                }
                .padding(.top, 2)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            BannerSlot()
        }
        .padding(.horizontal, 12)
        .padding(.top, 6)
        .overlay {
            if let news = model.announcement {
                PopupView(news: news) { model.announcement = nil }
                    .transition(.opacity)
            } else if model.playback == nil, !model.state.offeredTraits.isEmpty {
                TraitPicker(traits: model.state.offeredTraits) { model.chooseTrait($0) }
                    .transition(.opacity)
            }
        }
        .animation(.snappy(duration: 0.2), value: model.announcement)
        .onChange(of: model.matchesFinished) { _, _ in
            ads.matchDidEnd()
            Task {
                // 승패 도장을 본 뒤에, 다른 것이 화면을 차지하고 있지 않을 때만
                try? await Task.sleep(for: .milliseconds(1700))
                guard model.playback == nil, model.announcement == nil,
                      model.state.traitOffer.isEmpty, !model.state.boostActive else { return }
                ads.maybeShowInterstitial()
            }
        }
        .animation(.snappy(duration: 0.2), value: model.state.traitOffer)
    }
}

// MARK: 상단 재화

private struct HUDView: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        let state = model.state
        HStack(spacing: 8) {
            HStack(spacing: 4) {
                ArtIcon("icCoin", size: 28)
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: -1) {
                    Text(state.gold.short)
                        .font(.display(17))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .accessibilityIdentifier("goldLabel")
                    Text("초당 +\(state.incomePerSecond.short)")
                        .font(.label(11))
                        .foregroundStyle(Theme.good)
                        .lineLimit(1)
                }
            }
            .padding(.leading, 5)
            .padding(.trailing, 11)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .panel(radius: 20, depth: 3)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("골드 \(state.gold.short), 초당 \(state.incomePerSecond.short)")

            pill(art: "icFan", value: state.fans.short, name: "팬")
            pill(art: "icPower", value: state.power.short, name: "전투력")
        }
        .foregroundStyle(Theme.ink)
    }

    private func pill(art: String, value: String, name: String) -> some View {
        HStack(spacing: 4) {
            ArtIcon(art, size: 26)
            Spacer(minLength: 0)
            Text(value)
                .font(.display(17))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.leading, 6)
        .padding(.trailing, 11)
        .frame(maxWidth: .infinity)
        .frame(height: 40)
        .panel(radius: 20, depth: 3)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(name) \(value)")
    }
}

// MARK: 선수 방 (탭하면 연습)

private struct PracticeScene: View {
    @Environment(GameModel.self) private var model
    @State private var pops: [Pop] = []

    private struct Pop: Identifiable {
        let id = UUID()
        let text: String
        let x: CGFloat
        let y: CGFloat
    }

    var body: some View {
        let state = model.state
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        Button {
            practice()
        } label: {
            SceneView(background: state.tier.backgroundArt, mood: model.mood, look: state.look, beat: model.beat)
                .overlay {
                    // 경기 중에는 방 대신 중계 화면
                    if let playback = model.playback {
                        MatchSceneView(discipline: state.discipline, playback: playback, rival: playback.result.opponent.crestColor)
                            .transition(.opacity)
                    }
                }
                .overlay(alignment: .bottom) { commentary }
                .overlay(alignment: .bottomLeading) {
                    if model.playback == nil {
                    HStack(spacing: 5) {
                        Text(state.nickname)
                            .font(.display(14))
                            .foregroundStyle(Theme.yellow)
                        Text(state.tier.playerTitle)
                            .font(.label(12))
                            .foregroundStyle(.white)
                    }
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.ink, in: Capsule())
                    .padding(9)
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    if model.playback == nil {
                    HStack(spacing: 5) {
                        if state.autoTapLevel > 0 {
                            Chip(text: "자동 \(state.autoTapsPerSecond.short)회/초", color: Theme.mint, size: 12)
                        }
                        Chip(text: "탭! +\(state.tapGold.short)", size: 12)
                    }
                    .padding(9)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if state.boostActive, model.playback == nil {
                        Text("골드 ×2  \(state.boostSeconds.clock)")
                            .font(.display(13))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Theme.pink, in: Capsule())
                            .overlay { Capsule().strokeBorder(Theme.ink, lineWidth: 2.5) }
                            .padding(9)
                    }
                }
                .overlay { popLayer }
                .overlay { stampLayer }
                .clipShape(shape)
                .overlay { shape.strokeBorder(Theme.ink, lineWidth: 4) }
                .background { shape.fill(Theme.ink).offset(y: 5) }
                .padding(.bottom, 5)
                .contentShape(shape)
                .animation(.snappy(duration: 0.25), value: model.playback)
                .animation(.spring(duration: 0.35, bounce: 0.45), value: model.stamp)
        }
        .buttonStyle(ScenePress())
        .onChange(of: model.autoPulse) { _, _ in
            // 경기 중계를 가리지 않도록 경기 중에는 자동 연습 숫자를 띄우지 않는다
            guard model.playback == nil else { return }
            addPop(model.state.tapGold)
        }
        .accessibilityIdentifier("practiceButton")
        .accessibilityLabel("연습하기, 탭할 때마다 \(state.tapGold.short) 골드")
    }

    private func practice() {
        let earned = model.tap()
        Haptics.tap()
        addPop(earned)
    }

    /// 번 골드를 장면 위에 띄운다
    private func addPop(_ amount: Double) {
        let pop = Pop(text: "+\(amount.short)", x: .random(in: -120...120), y: .random(in: -50...10))
        pops.append(pop)
        if pops.count > 14 { pops.removeFirst(pops.count - 14) }
        Task {
            try? await Task.sleep(for: .milliseconds(750))
            pops.removeAll { $0.id == pop.id }
        }
    }

    /// 경기 중 중계 말풍선
    @ViewBuilder private var commentary: some View {
        if let playback = model.playback {
            Text(playback.line ?? "경기 시작! 집중…")
                .font(.label(14))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .panel(fill: playback.line == nil ? Theme.cream : (playback.lineWon ? Theme.mint : Color(hex: 0xFFB3B8)), radius: 14, depth: 3)
                .padding(.bottom, 12)
                .padding(.horizontal, 12)
                .id(playback.revealed)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
        }
    }

    private var popLayer: some View {
        ZStack {
            ForEach(pops) { pop in
                PopText(text: pop.text)
                    .offset(x: pop.x, y: pop.y)
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder private var stampLayer: some View {
        if let stamp = model.stamp {
            InkText(stamp.won ? "승리!" : "패배…", font: .display(64), color: stamp.won ? Theme.yellow : Theme.faint, width: 4)
                .rotationEffect(.degrees(-8))
                .transition(.scale(scale: 2.2).combined(with: .opacity))
                .id(stamp.id)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

private struct ScenePress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.snappy(duration: 0.1), value: configuration.isPressed)
    }
}

/// 탭할 때 위로 떠오르며 사라지는 숫자
private struct PopText: View {
    let text: String
    @State private var risen = false

    var body: some View {
        InkText(text, font: .display(24), color: Theme.yellow, width: 2.5)
            .scaleEffect(risen ? 1 : 0.6)
            .offset(y: risen ? -54 : 0)
            .opacity(risen ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: 0.7)) { risen = true }
            }
            .accessibilityHidden(true)
    }
}

// MARK: 경기 판

private struct MatchPanel: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let state = model.state
        let foe = model.playback?.result.opponent ?? state.opponent
        VStack(spacing: 9) {
            HStack(spacing: 10) {
                CrestView(color: foe.crestColor)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(leagueTitle(state))
                            .font(.label(12))
                            .foregroundStyle(Theme.muted)
                            .lineLimit(1)
                        HStack(spacing: 3) {
                            ForEach(0..<Balance.stagesPerTier, id: \.self) { index in
                                Circle()
                                    .fill(index < state.stageInTier ? Theme.mint : index == state.stageInTier ? Theme.yellow : .white)
                                    .overlay { Circle().strokeBorder(Theme.ink, lineWidth: 2) }
                                    .frame(width: 10, height: 10)
                            }
                        }
                        .accessibilityLabel("\(Balance.stagesPerTier)경기 중 \(state.stageInTier + 1)번째")
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(foe.name)
                            .font(.display(19))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        if foe.isFinal {
                            Text("결승")
                                .font(.label(11))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Theme.red, in: Capsule())
                        }
                    }
                    Text("전투력 \(foe.power.short) · \(foe.setsToWin)선승")
                        .font(.label(12))
                        .foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                if let playback = model.playback {
                    Text("\(playback.myScore) : \(playback.theirScore)")
                        .font(.display(30))
                        .contentTransition(.numericText())
                } else {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("예상 승률")
                            .font(.label(11))
                            .foregroundStyle(Theme.muted)
                        Text("\(Int((state.matchWinChance * 100).rounded()))%")
                            .font(.display(26))
                            .foregroundStyle(chanceColor(state.matchWinChance))
                            .accessibilityIdentifier("winChance")
                    }
                }
            }

            footnote
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 8) {
                let watching = model.playback?.slow == true && model.playback?.finished == false
                Button {
                    if model.playback == nil {
                        model.startMatch(manual: true)
                    } else {
                        model.fastForward()
                    }
                } label: {
                    Text(model.playback == nil ? "도전!" : watching ? "빨리 감기 »" : "경기 중…")
                        .font(.display(21))
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                }
                .buttonStyle(ChunkyButtonStyle(fill: watching ? Theme.cyan : Theme.yellow, radius: 16, line: 4))
                .disabled(model.playback != nil && !watching)
                .accessibilityIdentifier("matchButton")

                Button {
                    model.autoMatch.toggle()
                    Haptics.tap()
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(model.autoMatch ? Theme.good : Color(hex: 0xC9C2E8))
                            .overlay { Circle().strokeBorder(Theme.ink, lineWidth: 2) }
                            .frame(width: 13, height: 13)
                        Text("자동")
                            .font(.display(15))
                    }
                    .frame(width: 80, height: 46)
                }
                .buttonStyle(ChunkyButtonStyle(fill: model.autoMatch ? Theme.mint : .white, radius: 16, line: 4))
                .accessibilityIdentifier("autoToggle")
                .accessibilityLabel("자동 경기")
                .accessibilityValue(model.autoMatch ? "켜짐" : "꺼짐")
                .accessibilityHint("승률이 40% 이상이면 알아서 경기를 치릅니다")
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .panel(radius: 20, line: 4, depth: 5)
        .animation(.snappy, value: model.playback)
    }

    /// 판 가운데 한 줄: 직전 결과 또는 조언
    @ViewBuilder private var footnote: some View {
        if model.playback != nil {
            Text("세트를 따낼 때마다 점수가 오릅니다.")
                .font(.label(13))
                .foregroundStyle(Theme.muted)
        } else if let result = model.lastResult {
            HStack(spacing: 4) {
                Text(result.won ? "승리!" : "패배…")
                    .foregroundStyle(result.won ? Theme.good : Theme.bad)
                ArtIcon("icCoin", size: 14)
                Text("+\(result.prize.short)")
                ArtIcon("icFan", size: 14)
                Text("+\(result.fans.short)")
            }
            .font(.label(13))
            .lineLimit(1)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("matchResult")
        } else {
            Text(hint(model.state.matchWinChance))
                .font(.label(13))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private func leagueTitle(_ state: GameState) -> String {
        state.worldsSeason > 1 ? "\(state.tier.name) 시즌 \(state.worldsSeason)" : state.tier.name
    }

    private func chanceColor(_ chance: Double) -> Color {
        chance >= 0.6 ? Theme.good : chance >= 0.35 ? Theme.orange : Theme.bad
    }

    private func hint(_ chance: Double) -> String {
        chance >= 0.6 ? "충분히 이길 만한 상대예요." : chance >= 0.35 ? "해볼 만해요. 훈련을 조금 더 하면 확실합니다." : "아직 벅찬 상대예요. 훈련으로 전투력을 올리세요."
    }
}

// MARK: 탭 바

private struct TabBar: View {
    @Binding var tab: ShopTab

    var body: some View {
        HStack(spacing: 5) {
            ForEach(ShopTab.allCases) { item in
                Button {
                    tab = item
                } label: {
                    HStack(spacing: 2) {
                        ArtIcon(item.art, size: 19)
                        Text(item.rawValue)
                            .font(.label(14))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                }
                .buttonStyle(ChunkyButtonStyle(
                    fill: item == tab ? Theme.pink : Theme.tabOff,
                    text: item == tab ? .white : Theme.faint,
                    depth: 3
                ))
                .accessibilityIdentifier("tab-\(item.rawValue)")
                .accessibilityAddTraits(item == tab ? .isSelected : [])
            }
        }
    }
}
