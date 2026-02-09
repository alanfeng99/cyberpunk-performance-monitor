import AppKit

enum ProcessManager {
    static func terminate(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        app.terminate()
    }

    static func forceTerminate(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        app.forceTerminate()
    }
}
