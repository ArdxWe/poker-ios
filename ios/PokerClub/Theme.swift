import SwiftUI

enum Theme {
    static let felt = Color(red: 48 / 255, green: 87 / 255, blue: 134 / 255)
    static let feltDeep = Color(red: 32 / 255, green: 59 / 255, blue: 96 / 255)
    static let feltSoft = Color(red: 232 / 255, green: 238 / 255, blue: 247 / 255)
    static let paper = Color(red: 232 / 255, green: 222 / 255, blue: 206 / 255)
    static let card = Color(red: 245 / 255, green: 236 / 255, blue: 220 / 255)
    static let field = Color(red: 255 / 255, green: 246 / 255, blue: 231 / 255)
    static let ink = Color(red: 35 / 255, green: 44 / 255, blue: 59 / 255)
    static let muted = Color(red: 86 / 255, green: 98 / 255, blue: 115 / 255)
    static let line = Color(red: 216 / 255, green: 201 / 255, blue: 180 / 255)
    static let danger = Color(red: 180 / 255, green: 35 / 255, blue: 24 / 255)
    static let gain = Color(red: 180 / 255, green: 35 / 255, blue: 24 / 255)
    static let loss = Color(red: 21 / 255, green: 122 / 255, blue: 69 / 255)
    static let white = Color(red: 255 / 255, green: 253 / 255, blue: 248 / 255)

    static func tone(_ value: Int?) -> Color {
        guard let value, value != 0 else { return muted }
        return value > 0 ? gain : loss
    }
}
