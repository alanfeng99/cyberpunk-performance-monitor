import AppKit
import Darwin

struct StaleClaudeInfo {
    let processCount: Int
    let totalCPU: Double      // sum of per-process %CPU
    let totalMemory: UInt64   // bytes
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

    /// Finds and kills stale Claude CLI processes that are part of a runaway
    /// proliferation, while preserving active interactive sessions.
    /// Kills the entire process group (including child MCP servers, node, uv).
    /// Returns the total number of processes killed.
    static func killClaudeProcesses() -> Int {
        let claudeProcs = findClaudeProcesses()
        guard !claudeProcs.isEmpty else { return 0 }

        // Group by PGID
        var groups: [pid_t: [pid_t]] = [:]
        for (pid, pgid) in claudeProcs {
            groups[pgid, default: []].append(pid)
        }

        // Only target groups exceeding the proliferation threshold
        let stalePgids = groups.filter { $0.value.count > proliferationThreshold }.map(\.key)
        guard !stalePgids.isEmpty else { return 0 }

        // Find ALL processes in stale groups (claude + children like MCP servers, node, uv)
        let allPids = findAllProcessesInGroups(stalePgids)

        var killed = 0
        for pid in allPids {
            if Darwin.kill(pid, SIGKILL) == 0 {
                killed += 1
            }
        }
        return killed
    }

    /// Detects stale Claude process groups and returns their aggregate resource usage.
    /// Returns nil if no proliferation is detected.
    static func detectStaleClaudeProcesses() -> StaleClaudeInfo? {
        let output = shell("ps -eo pid,pgid,pcpu,rss,comm 2>/dev/null")
        guard let output, !output.isEmpty else { return nil }

        struct ProcEntry {
            let pgid: pid_t
            let cpu: Double
            let rssKB: UInt64
            let isClaude: Bool
        }

        var entries: [ProcEntry] = []
        for line in output.components(separatedBy: "\n") {
            let parts = line.trimmingCharacters(in: .whitespaces)
                .split(separator: " ", maxSplits: 4).map(String.init)
            guard parts.count == 5,
                  let pgid = pid_t(parts[1]),
                  let cpu = Double(parts[2]),
                  let rss = UInt64(parts[3]) else { continue }
            let comm = parts[4]
            let isClaude = comm.hasSuffix("/claude") || comm == "claude"
            entries.append(ProcEntry(pgid: pgid, cpu: cpu, rssKB: rss, isClaude: isClaude))
        }

        // Count claude processes per PGID
        var claudeCounts: [pid_t: Int] = [:]
        for entry in entries where entry.isClaude {
            claudeCounts[entry.pgid, default: 0] += 1
        }

        let stalePgids = Set(claudeCounts.filter { $0.value > proliferationThreshold }.keys)
        guard !stalePgids.isEmpty else { return nil }

        // Sum CPU and memory for ALL processes in stale groups
        var totalCPU = 0.0
        var totalRSSKB: UInt64 = 0
        var count = 0
        for entry in entries where stalePgids.contains(entry.pgid) {
            totalCPU += entry.cpu
            totalRSSKB += entry.rssKB
            count += 1
        }

        return StaleClaudeInfo(
            processCount: count,
            totalCPU: totalCPU,
            totalMemory: totalRSSKB * 1024
        )
    }

    // MARK: - Private Helpers

    /// Returns (PID, PGID) pairs for all running claude processes.
    private static func findClaudeProcesses() -> [(pid: pid_t, pgid: pid_t)] {
        let output = shell("""
            { pgrep -x claude; pgrep -f '.local/bin/claude'; } 2>/dev/null | sort -un | while read pid; do
                pgid=$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ')
                [ -n "$pgid" ] && echo "$pid $pgid"
            done
            """)
        guard let output, !output.isEmpty else { return [] }

        return output.components(separatedBy: "\n").compactMap { line in
            let parts = line.split(separator: " ").map(String.init)
            guard parts.count == 2,
                  let pid = pid_t(parts[0]),
                  let pgid = pid_t(parts[1]) else { return nil }
            return (pid, pgid)
        }
    }

    /// Returns all PIDs belonging to the given process groups.
    private static func findAllProcessesInGroups(_ pgids: [pid_t]) -> [pid_t] {
        let pgidSet = Set(pgids.map(String.init))
        let output = shell("ps -eo pid,pgid 2>/dev/null")
        guard let output, !output.isEmpty else { return [] }

        return output.components(separatedBy: "\n").compactMap { line in
            let parts = line.split(separator: " ").map(String.init)
            guard parts.count == 2,
                  pgidSet.contains(parts[1]),
                  let pid = pid_t(parts[0]) else { return nil }
            return pid
        }
    }

    private static func shell(_ command: String) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", command]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return nil
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
