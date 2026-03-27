import AppKit
import Foundation

enum DiskCleanupToolLauncher {
    static let appURL = URL(fileURLWithPath: "/Applications/DiskCleanupTool.app", isDirectory: true)
    static let expectedBundleIdentifier = "com.alanfeng.diskcleanuptool"

    static func isTrustedInstallation(bundleExists: Bool, bundleIdentifier: String?) -> Bool {
        bundleExists && bundleIdentifier == expectedBundleIdentifier
    }

    static func trustedAppURL(
        fileManager: FileManager = .default,
        bundleLoader: (URL) -> Bundle? = { Bundle(url: $0) }
    ) -> URL? {
        let bundleExists = fileManager.fileExists(atPath: appURL.path)
        let bundleIdentifier = bundleExists ? bundleLoader(appURL)?.bundleIdentifier : nil
        return isTrustedInstallation(bundleExists: bundleExists, bundleIdentifier: bundleIdentifier)
            ? appURL
            : nil
    }

    static func openTrustedApplication(completion: @escaping (Bool) -> Void) {
        guard let url = trustedAppURL() else {
            completion(false)
            return
        }

        NSWorkspace.shared.openApplication(
            at: url,
            configuration: NSWorkspace.OpenConfiguration()
        ) { _, error in
            completion(error == nil)
        }
    }
}
