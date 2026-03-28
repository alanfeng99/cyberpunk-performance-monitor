import Darwin
import Foundation

final class DiskMonitor: Sendable {
    private static let dataVolumePath = "/System/Volumes/Data"

    func usage() -> (used: UInt64, total: UInt64) {
        if let volumeSpace = Self.volumeSpace(forPath: Self.dataVolumePath) {
            return Self.usage(
                volumeUsedSpace: volumeSpace.used,
                containerTotalSpace: volumeSpace.total,
                containerFreeSpace: volumeSpace.free,
                fileSystemTotal: volumeSpace.total,
                fileSystemFree: volumeSpace.free
            )
        }

        guard let attrs = try? FileManager.default.attributesOfFileSystem(
            forPath: NSHomeDirectory()
        ) else {
            return (0, 0)
        }

        let total = (attrs[.systemSize] as? UInt64) ?? 0
        let free = (attrs[.systemFreeSize] as? UInt64) ?? 0

        return Self.usage(
            volumeUsedSpace: nil,
            containerTotalSpace: nil,
            containerFreeSpace: nil,
            fileSystemTotal: total,
            fileSystemFree: free
        )
    }

    static func usage(
        volumeUsedSpace: UInt64?,
        containerTotalSpace: UInt64?,
        containerFreeSpace: UInt64?,
        fileSystemTotal: UInt64,
        fileSystemFree: UInt64
    ) -> (used: UInt64, total: UInt64) {
        let total = containerTotalSpace ?? fileSystemTotal
        let free = containerFreeSpace ?? fileSystemFree

        if let volumeUsedSpace, total > 0 {
            return (min(volumeUsedSpace, total), total)
        }

        let used = total > free ? total - free : 0
        return (used, total)
    }

    private static func volumeSpace(forPath path: String) -> (used: UInt64, total: UInt64, free: UInt64)? {
        var attributes = attrlist()
        attributes.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
        attributes.volattr = UInt32(ATTR_VOL_SIZE | ATTR_VOL_SPACEFREE | ATTR_VOL_SPACEUSED)

        var buffer = [UInt8](repeating: 0, count: 4 + (MemoryLayout<UInt64>.size * 3))
        let result = path.withCString { fileSystemPath in
            buffer.withUnsafeMutableBytes { bytes in
                getattrlist(fileSystemPath, &attributes, bytes.baseAddress, bytes.count, 0)
            }
        }

        guard result == 0 else { return nil }
        return parseVolumeSpaceBuffer(buffer)
    }

    static func parseVolumeSpaceBuffer(_ buffer: [UInt8]) -> (used: UInt64, total: UInt64, free: UInt64)? {
        var index = 0

        guard decodeUInt32(from: buffer, index: &index) != nil else { return nil }

        let total = decodeUInt64(from: buffer, index: &index)
        let free = decodeUInt64(from: buffer, index: &index)
        let used = decodeUInt64(from: buffer, index: &index)

        guard let total, let free, let used else { return nil }
        return (used: used, total: total, free: free)
    }

    private static func decodeUInt32(from buffer: [UInt8], index: inout Int) -> UInt32? {
        let end = index + MemoryLayout<UInt32>.size
        guard buffer.count >= end else { return nil }

        var value: UInt32 = 0
        withUnsafeMutableBytes(of: &value) { destination in
            destination.copyBytes(from: buffer[index..<end])
        }

        index = end
        return value
    }

    private static func decodeUInt64(from buffer: [UInt8], index: inout Int) -> UInt64? {
        let end = index + MemoryLayout<UInt64>.size
        guard buffer.count >= end else { return nil }

        var value: UInt64 = 0
        withUnsafeMutableBytes(of: &value) { destination in
            destination.copyBytes(from: buffer[index..<end])
        }

        index = end
        return value
    }
}
