import AppKit
import SwiftUI

/// "Grafit": dark only, black / white / gray. No other colors.
enum Theme {
    static let background = Color(hex: 0x161617)
    static let card = Color(hex: 0x1F1F21)
    static let tile = Color(hex: 0x28282B)
    static let border = Color(hex: 0x333337)
    static let hairline = Color(hex: 0x29292C)
    static let text = Color(hex: 0xEFEFF0)
    static let muted = Color(hex: 0x8C8C93)
    static let stroke = Color(hex: 0xC4C4C9)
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

/// Card surface: #1F1F21 fill with a 1px border.
extension View {
    func card(radius: CGFloat = 14, stroke: Color = Theme.border, lineWidth: CGFloat = 1) -> some View {
        background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(stroke, lineWidth: lineWidth))
    }
}

/// "Açık | Kapalı" segmented control. The active side is filled with the text color.
struct OnOffControl: View {
    let isOn: Bool
    let set: (Bool) -> Void

    var body: some View {
        HStack(spacing: 0) {
            segment(L10n.t("On", "Açık"), active: isOn) { set(true) }
            segment(L10n.t("Off", "Kapalı"), active: !isOn) { set(false) }
        }
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Theme.border, lineWidth: 1))
    }

    private func segment(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Text(title)
            .font(.system(size: 12, weight: active ? .medium : .regular))
            .foregroundStyle(active ? Theme.background : Theme.muted)
            .padding(.horizontal, 11)
            .padding(.vertical, 4)
            .background(active ? Theme.text : Color.clear)
            .contentShape(Rectangle())
            .onTapGesture { if !active { action() } }
    }
}
