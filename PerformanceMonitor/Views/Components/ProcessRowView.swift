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
            return .green
        case 200..<500:
            return .orange
        default:
            return .red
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
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 28, height: 28)
            .cornerRadius(6)

            // Name + PID
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(process.name)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)

                    if process.isActive {
                        Circle()
                            .fill(.green)
                            .frame(width: 5, height: 5)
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

                // Mini memory bar
                GeometryReader { _ in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(Color.gray.opacity(0.12))
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(memoryColor.opacity(0.6))
                            .frame(width: max(2, min(memoryMB / 10, 48)))
                    }
                }
                .frame(width: 48, height: 3)
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isHovered ? Color.gray.opacity(0.08) : .clear)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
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
