import SwiftUI

extension Trait {
    /// 특성 카드에 쓰는 그림
    var art: String {
        switch effect {
        case .stat(let stat, _): return stat.art
        case .power: return "icPower"
        case .tap: return "icTap"
        case .autoTap: return "icAuto"
        case .salary: return "icSalary"
        case .stream: return "icStream"
        case .prize: return "icTrophy"
        case .fans: return "icFan"
        case .trainingDiscount: return "icTabTraining"
        }
    }

    var tint: Color {
        switch effect {
        case .stat(let stat, _): return stat.tint
        case .power: return Color(hex: 0xBEEBFF)
        case .tap, .prize: return Color(hex: 0xFFE9A8)
        case .autoTap, .trainingDiscount: return Color(hex: 0xD6CCFF)
        case .salary: return Color(hex: 0xC4F5DA)
        case .stream, .fans: return Color(hex: 0xFFC9D6)
        }
    }
}

/// 엔진의 값과 직접 그린 그림을 잇는다.
extension Stat {
    var art: String {
        switch self {
        case .mechanics: return "icMechanics"
        case .strategy: return "icStrategy"
        case .mental: return "icMental"
        case .teamwork: return "icTeamwork"
        case .focus: return "icFocus"
        }
    }

    var gearArt: String {
        switch self {
        case .mechanics: return "icGearMouse"
        case .strategy: return "icGearNote"
        case .mental: return "icGearChair"
        case .teamwork: return "icGearHeadset"
        case .focus: return "icGearMonitor"
        }
    }

    /// 아이콘 타일의 바탕색
    var tint: Color {
        switch self {
        case .mechanics: return Color(hex: 0xBEEBFF)
        case .strategy: return Color(hex: 0xFFE9A8)
        case .mental: return Color(hex: 0xFFC9D6)
        case .teamwork: return Color(hex: 0xD6CCFF)
        case .focus: return Color(hex: 0xC4F5DA)
        }
    }
}

extension Discipline {
    var art: String {
        switch self {
        case .moba: return "icTeamwork"
        case .rts: return "icStrategy"
        case .fps: return "icFocus"
        case .fighting: return "icFist"
        }
    }
}

extension Tier {
    /// 리그가 오르면 방이 바뀐다
    var backgroundArt: String {
        switch self {
        case .pcBang: return "bgPcBang"
        case .amateur, .trainee: return "bgBedroom"
        case .secondDivision, .firstDivision, .playoffs: return "bgTeamRoom"
        case .international, .worlds: return "bgArena"
        }
    }
}

/// 캐릭터 표정
enum Mood: Equatable {
    case idle, focus, win, lose

    /// 표정 층
    var art: String {
        switch self {
        case .idle: return "chFaceIdle"
        case .focus: return "chFaceFocus"
        case .win: return "chFaceWin"
        case .lose: return "chFaceLose"
        }
    }
}

/// 캐릭터를 이루는 그림 층들
struct CharacterLook: Equatable {
    var chair = "chChairViolet"
    var outfit = "chOutfitCyan"
    var hand = "chHandCyan"
    var hair = "chHairMBlack"
    var headset = "chHeadsetYellow"
    var accessory: String?
}

extension GameState {
    var look: CharacterLook {
        let accessory = equipped(.accessory).key
        return CharacterLook(
            chair: "chChair" + equipped(.chair).key,
            outfit: "chOutfit" + equipped(.outfit).key,
            hand: "chHand" + equipped(.outfit).key,
            hair: "chHair" + (gender == .male ? "M" : "F") + equipped(.hair).key,
            headset: "chHeadset" + equipped(.headset).key,
            accessory: accessory == "None" ? nil : "chAcc" + accessory
        )
    }
}

extension Cosmetic {
    /// 꾸미기 탭의 미리보기 그림
    func thumbnail(for gender: Gender) -> String {
        switch slot {
        case .outfit: return "thOutfit" + key
        case .hair: return "thHair" + (gender == .male ? "M" : "F") + key
        case .headset: return "thHeadset" + key
        case .chair: return "thChair" + key
        case .accessory: return "thAcc" + key
        }
    }
}

extension Opponent {
    /// 상대 팀 문장 색. 이름이 같으면 항상 같은 색이 나온다.
    var crestColor: Color {
        let palette = [Theme.red, Theme.violet, Theme.cyan, Theme.orange, Theme.mint, Theme.pink, Theme.yellow]
        let sum = name.unicodeScalars.reduce(0) { ($0 + Int($1.value)) % 9973 }
        return palette[sum % palette.count]
    }
}

/// 상대 팀 문장
struct CrestView: View {
    let color: Color
    var size: CGFloat = 46

    var body: some View {
        ZStack {
            Image("icCrest")
                .resizable()
                .interpolation(.high)
                .colorMultiply(color)
            Image("icCrestMark")
                .resizable()
                .interpolation(.high)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
