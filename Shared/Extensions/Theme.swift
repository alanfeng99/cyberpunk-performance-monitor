import SwiftUI

enum Theme {
    // MARK: - Status Colors

    static func statusColor(for percentage: Double) -> Color {
        switch percentage {
        case ..<50:
            return .green
        case 50..<80:
            return .orange
        default:
            return .red
        }
    }

    static func statusGradient(for percentage: Double) -> LinearGradient {
        let color = statusColor(for: percentage)
        return LinearGradient(
            colors: [color.opacity(0.8), color],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    // MARK: - Accent Colors

    static let accentBlue = Color(red: 0.35, green: 0.55, blue: 1.0)
    static let accentTeal = Color(red: 0.25, green: 0.75, blue: 0.8)

    static let headerGradient = LinearGradient(
        colors: [accentBlue.opacity(0.15), accentTeal.opacity(0.08)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Backgrounds

    static let cardBackground = Color(nsColor: .controlBackgroundColor)
    static let elevatedBackground = Color(nsColor: .windowBackgroundColor)

    // MARK: - Text

    static let secondaryText = Color.secondary
    static let tertiaryText = Color.secondary.opacity(0.6)

    // MARK: - Spacing & Sizing

    static let spacing: CGFloat = 12
    static let cornerRadius: CGFloat = 12
    static let barHeight: CGFloat = 6
    static let gaugeSize: CGFloat = 52
    static let gaugeLineWidth: CGFloat = 5
    static let iconSize: CGFloat = 28
}
