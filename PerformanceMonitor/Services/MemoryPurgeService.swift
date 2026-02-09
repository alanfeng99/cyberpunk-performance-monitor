import Foundation

enum MemoryPurgeService {
    static func purge(completion: @escaping (Bool) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let script = """
            do shell script "/usr/sbin/purge" with administrator privileges
            """
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            process.arguments = ["-e", script]

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe

            do {
                try process.run()
                process.waitUntilExit()
                completion(process.terminationStatus == 0)
            } catch {
                print("Purge failed: \(error)")
                completion(false)
            }
        }
    }
}
