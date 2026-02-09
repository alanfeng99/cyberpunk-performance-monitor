import Foundation

final class DiskMonitor: Sendable {
    func usage() -> (used: UInt64, total: UInt64) {
        guard let attrs = try? FileManager.default.attributesOfFileSystem(
            forPath: NSHomeDirectory()
        ) else {
            return (0, 0)
        }

        let total = (attrs[.systemSize] as? UInt64) ?? 0
        let free  = (attrs[.systemFreeSize] as? UInt64) ?? 0
        let used  = total > free ? total - free : 0

        return (used, total)
    }
}
