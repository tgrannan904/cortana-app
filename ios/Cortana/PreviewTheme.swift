import SwiftUI
import UIKit

// Colors from the owner's HTML reference; standard semantic text sizes scale with iOS.
enum PreviewTheme {
    static let background = color(light: 0xF8F9FC, dark: 0x0B111E)
    static let panel = color(light: 0xFFFFFF, dark: 0x111B2B)
    static let ink = color(light: 0x182331, dark: 0xE9F1F9)
    static let secondary = color(light: 0x687785, dark: 0x9EAFC1)
    static let line = color(light: 0xE1E7ED, dark: 0x253449)
    static let accent = color(light: 0x087F94, dark: 0x69E4F2)
    static let onAccent = color(light: 0xFFFFFF, dark: 0x09232B)
    static let soft = color(light: 0xE6F5F8, dark: 0x152E40)
    static let user = color(light: 0x0B7689, dark: 0x176F83)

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
    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [Color(red: 0.47, green: 0.89, blue: 0.94),
                                         Color(red: 0.09, green: 0.41, blue: 0.50),
                                         Color(red: 0.09, green: 0.22, blue: 0.30)],
                                 center: .topLeading, startRadius: 0, endRadius: 45))
            .overlay(Circle().stroke(.white.opacity(0.4), lineWidth: 1).padding(8))
            .overlay(Image(systemName: "diamond").font(.body).foregroundStyle(.white))
            .frame(width: 44, height: 44)
            .accessibilityHidden(true)
    }
}
