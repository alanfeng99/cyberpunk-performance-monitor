import Foundation
import Darwin

final class CPUMonitor: @unchecked Sendable {
    private var previousTicks: (user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)?

    func usage() -> Double {
        var loadInfo = host_cpu_load_info()
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size
        )

        let result = withUnsafeMutablePointer(to: &loadInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }

        guard result == KERN_SUCCESS else {
            NSLog("[CPUMonitor] host_statistics failed: %d", result)
            return 0
        }

        let user   = UInt64(loadInfo.cpu_ticks.0) // CPU_STATE_USER
        let system = UInt64(loadInfo.cpu_ticks.1) // CPU_STATE_SYSTEM
        let idle   = UInt64(loadInfo.cpu_ticks.2) // CPU_STATE_IDLE
        let nice   = UInt64(loadInfo.cpu_ticks.3) // CPU_STATE_NICE

        let current = (user: user, system: system, idle: idle, nice: nice)

        defer { previousTicks = current }

        guard let prev = previousTicks else {
            NSLog("[CPUMonitor] priming - user:%llu sys:%llu idle:%llu", user, system, idle)
            return 0
        }

        let deltaUser   = current.user   - prev.user
        let deltaSystem = current.system  - prev.system
        let deltaIdle   = current.idle    - prev.idle
        let deltaNice   = current.nice    - prev.nice
        let totalDelta  = deltaUser + deltaSystem + deltaIdle + deltaNice

        guard totalDelta > 0 else {
            NSLog("[CPUMonitor] zero delta")
            return 0
        }

        let usedDelta = deltaUser + deltaSystem + deltaNice
        let pct = Double(usedDelta) / Double(totalDelta) * 100
        NSLog("[CPUMonitor] cpu=%.1f%% (dU:%llu dS:%llu dI:%llu)", pct, deltaUser, deltaSystem, deltaIdle)
        return pct
    }
}
