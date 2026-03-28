import Foundation

enum DeepLinkValidator {
    static func shouldHandle(_ url: URL) -> Bool {
        guard isAcceptedScheme(url.scheme),
              url.host?.caseInsensitiveCompare("show") == .orderedSame
        else {
            return false
        }

        let trimmedPath = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return trimmedPath.isEmpty
    }

    private static func isAcceptedScheme(_ scheme: String?) -> Bool {
        guard let scheme else { return false }

        return ["cyberpunkperformancemonitor", "perfmonitor"].contains {
            scheme.caseInsensitiveCompare($0) == .orderedSame
        }
    }
}
