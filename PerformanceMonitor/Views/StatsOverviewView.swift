import SwiftUI

struct StatsOverviewView: View {
    @ObservedObject var viewModel: MonitorViewModel
    @State private var isPurging = false
    @State private var statusMessage: String?

    private var claudeCPUDetail: String? {
        guard let claude = viewModel.claudeUsage else { return nil }
        return "Claude: \(Formatters.percentage(claude.totalCPU)) (\(claude.processCount) proc)"
    }

    private var claudeMemDetail: String? {
        guard let claude = viewModel.claudeUsage else { return nil }
        return "Claude: \(Formatters.bytes(claude.totalMemory)) (\(claude.processCount) proc)"
    }

    var body: some View {
        VStack(spacing: 10) {
            StatCardView(
                title: "CPU",
                icon: "cpu",
                value: Formatters.percentage(viewModel.stats.cpuUsage),
                percentage: viewModel.stats.cpuUsage,
                detail: nil,
                claudeDetail: claudeCPUDetail
            )

            StatCardView(
                title: "Memory",
                icon: "memorychip",
                value: Formatters.bytes(viewModel.stats.memoryUsed),
                percentage: viewModel.stats.memoryUsagePercent,
                detail: "\(Formatters.bytes(viewModel.stats.memoryFree)) free of \(Formatters.bytes(viewModel.stats.memoryTotal))",
                claudeDetail: claudeMemDetail
            )

            StatCardView(
                title: "Disk",
                icon: "internaldrive",
                value: Formatters.bytes(viewModel.stats.diskUsed),
                percentage: viewModel.stats.diskUsagePercent,
                detail: "\(Formatters.bytes(viewModel.stats.diskFree)) free of \(Formatters.bytes(viewModel.stats.diskTotal))",
                claudeDetail: nil
            )

            if let claude = viewModel.claudeUsage, claude.isStale {
                StaleClaudeBanner(info: claude)
            }

            Button(action: purgeMemory) {
                HStack(spacing: 6) {
                    if isPurging {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    Text(isPurging ? "Releasing..." : "Release Memory")
                        .font(.system(size: 13, weight: .medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accentBlue)
            .disabled(isPurging)

            if let statusMessage {
                Text(statusMessage)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.accentBlue)
                    .transition(.opacity)
            }
        }
        .padding(Theme.spacing)
        .animation(.easeInOut(duration: 0.3), value: statusMessage)
        .animation(.easeInOut(duration: 0.3), value: viewModel.claudeUsage != nil)
    }

    private func purgeMemory() {
        isPurging = true
        statusMessage = nil
        MemoryPurgeService.purge { result in
            DispatchQueue.main.async {
                isPurging = false
                viewModel.refresh()

                if result.claudeProcessesKilled > 0 {
                    statusMessage = "Killed \(result.claudeProcessesKilled) stale Claude processes"
                } else if result.purgeSuccess {
                    statusMessage = "Memory released"
                }

                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    statusMessage = nil
                }
            }
        }
    }
}

// MARK: - Stale Banner

private struct StaleClaudeBanner: View {
    let info: ClaudeResourceUsage

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 11, weight: .semibold))
            Text("\(info.processCount) stale processes — use Release Memory to clean up")
                .font(.system(size: 11, weight: .medium))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .fill(Color.orange.gradient)
        )
    }
}

// MARK: - Stat Card

private struct StatCardView: View {
    let title: String
    let icon: String
    let value: String
    let percentage: Double
    let detail: String?
    let claudeDetail: String?

    var body: some View {
        HStack(spacing: 12) {
            // Circular gauge
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.12), lineWidth: Theme.gaugeLineWidth)

                Circle()
                    .trim(from: 0, to: min(percentage, 100) / 100)
                    .stroke(
                        Theme.statusColor(for: percentage),
                        style: StrokeStyle(lineWidth: Theme.gaugeLineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.5), value: percentage)

                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.statusColor(for: percentage))
            }
            .frame(width: Theme.gaugeSize, height: Theme.gaugeSize)

            // Info
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(value)
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.statusColor(for: percentage))
                }

                UsageBarView(
                    percentage: percentage,
                    color: Theme.statusColor(for: percentage)
                )

                if let detail {
                    Text(detail)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.tertiaryText)
                }

                if let claudeDetail {
                    Text(claudeDetail)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.purple)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .fill(Theme.cardBackground)
                .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
        )
    }
}
