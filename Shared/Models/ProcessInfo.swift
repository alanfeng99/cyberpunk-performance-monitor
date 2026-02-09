import AppKit
import Darwin

struct AppProcessInfo: Identifiable, Hashable {
    let id: pid_t
    let name: String
    let bundleIdentifier: String?
    let icon: NSImage?
    let isActive: Bool
    let isHidden: Bool
    let memoryUsage: UInt64

    init(from app: NSRunningApplication) {
        self.id = app.processIdentifier
        self.name = app.localizedName ?? "Unknown"
        self.bundleIdentifier = app.bundleIdentifier
        self.icon = app.icon
        self.isActive = app.isActive
        self.isHidden = app.isHidden
        self.memoryUsage = Self.memoryForPID(app.processIdentifier)
    }

    private static func memoryForPID(_ pid: pid_t) -> UInt64 {
        var info = proc_taskinfo()
        let size = Int32(MemoryLayout<proc_taskinfo>.size)
        let result = proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &info, size)
        guard result == size else { return 0 }
        return info.pti_resident_size
    }

    static func == (lhs: AppProcessInfo, rhs: AppProcessInfo) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
