import Foundation

struct SystemStats: Codable, Sendable {
    let cpuUsage: Double        // 0.0–100.0
    let memoryUsed: UInt64      // bytes (active + wired + compressed)
    let memoryTotal: UInt64     // bytes
    let diskUsed: UInt64        // bytes
    let diskTotal: UInt64       // bytes
    let timestamp: Date

    var memoryUsagePercent: Double {
        guard memoryTotal > 0 else { return 0 }
        return Double(memoryUsed) / Double(memoryTotal) * 100
    }

    var diskUsagePercent: Double {
        guard diskTotal > 0 else { return 0 }
        return Double(diskUsed) / Double(diskTotal) * 100
    }

    var memoryFree: UInt64 {
        memoryTotal > memoryUsed ? memoryTotal - memoryUsed : 0
    }

    var diskFree: UInt64 {
        diskTotal > diskUsed ? diskTotal - diskUsed : 0
    }

    static let empty = SystemStats(
        cpuUsage: 0,
        memoryUsed: 0,
        memoryTotal: 0,
        diskUsed: 0,
        diskTotal: 0,
        timestamp: .now
    )
}
