import SwiftUI
import UIKit

// Colors follow design/Cortana-V1.png. Text uses native semantic sizes.
enum PreviewTheme {
    static let background = color(light: 0xF5F9FB, dark: 0x06151F)
    static let panel = color(light: 0xFFFFFF, dark: 0x122936)
    static let ink = color(light: 0x172A38, dark: 0xEAF2F6)
    static let secondary = color(light: 0x5C7281, dark: 0x9BAFBA)
    static let line = color(light: 0xD9E5EA, dark: 0x26434F)
    static let accent = color(light: 0x007E90, dark: 0x64DDEA)
    static let onAccent = color(light: 0xFFFFFF, dark: 0x06232D)
    static let soft = color(light: 0xE0F3F5, dark: 0x103B47)
    static let user = color(light: 0x007E90, dark: 0x007E90)

    private static func color(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 255) / 255,
                           green: CGFloat((hex >> 8) & 255) / 255,
                           blue: CGFloat(hex & 255) / 255, alpha: 1)
        })
    }
}

struct CortanaOrb: View {
    var size: CGFloat = 44

    var body: some View {
        Image("CortanaArtwork")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.23))
            .accessibilityHidden(true)
    }
}
