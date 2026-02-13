import Foundation

struct PurgeResult {
    let purgeSuccess: Bool
    let claudeProcessesKilled: Int
}

enum MemoryPurgeService {
    static func purge(completion: @escaping (PurgeResult) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            // Step 1: Kill stalled Claude CLI processes
            let killed = ProcessManager.killClaudeProcesses()

            // Step 2: Run system memory purge
            let script = """
            do shell script "/usr/sbin/purge" with administrator privileges
            """
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            process.arguments = ["-e", script]

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe

            do {
                try process.run()
                process.waitUntilExit()
                completion(PurgeResult(
                    purgeSuccess: process.terminationStatus == 0,
                    claudeProcessesKilled: killed
                ))
            } catch {
                print("Purge failed: \(error)")
                completion(PurgeResult(purgeSuccess: false, claudeProcessesKilled: killed))
            }
        }
    }
}
