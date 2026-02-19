import SwiftUI

enum Theme {
    // MARK: - HUD Color Palette

    static let deepSpace = Color(red: 0.039, green: 0.055, blue: 0.090)       // #0A0E17
    static let panelBackground = Color(red: 0.047, green: 0.063, blue: 0.110) // #0C101C
    static let surfaceDark = Color(red: 0.059, green: 0.078, blue: 0.133)     // #0F1422
    static let surfaceBorder = Color(red: 0.098, green: 0.133, blue: 0.200)   // #192233

    static let cyan = Color(red: 0, green: 1.0, blue: 1.0)                    // #00FFFF
    static let holographicBlue = Color(red: 0, green: 0.502, blue: 1.0)       // #0080FF
    static let safeGreen = Color(red: 0, green: 1.0, blue: 0.6)              // #00FF99
    static let warningAmber = Color(red: 1.0, green: 0.749, blue: 0)         // #FFBF00
    static let alertRed = Color(red: 1.0, green: 0.2, blue: 0.2)            // #FF3333
    static let claudePurple = Color(red: 0.6, green: 0.4, blue: 1.0)        // #9966FF

    // MARK: - Status Colors

    static func statusColor(for percentage: Double) -> Color {
        switch percentage {
        case ..<50:
            return safeGreen
        case 50..<80:
            return warningAmber
        default:
            return alertRed
        }
    }

    // MARK: - Text Colors

    static let primaryText = Color.white
    static let secondaryText = cyan.opacity(0.7)
    static let tertiaryText = cyan.opacity(0.4)

    // MARK: - Spacing & Sizing

    static let spacing: CGFloat = 12
    static let cornerRadius: CGFloat = 10
    static let barHeight: CGFloat = 5
    static let gaugeSize: CGFloat = 56
    static let gaugeLineWidth: CGFloat = 3.5
    static let iconSize: CGFloat = 28
}

// MARK: - HUD Glow Modifier

struct HUDGlowModifier: ViewModifier {
    let color: Color
    let radius: CGFloat

    init(color: Color = Theme.cyan, radius: CGFloat = 8) {
        self.color = color
        self.radius = radius
    }

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(0.6), radius: radius * 0.3)
            .shadow(color: color.opacity(0.3), radius: radius * 0.7)
            .shadow(color: color.opacity(0.15), radius: radius)
    }
}

// MARK: - HUD Card Modifier

struct HUDCardModifier: ViewModifier {
    let glowColor: Color

    init(glowColor: Color = Theme.cyan) {
        self.glowColor = glowColor
    }

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .fill(Theme.surfaceDark.opacity(0.85))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .stroke(glowColor.opacity(0.3), lineWidth: 1)
            )
            .shadow(color: glowColor.opacity(0.15), radius: 6)
    }
}

// MARK: - View Extensions

extension View {
    func hudGlow(_ color: Color = Theme.cyan, radius: CGFloat = 8) -> some View {
        modifier(HUDGlowModifier(color: color, radius: radius))
    }

    func hudCard(glow: Color = Theme.cyan) -> some View {
        modifier(HUDCardModifier(glowColor: glow))
    }
}
