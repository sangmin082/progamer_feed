import SwiftUI

/// 닉네임과 종목을 고르는 화면. 첫 시작과 은퇴 후 새 선수 만들기에 같이 쓴다.
struct StartView: View {
    let title: String
    let subtitle: String
    let buttonTitle: String
    let onStart: (String, Discipline) -> Void

    @State private var nickname = ""
    @State private var discipline: Discipline = .moba
    @FocusState private var nameFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(Theme.heroGradient)
                    Text(title)
                        .font(.largeTitle.bold())
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.dim)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 28)

                VStack(alignment: .leading, spacing: 8) {
                    Text("선수 닉네임")
                        .font(.footnote.bold())
                        .foregroundStyle(Theme.dim)
                    TextField("신인", text: $nickname)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($nameFocused)
                        .padding(12)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("nicknameField")
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("종목")
                        .font(.footnote.bold())
                        .foregroundStyle(Theme.dim)
                    ForEach(Discipline.allCases) { item in
                        DisciplineRow(discipline: item, selected: item == discipline)
                            .onTapGesture {
                                discipline = item
                                nameFocused = false
                            }
                            .accessibilityIdentifier("discipline-\(item.rawValue)")
                    }
                }

                Button {
                    onStart(nickname, discipline)
                } label: {
                    Text(buttonTitle)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.black)
                }
                .accessibilityIdentifier("startButton")
            }
            .padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background.ignoresSafeArea())
    }
}

private struct DisciplineRow: View {
    let discipline: Discipline
    let selected: Bool

    /// 비중이 큰 순서로 두 능력치
    private var keyStats: String {
        Stat.allCases
            .sorted { discipline.weight($0) > discipline.weight($1) }
            .prefix(2)
            .map(\.name)
            .joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: discipline.symbol)
                .font(.title2)
                .frame(width: 40)
                .foregroundStyle(selected ? Theme.accent : Theme.dim)
            VStack(alignment: .leading, spacing: 3) {
                Text(discipline.name)
                    .font(.headline)
                Text(discipline.summary)
                    .font(.caption)
                    .foregroundStyle(Theme.dim)
                Text("핵심 능력치: \(keyStats)")
                    .font(.caption2)
                    .foregroundStyle(Theme.accent.opacity(0.9))
            }
            Spacer(minLength: 0)
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(selected ? Theme.accent : Theme.dim)
        }
        .padding(12)
        .background(selected ? Theme.cardRaised : Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? Theme.accent : .clear, lineWidth: 1.5))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}
