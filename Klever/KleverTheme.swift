import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: 1.0
        )
    }
}

extension KleverTheme {
    var accent: Color { Color(hex: accentHex) }
    var accent2: Color { Color(hex: accent2Hex) }
    var background: Color { Color(hex: backgroundHex) }
    var card: Color { Color(hex: cardHex) }
    var ink: Color { Color(hex: inkHex) }
    var text: Color { Color(hex: 0xF0EBFF) }
    var dim: Color { Color(hex: 0xA89DCC) }

    var gradient: LinearGradient {
        LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
