import SwiftUI

/// 닉네임과 종목을 고르는 화면. 첫 시작과 은퇴 후 새 선수 만들기에 같이 쓴다.
struct StartView: View {
    let title: String
    let subtitle: String
    let buttonTitle: String
    /// 종목별 마스터리 (은퇴 화면에서는 이번 은퇴로 오를 값까지 더해서 보여 준다)
    var mastery: [Discipline: Int] = [:]
    var onCancel: (() -> Void)?
    let onStart: (String, Discipline) -> Void

    @Environment(GameModel.self) private var model
    @State private var nickname = ""
    @State private var discipline: Discipline = .moba
    @FocusState private var nameFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 6) {
                    InkText(title, font: .display(36), color: Theme.yellow, width: 3)
                    Text(subtitle)
                        .font(.label(15))
                        .foregroundStyle(Theme.faint)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 10)

                hero
                GenderPicker()

                VStack(alignment: .leading, spacing: 6) {
                    Text("선수 닉네임")
                        .font(.label(14))
                        .foregroundStyle(Theme.faint)
                    TextField("", text: $nickname, prompt: Text("신인").foregroundStyle(Theme.muted.opacity(0.6)))
                        .font(.display(20))
                        .foregroundStyle(Theme.ink)
                        .tint(Theme.pink)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($nameFocused)
                        .padding(.horizontal, 14)
                        .frame(height: 48)
                        .panel(radius: 15)
                        .accessibilityIdentifier("nicknameField")
                        .accessibilityLabel("선수 닉네임")
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("종목")
                        .font(.label(14))
                        .foregroundStyle(Theme.faint)
                    ForEach(Discipline.allCases) { item in
                        Button {
                            discipline = item
                            nameFocused = false
                        } label: {
                            DisciplineRow(discipline: item, selected: item == discipline, mastery: mastery[item] ?? 0)
                        }
                        .buttonStyle(ChunkyButtonStyle(fill: item == discipline ? Theme.yellow : Theme.cream, radius: 17, depth: item == discipline ? 4 : 3))
                        .accessibilityIdentifier("discipline-\(item.rawValue)")
                        .accessibilityAddTraits(item == discipline ? .isSelected : [])
                    }
                }

                Button {
                    onStart(nickname, discipline)
                } label: {
                    Text(buttonTitle)
                        .font(.display(22))
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                }
                .buttonStyle(ChunkyButtonStyle(fill: Theme.pink, text: .white, radius: 18, line: 4, depth: 5))
                .accessibilityIdentifier("startButton")

                if let onCancel {
                    Button("계속 뛸게요", action: onCancel)
                        .font(.label(16))
                        .foregroundStyle(Theme.faint)
                        .padding(.vertical, 4)
                        .accessibilityIdentifier("cancelButton")
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollIndicators(.hidden)
        .background(Theme.background.ignoresSafeArea())
    }

    /// 방에 앉아 있는 선수 그림
    private var hero: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return SceneView(background: "bgBedroom", mood: .idle, look: model.state.look, beat: 0)
            .clipShape(shape)
            .overlay { shape.strokeBorder(Theme.ink, lineWidth: 4) }
            .background { shape.fill(Theme.ink).offset(y: 5) }
            .padding(.bottom, 5)
            .padding(.horizontal, 28)
    }
}

private struct DisciplineRow: View {
    let discipline: Discipline
    let selected: Bool
    var mastery = 0

    /// 비중이 큰 순서로 두 능력치
    private var keyStats: String {
        Stat.allCases
            .sorted { discipline.weight($0) > discipline.weight($1) }
            .prefix(2)
            .map(\.name)
            .joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 10) {
            ArtIcon(discipline.art, size: 40)
                .frame(width: 46)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(discipline.name)
                        .font(.display(17))
                    Chip(text: keyStats, color: .white, size: 11)
                        .fixedSize()
                }
                Text(mastery > 0 ? "마스터리 Lv.\(mastery) · \(discipline.masteryText(points: mastery)) (영구)" : discipline.summary)
                    .font(.label(13))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
            ZStack {
                Circle().fill(selected ? Theme.good : .white)
                Circle().strokeBorder(Theme.ink, lineWidth: 3)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: 26, height: 26)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
