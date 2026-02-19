import SwiftUI

struct ProcessRowView: View {
    let process: AppProcessInfo
    let onTerminate: () -> Void
    let onForceTerminate: () -> Void

    @State private var isHovered = false

    private var memoryMB: Double {
        Double(process.memoryUsage) / (1024 * 1024)
    }

    private var memoryColor: Color {
        switch memoryMB {
        case ..<200:
            return Theme.safeGreen
        case 200..<500:
            return Theme.warningAmber
        default:
            return Theme.alertRed
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            // App icon
            Group {
                if let icon = process.icon {
                    Image(nsImage: icon)
                        .resizable()
                } else {
                    Image(systemName: "app.fill")
                        .resizable()
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .frame(width: 28, height: 28)
            .cornerRadius(6)

            // Name + PID
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(process.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.primaryText)
                        .lineLimit(1)

                    if process.isActive {
                        Circle()
                            .fill(Theme.safeGreen)
                            .frame(width: 5, height: 5)
                            .hudGlow(Theme.safeGreen, radius: 4)
                    }
                }

                Text("PID \(process.id)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Theme.tertiaryText)
            }

            Spacer()

            // Memory usage with mini bar
            VStack(alignment: .trailing, spacing: 3) {
                Text(Formatters.bytes(process.memoryUsage))
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(memoryColor)

                // Mini memory bar (continuous with glow — too small for segments)
                GeometryReader { _ in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(Theme.surfaceBorder)
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(memoryColor)
                            .frame(width: max(2, min(memoryMB / 10, 48)))
                            .hudGlow(memoryColor, radius: 3)
                    }
                }
                .frame(width: 48, height: 3)
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isHovered ? Theme.cyan.opacity(0.06) : .clear)
        )
        .overlay(
            isHovered
                ? RoundedRectangle(cornerRadius: 6)
                    .stroke(Theme.cyan.opacity(0.2), lineWidth: 0.5)
                : nil
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
        .contentShape(Rectangle())
        .contextMenu {
            Button("Quit") { onTerminate() }
            Button("Force Quit") { onForceTerminate() }
                .foregroundStyle(.red)
        }
    }
}
