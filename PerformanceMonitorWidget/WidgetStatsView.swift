import SwiftUI
import WidgetKit

struct WidgetStatsView: View {
    let stats: SystemStats
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        default:
            smallView
        }
    }

    // MARK: - Small Widget

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "speedometer")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.blue)
                Text("Monitor")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 2)

            WidgetBarRow(
                label: "CPU",
                icon: "cpu",
                value: stats.cpuUsage,
                color: barColor(stats.cpuUsage)
            )

            WidgetBarRow(
                label: "MEM",
                icon: "memorychip",
                value: stats.memoryUsagePercent,
                color: barColor(stats.memoryUsagePercent)
            )

            WidgetBarRow(
                label: "DSK",
                icon: "internaldrive",
                value: stats.diskUsagePercent,
                color: barColor(stats.diskUsagePercent)
            )

            Spacer(minLength: 0)

            Text("Updated \(Formatters.relativeTime(stats.timestamp))")
                .font(.system(size: 8))
                .foregroundStyle(.quaternary)
        }
        .padding(12)
    }

    // MARK: - Medium Widget

    private var mediumView: some View {
        HStack(spacing: 16) {
            CircularGaugeView(
                title: "CPU",
                value: stats.cpuUsage,
                color: barColor(stats.cpuUsage)
            )

            CircularGaugeView(
                title: "MEM",
                value: stats.memoryUsagePercent,
                color: barColor(stats.memoryUsagePercent)
            )

            CircularGaugeView(
                title: "Disk",
                value: stats.diskUsagePercent,
                color: barColor(stats.diskUsagePercent)
            )

            Spacer(minLength: 0)

            VStack(alignment: .trailing, spacing: 8) {
                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 1) {
                    Text("Memory")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("\(Formatters.bytes(stats.memoryFree)) free")
                        .font(.system(size: 10, design: .monospaced))
                }

                VStack(alignment: .trailing, spacing: 1) {
                    Text("Disk")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("\(Formatters.bytes(stats.diskFree)) free")
                        .font(.system(size: 10, design: .monospaced))
                }

                Spacer(minLength: 0)

                Text(Formatters.relativeTime(stats.timestamp))
                    .font(.system(size: 8))
                    .foregroundStyle(.quaternary)
            }
        }
        .padding(14)
    }

    private func barColor(_ value: Double) -> Color {
        Theme.statusColor(for: value)
    }
}

// MARK: - Widget Bar Row (Small)

private struct WidgetBarRow: View {
    let label: String
    let icon: String
    let value: Double
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 12)

            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .frame(width: 24, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.gray.opacity(0.15))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.6), color],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * min(value, 100) / 100)
                }
            }
            .frame(height: 5)

            Text(Formatters.percentageShort(value))
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
                .frame(width: 28, alignment: .trailing)
        }
    }
}

// MARK: - Circular Gauge (Medium)

private struct CircularGaugeView: View {
    let title: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.12), lineWidth: 4.5)

                Circle()
                    .trim(from: 0, to: min(value, 100) / 100)
                    .stroke(
                        color,
                        style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                Text(Formatters.percentageShort(value))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
            }
            .frame(width: 48, height: 48)

            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .lineLimit(1)
                .fixedSize()
        }
    }
}
