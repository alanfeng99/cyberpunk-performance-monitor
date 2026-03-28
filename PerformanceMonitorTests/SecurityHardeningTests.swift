import XCTest

final class SecurityHardeningTests: XCTestCase {
    func testBundleVersionDisplayUsesMarketingAndBuildVersions() {
        XCTAssertEqual(
            BundleVersionInfo.displayString(shortVersion: "1.0.2", buildVersion: "3"),
            "v1.0.2 (3)"
        )
        XCTAssertEqual(
            BundleVersionInfo.displayString(shortVersion: "1.0.2", buildVersion: nil),
            "v1.0.2"
        )
        XCTAssertEqual(
            BundleVersionInfo.displayString(shortVersion: nil, buildVersion: "3"),
            "Build 3"
        )
    }

    func testDiskCleanupToolRequiresTrustedBundleIdentifier() {
        XCTAssertTrue(
            DiskCleanupToolLauncher.isTrustedInstallation(
                bundleExists: true,
                bundleIdentifier: "com.alanfeng.diskcleanuptool"
            )
        )
        XCTAssertFalse(
            DiskCleanupToolLauncher.isTrustedInstallation(
                bundleExists: true,
                bundleIdentifier: "com.example.other"
            )
        )
        XCTAssertFalse(
            DiskCleanupToolLauncher.isTrustedInstallation(
                bundleExists: true,
                bundleIdentifier: nil
            )
        )
        XCTAssertFalse(
            DiskCleanupToolLauncher.isTrustedInstallation(
                bundleExists: false,
                bundleIdentifier: "com.alanfeng.diskcleanuptool"
            )
        )
    }

    func testDeepLinkValidatorOnlyAcceptsExpectedWidgetURL() {
        XCTAssertTrue(DeepLinkValidator.shouldHandle(URL(string: "perfmonitor://show")!))
        XCTAssertTrue(DeepLinkValidator.shouldHandle(URL(string: "perfmonitor://show/")!))

        XCTAssertFalse(DeepLinkValidator.shouldHandle(URL(string: "perfmonitor://other")!))
        XCTAssertFalse(DeepLinkValidator.shouldHandle(URL(string: "perfmonitor://show/details")!))
        XCTAssertFalse(DeepLinkValidator.shouldHandle(URL(string: "https://example.com")!))
    }

    func testClaudeExecutablePathMatchingIsStrict() {
        XCTAssertTrue(
            ProcessManager.isClaudeExecutablePath(
                "/Users/test/.local/share/claude/versions/1.2.3/claude",
                homeDirectory: "/Users/test"
            )
        )
        XCTAssertTrue(
            ProcessManager.isClaudeExecutablePath(
                "/Applications/Claude.app/Contents/MacOS/Claude",
                homeDirectory: "/Users/test"
            )
        )
        XCTAssertTrue(
            ProcessManager.isClaudeExecutablePath(
                "/Users/test/Applications/Claude.app/Contents/MacOS/Claude",
                homeDirectory: "/Users/test"
            )
        )

        XCTAssertFalse(
            ProcessManager.isClaudeExecutablePath(
                "/tmp/.local/share/claude/versions/1.2.3/claude-helper",
                homeDirectory: "/Users/test"
            )
        )
        XCTAssertFalse(
            ProcessManager.isClaudeExecutablePath(
                "/Applications/FakeClaude.app/Contents/MacOS/Claude",
                homeDirectory: "/Users/test"
            )
        )
        XCTAssertFalse(
            ProcessManager.isClaudeExecutablePath(
                "/Users/test/.local/share/claude/versions/1.2.3/not-claude",
                homeDirectory: "/Users/test"
            )
        )
    }

    func testStaleClaudeKillSelectionOnlyTargetsClaudeProcesses() {
        let staleClaude = (1...16).map { ClaudeProcessRecord(pid: pid_t($0), pgid: 100, isClaude: true) }
        let records = staleClaude + [
            ClaudeProcessRecord(pid: 50, pgid: 100, isClaude: false),
            ClaudeProcessRecord(pid: 60, pgid: 200, isClaude: true),
            ClaudeProcessRecord(pid: 61, pgid: 200, isClaude: false),
        ]

        XCTAssertEqual(
            ProcessManager.staleClaudePIDsToKill(from: records),
            staleClaude.map(\.pid)
        )
    }

    func testDiskUsageUsesReportedVolumeUsedSpaceWhenAvailable() {
        XCTAssertEqual(
            DiskMonitor.usage(
                volumeUsedSpace: 12,
                containerTotalSpace: 100,
                containerFreeSpace: 20,
                fileSystemTotal: 100,
                fileSystemFree: 20
            ).used,
            12
        )
    }

    func testDiskMonitorParsesVolumeSpaceBufferSequentially() {
        var buffer = [UInt8]()
        append(28, to: &buffer)
        append(100, to: &buffer)
        append(20, to: &buffer)
        append(12, to: &buffer)

        let parsed = DiskMonitor.parseVolumeSpaceBuffer(buffer)

        XCTAssertEqual(parsed?.total, 100)
        XCTAssertEqual(parsed?.free, 20)
        XCTAssertEqual(parsed?.used, 12)
    }

    private func append<T: FixedWidthInteger>(_ value: T, to buffer: inout [UInt8]) {
        var littleEndian = value.littleEndian
        withUnsafeBytes(of: &littleEndian) { bytes in
            buffer.append(contentsOf: bytes)
        }
    }
}
