import SwiftUI

struct StatsOverviewView: View {
    @ObservedObject var viewModel: MonitorViewModel
    @State private var isPurging = false
    @State private var statusMessage: String?
    @State private var showDiskCleanupUnavailableAlert = false

    private let versionText = BundleVersionInfo.currentDisplayString()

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

            // HUD Release Memory button
            Button(action: purgeMemory) {
                HStack(spacing: 6) {
                    if isPurging {
                        ProgressView()
                            .controlSize(.small)
                            .colorScheme(.dark)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    }
                    Text(isPurging ? "RELEASING..." : "RELEASE MEMORY")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(1.5)
                }
                .foregroundStyle(Theme.cyan)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .fill(Theme.surfaceDark)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(Theme.cyan.opacity(0.5), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .disabled(isPurging)

            // HUD Clean Up Disk button
            Button(action: openDiskCleanup) {
                HStack(spacing: 6) {
                    Image(systemName: "externaldrive.badge.minus")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    Text("CLEAN UP DISK")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(1.5)
                }
                .foregroundStyle(Theme.cyan)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .fill(Theme.surfaceDark)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(Theme.cyan.opacity(0.5), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            Text(versionText)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(Theme.tertiaryText)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 2)

            if let statusMessage {
                Text(statusMessage)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.cyan)
                    .transition(.opacity)
            }
        }
        .padding(Theme.spacing)
        .animation(.easeInOut(duration: 0.3), value: statusMessage)
        .animation(.easeInOut(duration: 0.3), value: viewModel.claudeUsage != nil)
        .alert("Feature Unavailable", isPresented: $showDiskCleanupUnavailableAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This feature is not available on this Mac.")
        }
    }

    private func openDiskCleanup() {
        DiskCleanupToolLauncher.openTrustedApplication { didOpen in
            guard !didOpen else { return }
            DispatchQueue.main.async {
                showDiskCleanupUnavailableAlert = true
            }
        }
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
                .font(.system(size: 11, weight: .medium, design: .monospaced))
        }
        .foregroundStyle(Theme.warningAmber)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .fill(Theme.surfaceDark)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .stroke(Theme.warningAmber.opacity(0.4), lineWidth: 1)
        )
        .shadow(color: Theme.warningAmber.opacity(0.15), radius: 6)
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

    private var color: Color {
        Theme.statusColor(for: percentage)
    }

    var body: some View {
        HStack(spacing: 12) {
            // 4-layer HUD gauge
            ZStack {
                // Layer 1: Tick marks ring
                ForEach(0..<24, id: \.self) { tick in
                    Rectangle()
                        .fill(Theme.surfaceBorder)
                        .frame(width: 1, height: 4)
                        .offset(y: -(Theme.gaugeSize / 2 - 2))
                        .rotationEffect(.degrees(Double(tick) * 15))
                }

                // Layer 2: Background track
                Circle()
                    .stroke(Theme.surfaceBorder, lineWidth: Theme.gaugeLineWidth)

                // Layer 3: Glowing value arc
                Circle()
                    .trim(from: 0, to: min(percentage, 100) / 100)
                    .stroke(
                        color,
                        style: StrokeStyle(lineWidth: Theme.gaugeLineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .hudGlow(color, radius: 6)
                    .animation(.easeInOut(duration: 0.6), value: percentage)

                // Layer 4: Center icon
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(color)
            }
            .frame(width: Theme.gaugeSize, height: Theme.gaugeSize)

            // Info
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.primaryText)
                    Spacer()
                    Text(value)
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(color)
                        .hudGlow(color, radius: 4)
                }

                UsageBarView(
                    percentage: percentage,
                    color: color
                )

                if let detail {
                    Text(detail)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Theme.tertiaryText)
                }

                if let claudeDetail {
                    Text(claudeDetail)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(Theme.claudePurple)
                }
            }
        }
        .padding(12)
        .hudCard(glow: color)
    }
}
