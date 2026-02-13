import AppKit
import Darwin

enum ProcessManager {
    static func terminate(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        app.terminate()
    }

    static func forceTerminate(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        app.forceTerminate()
    }

    /// Finds and force-kills all Claude CLI processes.
    /// Returns the number of processes killed.
    static func killClaudeProcesses() -> Int {
        let find = Process()
        find.executableURL = URL(fileURLWithPath: "/bin/sh")
        find.arguments = ["-c", "{ pgrep -x claude; pgrep -f '.local/bin/claude'; } 2>/dev/null | sort -un"]

        let pipe = Pipe()
        find.standardOutput = pipe
        find.standardError = Pipe()

        do {
            try find.run()
            find.waitUntilExit()
        } catch {
            return 0
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !output.isEmpty else {
            return 0
        }

        let pids = output.components(separatedBy: "\n").compactMap { pid_t($0.trimmingCharacters(in: .whitespaces)) }
        var killed = 0
        for pid in pids {
            if Darwin.kill(pid, SIGKILL) == 0 {
                killed += 1
            }
        }
        return killed
    }
}
