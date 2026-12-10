import AppKit
import SwiftUI

/// Soft, warm, pastel look. Every color has a light and a dark value.
enum Theme {
    static let background = dynamic(light: 0xFBF7F2, dark: 0x1D1A19)
    static let surface = dynamic(light: 0xFFFFFF, dark: 0x282423)
    static let sunken = dynamic(light: 0xF4EEE7, dark: 0x332E2C)
    static let ink = dynamic(light: 0x3B3431, dark: 0xF4EEE8)
    static let muted = dynamic(light: 0x948983, dark: 0xA89D96)
    static let hairline = dynamic(light: 0xEDE5DC, dark: 0x3A3432)
    static let off = dynamic(light: 0xE6DED6, dark: 0x45403D)

    static let logo = LinearGradient(
        colors: [Color(hex: 0xF6B8C3), Color(hex: 0xF9CBA7)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        })
    }
}

/// One pastel per app: a soft background tone and a deeper "ink" for symbols and switches.
struct Pastel {
    let soft: Color
    let ink: Color

    init(soft: UInt32, ink: UInt32, darkSoft: UInt32, darkInk: UInt32) {
        self.soft = Theme.dynamic(light: soft, dark: darkSoft)
        self.ink = Theme.dynamic(light: ink, dark: darkInk)
    }

    static let sky = Pastel(soft: 0xDDEBFF, ink: 0x6A97E6, darkSoft: 0x26303F, darkInk: 0x8DB4FF)
    static let peach = Pastel(soft: 0xFFE4D4, ink: 0xE8916A, darkSoft: 0x3D2C25, darkInk: 0xFFAE85)
    static let mint = Pastel(soft: 0xD8F3E4, ink: 0x58B587, darkSoft: 0x223630, darkInk: 0x7FD9A7)
    static let lavender = Pastel(soft: 0xE9E1FF, ink: 0x937EE4, darkSoft: 0x2E2A40, darkInk: 0xB7A6FF)
    static let butter = Pastel(soft: 0xFFF1C9, ink: 0xBF971C, darkSoft: 0x3A3322, darkInk: 0xF2D06B)
}

extension Color {
    init(hex: UInt32) {
        self.init(nsColor: NSColor(hex: hex))
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// A small, soft pill switch tinted with the app's color.
struct PillToggleStyle: ToggleStyle {
    var tint: Color
    var small = false

    func makeBody(configuration: Configuration) -> some View {
        let width: CGFloat = small ? 30 : 36
        let height: CGFloat = small ? 18 : 21
        HStack(spacing: 10) {
            configuration.label
            Capsule()
                .fill(configuration.isOn ? tint : Theme.off)
                .frame(width: width, height: height)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle()
                        .fill(.white)
                        .shadow(color: .black.opacity(0.15), radius: 1.5, y: 1)
                        .padding(2.5)
                }
                .animation(.spring(duration: 0.25), value: configuration.isOn)
                .contentShape(Capsule())
                .onTapGesture { configuration.isOn.toggle() }
        }
    }
}

/// A rounded card on the warm background, with a very soft shadow.
struct Card: ViewModifier {
    var fill: Color = Theme.surface
    var stroke: Color = Theme.hairline
    var radius: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(stroke, lineWidth: 1))
            .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
    }
}

extension View {
    func card(fill: Color = Theme.surface, stroke: Color = Theme.hairline, radius: CGFloat = 18) -> some View {
        modifier(Card(fill: fill, stroke: stroke, radius: radius))
    }
}
