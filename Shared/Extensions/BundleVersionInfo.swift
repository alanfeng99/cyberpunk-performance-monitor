import Foundation

enum BundleVersionInfo {
    static func currentDisplayString(bundle: Bundle = .main) -> String {
        displayString(
            shortVersion: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
            buildVersion: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        )
    }

    static func displayString(shortVersion: String?, buildVersion: String?) -> String {
        let normalizedShortVersion = shortVersion?.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedBuildVersion = buildVersion?.trimmingCharacters(in: .whitespacesAndNewlines)

        switch (normalizedShortVersion?.isEmpty == false ? normalizedShortVersion : nil,
                normalizedBuildVersion?.isEmpty == false ? normalizedBuildVersion : nil) {
        case let (shortVersion?, buildVersion?):
            return "v\(shortVersion) (\(buildVersion))"
        case let (shortVersion?, nil):
            return "v\(shortVersion)"
        case let (nil, buildVersion?):
            return "Build \(buildVersion)"
        case (nil, nil):
            return "Version unavailable"
        }
    }
}
