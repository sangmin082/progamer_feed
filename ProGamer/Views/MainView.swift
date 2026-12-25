import SwiftUI

enum ShopTab: String, CaseIterable, Identifiable {
    case training = "훈련"
    case gear = "장비"
    case income = "수입"
    case career = "커리어"

    var id: String { rawValue }
}

struct MainView: View {
    @Environment(GameModel.self) private var model
    @State private var tab: ShopTab = .training

    var body: some View {
        VStack(spacing: 10) {
            HeaderView()
            ArenaView()
            PracticeButton()
            Picker("메뉴", selection: $tab) {
                ForEach(ShopTab.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            ScrollView {
                switch tab {
                case .training: TrainingList()
                case .gear: GearList()
                case .income: IncomeList()
                case .career: CareerView()
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .alert(model.announcement?.title ?? "", isPresented: Binding(
            get: { model.announcement != nil },
            set: { if !$0 { model.announcement = nil } }
        )) {
            Button("좋아!") { model.announcement = nil }
        } message: {
            Text(model.announcement?.message ?? "")
        }
        .alert("다녀오셨어요!", isPresented: Binding(
            get: { model.offlineGold != nil },
            set: { if !$0 { model.offlineGold = nil } }
        )) {
            Button("받기") { model.offlineGold = nil }
        } message: {
            Text("자리를 비운 동안 연봉과 방송 수입으로 \((model.offlineGold ?? 0).short) 골드를 벌었습니다.")
        }
    }
}

// MARK: 선수 정보

private struct HeaderView: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        let state = model.state
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.nickname)
                        .font(.title3.bold())
                        .lineLimit(1)
                    Text("\(state.tier.playerTitle) · \(state.discipline.name)")
                        .font(.caption)
                        .foregroundStyle(Theme.dim)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Label(state.gold.short, systemImage: "wonsign.circle.fill")
                        .font(.title3.bold().monospacedDigit())
                        .foregroundStyle(Theme.gold)
                        .accessibilityIdentifier("goldLabel")
                    Text("초당 +\(state.goldPerSecond.short)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.dim)
                }
            }
            HStack(spacing: 8) {
                StatChip(symbol: "bolt.fill", title: "전투력", value: state.power.short, color: Theme.accent)
                StatChip(symbol: "person.2.fill", title: "팬", value: state.fans.short, color: Theme.violet)
                StatChip(symbol: "trophy.fill", title: "우승", value: "\(state.titles)", color: Theme.gold)
            }
        }
        .card()
    }
}

private struct StatChip: View {
    let symbol: String
    let title: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.caption)
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(Theme.dim)
            Spacer(minLength: 0)
            Text(value)
                .font(.caption.bold().monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}

// MARK: 경기장

private struct ArenaView: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let state = model.state
        let foe = model.playback?.result.opponent ?? state.opponent
        VStack(spacing: 8) {
            HStack {
                Text(leagueTitle(state))
                    .font(.subheadline.bold())
                Spacer()
                HStack(spacing: 4) {
                    ForEach(0..<Balance.stagesPerTier, id: \.self) { index in
                        Circle()
                            .fill(index < state.stageInTier ? Theme.win : index == state.stageInTier ? Theme.accent : Theme.cardRaised)
                            .frame(width: 8, height: 8)
                    }
                }
                .accessibilityLabel("\(Balance.stagesPerTier)경기 중 \(state.stageInTier + 1)번째")
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(foe.isFinal ? "결승 · \(foe.setsToWin)선승" : "\(foe.setsToWin)선승")
                        .font(.caption2.bold())
                        .foregroundStyle(foe.isFinal ? Theme.gold : Theme.dim)
                    Text(foe.name)
                        .font(.headline)
                        .lineLimit(1)
                    Text("전투력 \(foe.power.short)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.dim)
                }
                Spacer()
                if let playback = model.playback {
                    Text("\(playback.myScore) : \(playback.theirScore)")
                        .font(.system(size: 30, weight: .heavy, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                } else {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("예상 승률")
                            .font(.caption2)
                            .foregroundStyle(Theme.dim)
                        Text("\(Int((state.matchWinChance * 100).rounded()))%")
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(chanceColor(state.matchWinChance))
                            .accessibilityIdentifier("winChance")
                    }
                }
            }

            log
                .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)

            HStack(spacing: 8) {
                Button {
                    model.startMatch()
                } label: {
                    Label(model.playback == nil ? "경기 시작" : "경기 중…", systemImage: "flag.checkered")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(model.playback == nil ? Theme.accent : Theme.cardRaised, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(model.playback == nil ? .black : Theme.dim)
                }
                .disabled(model.playback != nil)
                .accessibilityIdentifier("matchButton")

                Toggle(isOn: $model.autoMatch) {
                    Text("자동")
                        .font(.subheadline.bold())
                }
                .toggleStyle(.button)
                .tint(Theme.violet)
                .accessibilityIdentifier("autoToggle")
                .accessibilityHint("승률이 40% 이상이면 알아서 경기를 치릅니다")
            }
        }
        .card()
        .animation(.snappy, value: model.playback)
    }

    @ViewBuilder private var log: some View {
        if let playback = model.playback {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(playback.result.lines.prefix(playback.revealed).suffix(2)), id: \.self) { line in
                    Text(line)
                        .font(.caption)
                        .foregroundStyle(line.contains(" 승 ") ? Theme.win : Theme.lose)
                        .lineLimit(1)
                }
                if playback.revealed == 0 {
                    Text("경기가 시작됐습니다…")
                        .font(.caption)
                        .foregroundStyle(Theme.dim)
                }
            }
        } else if let result = model.lastResult {
            VStack(alignment: .leading, spacing: 2) {
                Text(result.won ? "\(result.opponent.name) 상대로 승리!" : "\(result.opponent.name) 상대로 패배…")
                    .font(.caption.bold())
                    .foregroundStyle(result.won ? Theme.win : Theme.lose)
                    .lineLimit(1)
                Text("상금 +\(result.prize.short) · 팬 +\(result.fans.short)")
                    .font(.caption)
                    .foregroundStyle(Theme.dim)
            }
            .accessibilityIdentifier("matchResult")
        } else {
            Text(hint(model.state.matchWinChance))
                .font(.caption)
                .foregroundStyle(Theme.dim)
        }
    }

    private func leagueTitle(_ state: GameState) -> String {
        state.worldsSeason > 1 ? "\(state.tier.name) 시즌 \(state.worldsSeason)" : state.tier.name
    }

    private func chanceColor(_ chance: Double) -> Color {
        chance >= 0.6 ? Theme.win : chance >= 0.35 ? Theme.gold : Theme.lose
    }

    private func hint(_ chance: Double) -> String {
        chance >= 0.6 ? "충분히 이길 만한 상대입니다." : chance >= 0.35 ? "해볼 만합니다. 훈련을 조금 더 하면 확실해져요." : "아직 벅찬 상대입니다. 훈련으로 전투력을 올리세요."
    }
}

// MARK: 연습(탭)

private struct PracticeButton: View {
    @Environment(GameModel.self) private var model
    @State private var pops: [Pop] = []

    private struct Pop: Identifiable {
        let id = UUID()
        let text: String
        let x: CGFloat
    }

    var body: some View {
        Button {
            let earned = model.tap()
            Haptics.tap()
            let pop = Pop(text: "+\(earned.short)", x: .random(in: -90...90))
            pops.append(pop)
            if pops.count > 12 { pops.removeFirst(pops.count - 12) }
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                pops.removeAll { $0.id == pop.id }
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "keyboard.fill")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 1) {
                    Text("연습하기")
                        .font(.headline)
                    Text("탭할 때마다 +\(model.state.tapGold.short) 골드")
                        .font(.caption.monospacedDigit())
                        .opacity(0.75)
                }
                Spacer()
                Image(systemName: "hand.tap.fill")
                    .font(.title2)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .foregroundStyle(.black)
            .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(PressScale())
        .overlay {
            ZStack {
                ForEach(pops) { pop in
                    PopText(text: pop.text)
                        .offset(x: pop.x)
                }
            }
            .allowsHitTesting(false)
        }
        .accessibilityIdentifier("practiceButton")
    }
}

private struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
    }
}

/// 탭할 때 위로 떠오르며 사라지는 숫자
private struct PopText: View {
    let text: String
    @State private var risen = false

    var body: some View {
        Text(text)
            .font(.subheadline.bold().monospacedDigit())
            .foregroundStyle(Theme.gold)
            .shadow(color: .black.opacity(0.6), radius: 2)
            .offset(y: risen ? -46 : -8)
            .opacity(risen ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: 0.65)) { risen = true }
            }
            .accessibilityHidden(true)
    }
}
