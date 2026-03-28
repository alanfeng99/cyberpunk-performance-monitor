import Foundation

final class SharedStatsStore: Sendable {
    private static let groupID = "group.com.alanfeng.cyberpunk-performance-monitor"
    private static let fileName = "latestStats.json"

    private var fileURL: URL? {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Self.groupID
        ) else {
            NSLog("[SharedStatsStore] App group container not available")
            return nil
        }
        let dir = container.appendingPathComponent("Library", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent(Self.fileName)
    }

    func save(_ stats: SystemStats) {
        guard let url = fileURL,
              let data = try? JSONEncoder().encode(stats)
        else { return }
        try? data.write(to: url, options: .atomic)
        NSLog("[SharedStatsStore] saved cpu=%.1f%% to %@", stats.cpuUsage, url.path)
    }

    func load() -> SystemStats? {
        guard let url = fileURL,
              let data = try? Data(contentsOf: url),
              let stats = try? JSONDecoder().decode(SystemStats.self, from: data)
        else {
            NSLog("[SharedStatsStore] load failed from %@", fileURL?.path ?? "nil")
            return nil
        }
        NSLog("[SharedStatsStore] loaded cpu=%.1f%%", stats.cpuUsage)
        return stats
    }
}
