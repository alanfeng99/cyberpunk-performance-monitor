import SwiftUI
import Combine
import WidgetKit

@MainActor
final class MonitorViewModel: ObservableObject {
    @Published var stats: SystemStats = .empty
    @Published var runningApps: [AppProcessInfo] = []
    @Published var searchText = ""
    @Published var claudeUsage: ClaudeResourceUsage?

    private let cpuMonitor = CPUMonitor()
    private let memoryMonitor = MemoryMonitor()
    private let diskMonitor = DiskMonitor()
    private let sharedStore = SharedStatsStore()
    private var timer: Timer?
    private var widgetTimer: Timer?
    private var claudeUsageTask: Task<Void, Never>?

    init() {
        // Prime CPU monitor (first call returns 0, needs delta)
        _ = cpuMonitor.usage()

        // Main refresh timer - add to .common modes so it fires during menu tracking
        let refreshTimer = Timer(timeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refresh()
            }
        }
        RunLoop.main.add(refreshTimer, forMode: .common)
        timer = refreshTimer

        // Widget push timer
        let widgetPushTimer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pushToWidget()
            }
        }
        RunLoop.main.add(widgetPushTimer, forMode: .common)
        widgetTimer = widgetPushTimer

        // Initial refresh after priming delay, then push to widget
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            Task { @MainActor [weak self] in
                self?.refresh()
                self?.pushToWidget()
            }
        }
    }

    var filteredApps: [AppProcessInfo] {
        let apps = searchText.isEmpty
            ? runningApps
            : runningApps.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        return apps.sorted { $0.memoryUsage > $1.memoryUsage }
    }

    var menuBarLabel: String {
        let cpu = stats.cpuUsage
        if cpu < 1 {
            return "CPU –"
        }
        return "CPU \(Formatters.percentageShort(cpu))"
    }

    func refresh() {
        let cpu = cpuMonitor.usage()
        let mem = memoryMonitor.usage()
        let disk = diskMonitor.usage()

        stats = SystemStats(
            cpuUsage: cpu,
            memoryUsed: mem.used,
            memoryTotal: mem.total,
            diskUsed: disk.used,
            diskTotal: disk.total,
            timestamp: .now
        )

        refreshApps()
        refreshClaudeUsage()
    }

    private func refreshClaudeUsage() {
        guard claudeUsageTask == nil else { return }
        claudeUsageTask = Task.detached { [weak self] in
            let usage = ProcessManager.getAllClaudeUsage()
            await MainActor.run { [weak self] in
                self?.claudeUsage = usage
                self?.claudeUsageTask = nil
            }
        }
    }

    func refreshApps() {
        runningApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .map { AppProcessInfo(from: $0) }
            .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    private func pushToWidget() {
        sharedStore.save(stats)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
