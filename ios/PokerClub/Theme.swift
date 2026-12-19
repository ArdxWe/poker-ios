import SwiftUI

enum Theme {
    static let navy = Color(hex: 0x182B45)
    static let sand = Color(hex: 0xFFEAD4)
    static let gold = Color(hex: 0xFFD992)
    static let ivory = Color(hex: 0xFFF6E4)
    static let mistTop = Color(hex: 0x668199)
    static let mistMid = Color(hex: 0x536E86)
    static let mist = Color(hex: 0x435D75)
    static let surface = Color(hex: 0x476178)
    static let surfaceHigh = Color(hex: 0x4A647C)
    static let ink = ivory
    static let muted = Color(hex: 0xF0F5FA)
    static let line = Color(hex: 0xB3C6D7)
    static let danger = Color(hex: 0xFFC8BE)
    static let gain = Color(hex: 0xFFC8BE)
    static let loss = Color(hex: 0xB5F5D6)
    static let field = Color.white.opacity(0.09)
    static let card = surface
    static let white = Color.white
    static let window = Color(hex: 0x192D46)

    static var backdrop: LinearGradient {
        LinearGradient(colors: [mistTop, mistMid, mist], startPoint: .top, endPoint: .bottom)
    }

    static func tone(_ value: Int?) -> Color {
        guard let value, value != 0 else { return muted }
        return value > 0 ? gain : loss
    }

    static func display(_ size: CGFloat) -> Font {
        .custom("CormorantGaramond-LightItalic", size: size)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension View {
    func clubScreen() -> some View {
        self
            .background(Theme.backdrop.ignoresSafeArea())
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
