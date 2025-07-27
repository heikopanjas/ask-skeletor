import SwiftUI

enum ChatColors: Hashable {
    case greyBlue
    case taupe
    case warmGrey
    case crimson
    case darkBrown

    // Blue & Red
    case spaceCadet
    case manatee
    case aliceBlue
    case imperialRed
    case amaranthRed

    // DR01: ["#AAB7BF", "#736356", "#BFB1A8", "#AD1D1D", "#261201"],
    // DR02: ["#84754A", "#3A3124", "#96937D", "#B9ADA4", "#0D0000"],
    // DR03: ["#BF7C2A", "#C09C6F", "#5F503E", "#9C9C9C", "#E1E4E1"],
    // DR04: ["#84764B", "#B7B183", "#372E2D", "#ВСВЗА6", "#DBD7D3"],
    // DR05: ["#AF2E1B", "#CC6324", "#3B4B59", "#BFA07A", "#D9C3B0"],
    // DR06: ["#ED8008", "#ED3F1C", "#BF1B1B", "#736B1E", "#D9D2C6"],

    var color: Color {
        switch self {
            case .greyBlue:
                return Color(hex: "#AAB7BF")
            case .taupe:
                return Color(hex: "#736356")
            case .warmGrey:
                return Color(hex: "#BFB1A8")
            case .crimson:
                return Color(hex: "#AD1D1D")
            case .darkBrown:
                return Color(hex: "#261201")
            case .spaceCadet:
                return Color(hex: "#2B2D42")
            case .manatee:
                return Color(hex: "#8D99AE")
            case .aliceBlue:
                return Color(hex: "#EDF2F4")
            case .imperialRed:
                return Color(hex: "#EF233C")
            case .amaranthRed:
                return Color(hex: "#D90429")
        }
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a: UInt64
        let r: UInt64
        let g: UInt64
        let b: UInt64
        switch hex.count {
            case 3:  // RGB (12-bit)
                (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
            case 6:  // RGB (24-bit)
                (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
            case 8:  // ARGB (32-bit)
                (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
            default:
                (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
