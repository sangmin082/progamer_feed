import SwiftUI

/// 성별을 고르는 두 칸 버튼
struct GenderPicker: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Gender.allCases, id: \.self) { gender in
                let selected = model.state.gender == gender
                Button {
                    model.setGender(gender)
                } label: {
                    Text(gender.name)
                        .font(.display(16))
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                }
                .buttonStyle(ChunkyButtonStyle(
                    fill: selected ? Theme.yellow : Theme.tabOff,
                    text: selected ? Theme.ink : Theme.faint,
                    radius: 12, depth: 3
                ))
                .accessibilityIdentifier("gender-\(gender.rawValue)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

/// 꾸미기 탭: 성별과 부위별 아이템. 골드로 사고, 산 것은 은퇴해도 남는다.
struct WardrobeView: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("골드로 사서 바로 착용해요. 한 번 산 아이템은 은퇴해도 남습니다.")
                .font(.label(13))
                .foregroundStyle(Theme.faint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            GenderPicker()
            ForEach(CosmeticSlot.allCases, id: \.self) { slot in
                VStack(alignment: .leading, spacing: 6) {
                    Text(slot.name)
                        .font(.display(16))
                        .foregroundStyle(.white)
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(Cosmetic.items(in: slot)) { item in
                                CosmeticCard(item: item)
                            }
                        }
                        .padding(.bottom, 5)
                        .padding(.horizontal, 1)
                    }
                    .scrollIndicators(.hidden)
                }
            }
        }
    }
}

private struct CosmeticCard: View {
    @Environment(GameModel.self) private var model
    let item: Cosmetic

    var body: some View {
        let state = model.state
        let owned = state.owns(item)
        let wearing = state.equipped(item.slot) == item
        let affordable = owned || state.gold >= item.price
        Button {
            model.wear(item)
        } label: {
            VStack(spacing: 4) {
                Image(item.thumbnail(for: state.gender))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 56, height: 56)
                Text(item.name)
                    .font(.label(12))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Group {
                    if wearing {
                        Chip(text: "착용 중", color: Theme.mint, size: 11)
                    } else if owned {
                        Chip(text: "착용하기", color: .white, size: 11)
                    } else {
                        Chip(text: KoreanNumber.format(item.price) + " 골드", color: affordable ? Theme.yellow : Theme.disabledInk, size: 11)
                    }
                }
                .fixedSize()
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 8)
            .frame(width: 92)
            .opacity(affordable ? 1 : 0.6)
        }
        .buttonStyle(ChunkyButtonStyle(fill: wearing ? Color(hex: 0xC4F5DA) : Theme.cream, radius: 14, depth: 3))
        .disabled(!affordable)
        .accessibilityIdentifier("cosmetic-\(item.id)")
    }
}
