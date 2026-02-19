import AppKit
import Darwin

struct ClaudeResourceUsage {
    let processCount: Int
    let totalCPU: Double      // percentage (delta-based)
    let totalMemory: UInt64   // bytes (RSS)
    let isStale: Bool         // true if proliferation detected
}

struct StaleClaudeInfo {
    let processCount: Int
    let totalCPU: Double      // percentage (delta-based)
    let totalMemory: UInt64   // bytes (RSS)
}

enum ProcessManager {
    static func terminate(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        app.terminate()
    }

    static func forceTerminate(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        app.forceTerminate()
    }

    /// Minimum Claude processes in a single process group to be considered
    /// a runaway proliferation. Normal usage is 1-5 per session.
    private static let proliferationThreshold = 15

    // State for CPU% delta calculation (stale detection)
    private static var prevCPUTicks: UInt64 = 0
    private static var prevSampleTime: TimeInterval = 0

    // State for CPU% delta calculation (all claude processes)
    private static var prevAllCPUTicks: UInt64 = 0
    private static var prevAllSampleTime: TimeInterval = 0

    /// Finds and kills stale Claude CLI processes that are part of a runaway
    /// proliferation, while preserving active interactive sessions.
    /// Kills the entire process group (including child MCP servers, node, uv).
    /// Returns the total number of processes killed.
    static func killClaudeProcesses() -> Int {
        guard let analysis = analyzeProcessGroups() else { return 0 }

        var killed = 0
        for pid in analysis.stalePids {
            if Darwin.kill(pid, SIGKILL) == 0 {
                killed += 1
            }
        }
        return killed
    }

    /// Detects stale Claude process groups and returns their aggregate resource usage.
    /// Uses native Darwin APIs — no shell processes spawned.
    /// Returns nil if no proliferation is detected.
    static func detectStaleClaudeProcesses() -> StaleClaudeInfo? {
        guard let analysis = analyzeProcessGroups() else {
            prevCPUTicks = 0
            prevSampleTime = 0
            return nil
        }

        // Get RSS and CPU ticks for all processes in stale groups
        var totalRSS: UInt64 = 0
        var totalTicks: UInt64 = 0
        for pid in analysis.stalePids {
            var taskInfo = proc_taskinfo()
            let size = Int32(MemoryLayout<proc_taskinfo>.size)
            if proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &taskInfo, size) == size {
                totalRSS += taskInfo.pti_resident_size
                totalTicks += taskInfo.pti_total_user + taskInfo.pti_total_system
            }
        }

        // Compute CPU% from delta between samples
        let now = ProcessInfo.processInfo.systemUptime
        var cpuPercent = 0.0
        if prevSampleTime > 0 {
            let dt = now - prevSampleTime
            let dTicks = totalTicks > prevCPUTicks ? totalTicks - prevCPUTicks : 0
            if dt > 0 {
                var timebase = mach_timebase_info_data_t()
                mach_timebase_info(&timebase)
                let nsPerTick = Double(timebase.numer) / Double(timebase.denom)
                cpuPercent = (Double(dTicks) * nsPerTick) / (dt * 1_000_000_000) * 100
            }
        }
        prevCPUTicks = totalTicks
        prevSampleTime = now

        return StaleClaudeInfo(
            processCount: analysis.stalePids.count,
            totalCPU: cpuPercent,
            totalMemory: totalRSS
        )
    }

    /// Returns resource usage for ALL Claude processes (including children in their process groups).
    /// Always returns a result if any claude process is running.
    static func getAllClaudeUsage() -> ClaudeResourceUsage? {
        let allPids = listAllPids()

        struct ProcRecord {
            let pid: pid_t
            let pgid: pid_t
            let isClaude: Bool
        }

        var records: [ProcRecord] = []
        records.reserveCapacity(allPids.count)

        for pid in allPids {
            var info = proc_bsdinfo()
            let size = Int32(MemoryLayout<proc_bsdinfo>.size)
            guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { continue }
            let pgid = Int32(bitPattern: info.pbi_pgid)
            records.append(ProcRecord(pid: pid, pgid: pgid, isClaude: isClaudeProcess(pid)))
        }

        // Find all PGIDs that contain at least one claude process
        var claudePgids: Set<pid_t> = []
        var claudeCountPerGroup: [pid_t: Int] = [:]
        for rec in records where rec.isClaude {
            claudePgids.insert(rec.pgid)
            claudeCountPerGroup[rec.pgid, default: 0] += 1
        }
        guard !claudePgids.isEmpty else {
            prevAllCPUTicks = 0
            prevAllSampleTime = 0
            return nil
        }

        let isStale = claudeCountPerGroup.values.contains { $0 > proliferationThreshold }

        // Get all PIDs in claude process groups (claude + children)
        let claudeGroupPids = records.filter { claudePgids.contains($0.pgid) }.map(\.pid)

        var totalRSS: UInt64 = 0
        var totalTicks: UInt64 = 0
        for pid in claudeGroupPids {
            var taskInfo = proc_taskinfo()
            let size = Int32(MemoryLayout<proc_taskinfo>.size)
            if proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &taskInfo, size) == size {
                totalRSS += taskInfo.pti_resident_size
                totalTicks += taskInfo.pti_total_user + taskInfo.pti_total_system
            }
        }

        // Compute CPU% from delta
        let now = ProcessInfo.processInfo.systemUptime
        var cpuPercent = 0.0
        if prevAllSampleTime > 0 {
            let dt = now - prevAllSampleTime
            let dTicks = totalTicks > prevAllCPUTicks ? totalTicks - prevAllCPUTicks : 0
            if dt > 0 {
                var timebase = mach_timebase_info_data_t()
                mach_timebase_info(&timebase)
                let nsPerTick = Double(timebase.numer) / Double(timebase.denom)
                cpuPercent = (Double(dTicks) * nsPerTick) / (dt * 1_000_000_000) * 100
            }
        }
        prevAllCPUTicks = totalTicks
        prevAllSampleTime = now

        return ClaudeResourceUsage(
            processCount: claudeGroupPids.count,
            totalCPU: cpuPercent,
            totalMemory: totalRSS,
            isStale: isStale
        )
    }

    // MARK: - Private

    private struct GroupAnalysis {
        let stalePids: [pid_t]
    }

    /// Single-pass analysis: enumerates all PIDs, finds claude processes,
    /// groups by PGID, identifies stale groups, returns all PIDs in those groups.
    private static func analyzeProcessGroups() -> GroupAnalysis? {
        let allPids = listAllPids()

        struct ProcRecord {
            let pid: pid_t
            let pgid: pid_t
            let isClaude: Bool
        }

        var records: [ProcRecord] = []
        records.reserveCapacity(allPids.count)

        for pid in allPids {
            var info = proc_bsdinfo()
            let size = Int32(MemoryLayout<proc_bsdinfo>.size)
            guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { continue }

            let pgid = Int32(bitPattern: info.pbi_pgid)
            records.append(ProcRecord(pid: pid, pgid: pgid, isClaude: isClaudeProcess(pid)))
        }

        // Count claude processes per PGID
        var claudeCounts: [pid_t: Int] = [:]
        for rec in records where rec.isClaude {
            claudeCounts[rec.pgid, default: 0] += 1
        }

        let stalePgids = Set(claudeCounts.filter { $0.value > proliferationThreshold }.keys)
        guard !stalePgids.isEmpty else { return nil }

        // Collect ALL pids in stale groups (claude + children like MCP servers, node, uv)
        let stalePids = records.filter { stalePgids.contains($0.pgid) }.map(\.pid)
        return GroupAnalysis(stalePids: stalePids)
    }

    private static func listAllPids() -> [pid_t] {
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(count) * 2)
        let actual = proc_listallpids(&pids, Int32(MemoryLayout<pid_t>.stride * pids.count))
        return actual > 0 ? Array(pids.prefix(Int(actual))) : []
    }

    /// Returns true if the process at `pid` is a Claude CLI process.
    /// The CLI binary lives at ~/.local/share/claude/versions/<ver> and
    /// the desktop app at /Applications/Claude.app/Contents/MacOS/Claude.
    private static func isClaudeProcess(_ pid: pid_t) -> Bool {
        var pathBuffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        let pathLen = proc_pidpath(pid, &pathBuffer, UInt32(pathBuffer.count))
        guard pathLen > 0 else { return false }
        let path = String(cString: pathBuffer)
        return path.contains(".local/share/claude/") || path.hasSuffix("/MacOS/Claude")
    }
}
