import Foundation

enum DeepLinkValidator {
    static func shouldHandle(_ url: URL) -> Bool {
        guard url.scheme?.caseInsensitiveCompare("perfmonitor") == .orderedSame,
              url.host?.caseInsensitiveCompare("show") == .orderedSame
        else {
            return false
        }

        let trimmedPath = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return trimmedPath.isEmpty
    }
}
