import WidgetKit
import SwiftUI

struct StatsEntry: TimelineEntry {
    let date: Date
    let stats: SystemStats

    static let placeholder = StatsEntry(date: .now, stats: .empty)
}

struct StatsTimelineProvider: TimelineProvider {
    private let store = SharedStatsStore()
    private let cpuMonitor = CPUMonitor()
    private let memoryMonitor = MemoryMonitor()
    private let diskMonitor = DiskMonitor()

    func placeholder(in context: Context) -> StatsEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (StatsEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StatsEntry>) -> Void) {
        // Try shared store first
        if let stored = store.load() {
            let entry = StatsEntry(date: .now, stats: stored)
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: .now)!
            completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
            return
        }

        // Fallback: measure CPU directly with a 1s delay for delta
        _ = cpuMonitor.usage() // prime
        DispatchQueue.global().asyncAfter(deadline: .now() + 1.0) {
            let cpu = cpuMonitor.usage()
            let mem = memoryMonitor.usage()
            let disk = diskMonitor.usage()
            let stats = SystemStats(
                cpuUsage: cpu,
                memoryUsed: mem.used,
                memoryTotal: mem.total,
                diskUsed: disk.used,
                diskTotal: disk.total,
                timestamp: .now
            )
            let entry = StatsEntry(date: .now, stats: stats)
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: .now)!
            completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
        }
    }

    private func makeEntry() -> StatsEntry {
        if let stored = store.load() {
            return StatsEntry(date: .now, stats: stored)
        }
        let mem = memoryMonitor.usage()
        let disk = diskMonitor.usage()
        let stats = SystemStats(
            cpuUsage: 0,
            memoryUsed: mem.used,
            memoryTotal: mem.total,
            diskUsed: disk.used,
            diskTotal: disk.total,
            timestamp: .now
        )
        return StatsEntry(date: .now, stats: stats)
    }
}
