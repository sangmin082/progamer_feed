import Foundation

public enum Gender: String, Codable, CaseIterable, Sendable {
    case male, female

    public var name: String { self == .male ? "남자" : "여자" }
}

/// 꾸미기 부위
public enum CosmeticSlot: String, Codable, CaseIterable, Sendable {
    case outfit, hair, headset, chair, accessory

    public var name: String {
        switch self {
        case .outfit: return "옷"
        case .hair: return "머리 색"
        case .headset: return "헤드셋"
        case .chair: return "의자"
        case .accessory: return "액세서리"
        }
    }
}

/// 꾸미기 아이템. 능력치에는 영향이 없고, 한 번 사면 은퇴해도 남는다.
public struct Cosmetic: Identifiable, Equatable, Sendable {
    public let slot: CosmeticSlot
    /// 그림 이름에 쓰는 키 (예: "Cyan")
    public let key: String
    public let name: String
    /// 0이면 처음부터 가지고 있다
    public let price: Double

    public var id: String { slot.rawValue + "-" + key }

    public static let all: [Cosmetic] = [
        Cosmetic(slot: .outfit, key: "Cyan", name: "하늘 후드티", price: 0),
        Cosmetic(slot: .outfit, key: "Pink", name: "핑크 후드티", price: 3_000),
        Cosmetic(slot: .outfit, key: "Mint", name: "민트 후드티", price: 40_000),
        Cosmetic(slot: .outfit, key: "Jersey", name: "팀 유니폼", price: 800_000),
        Cosmetic(slot: .outfit, key: "Suit", name: "시상식 정장", price: 30_000_000),
        Cosmetic(slot: .outfit, key: "Gold", name: "황금 자켓", price: 5_000_000_000),

        Cosmetic(slot: .hair, key: "Black", name: "검은 머리", price: 0),
        Cosmetic(slot: .hair, key: "Brown", name: "갈색 염색", price: 2_000),
        Cosmetic(slot: .hair, key: "Blonde", name: "금발 염색", price: 60_000),
        Cosmetic(slot: .hair, key: "Pink", name: "핑크 염색", price: 2_000_000),
        Cosmetic(slot: .hair, key: "Sky", name: "하늘색 염색", price: 200_000_000),

        Cosmetic(slot: .headset, key: "Yellow", name: "노랑 헤드셋", price: 0),
        Cosmetic(slot: .headset, key: "Pink", name: "핑크 헤드셋", price: 5_000),
        Cosmetic(slot: .headset, key: "White", name: "화이트 헤드셋", price: 150_000),
        Cosmetic(slot: .headset, key: "Cat", name: "고양이 귀", price: 8_000_000),
        Cosmetic(slot: .headset, key: "Gold", name: "황금 헤드셋", price: 1_000_000_000),

        Cosmetic(slot: .chair, key: "Violet", name: "보라 의자", price: 0),
        Cosmetic(slot: .chair, key: "Pink", name: "핑크 의자", price: 10_000),
        Cosmetic(slot: .chair, key: "Red", name: "레이싱 의자", price: 400_000),
        Cosmetic(slot: .chair, key: "Black", name: "블랙 에디션", price: 60_000_000),
        Cosmetic(slot: .chair, key: "Throne", name: "챔피언 왕좌", price: 20_000_000_000),

        Cosmetic(slot: .accessory, key: "None", name: "없음", price: 0),
        Cosmetic(slot: .accessory, key: "Glasses", name: "동글 안경", price: 8_000),
        Cosmetic(slot: .accessory, key: "Sunglasses", name: "선글라스", price: 250_000),
        Cosmetic(slot: .accessory, key: "Star", name: "별 스티커", price: 5_000_000),
        Cosmetic(slot: .accessory, key: "Crown", name: "왕관", price: 50_000_000_000),
    ]

    public static func find(_ id: String) -> Cosmetic? { all.first { $0.id == id } }

    public static func items(in slot: CosmeticSlot) -> [Cosmetic] { all.filter { $0.slot == slot } }

    public static func basic(_ slot: CosmeticSlot) -> Cosmetic { all.first { $0.slot == slot }! }
}

extension GameState {
    public func owns(_ item: Cosmetic) -> Bool {
        item.price == 0 || ownedCosmetics.contains(item.id)
    }

    /// 그 부위에 지금 착용한 아이템
    public func equipped(_ slot: CosmeticSlot) -> Cosmetic {
        if let id = equippedCosmetics[slot.rawValue], let item = Cosmetic.find(id), item.slot == slot, owns(item) {
            return item
        }
        return Cosmetic.basic(slot)
    }

    public func canBuy(_ item: Cosmetic) -> Bool {
        !owns(item) && gold >= item.price
    }

    /// 가진 것은 착용하고, 없는 것은 사서 바로 착용한다.
    @discardableResult
    public mutating func wear(_ item: Cosmetic) -> Bool {
        if !owns(item) {
            guard gold >= item.price else { return false }
            gold -= item.price
            ownedCosmetics.append(item.id)
        }
        equippedCosmetics[item.slot.rawValue] = item.id
        return true
    }
}
