import Foundation
import Darwin

struct PurgeResult {
    let purgeSuccess: Bool
    let claudeProcessesKilled: Int
}

enum MemoryPurgeService {
    static func purge(completion: @escaping (PurgeResult) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            // Step 1: Kill stalled Claude CLI processes
            let killed = ProcessManager.killClaudeProcesses()

            // Step 2: Flush inactive memory via Mach API (no shell, no osascript)
            var host = mach_host_self()
            let purgeResult = vm_purgable_control(host, 0, VM_PURGABLE_PURGE_ALL, nil)
            let success = killed > 0 || purgeResult == KERN_SUCCESS

            completion(PurgeResult(purgeSuccess: success, claudeProcessesKilled: killed))
        }
    }
}
