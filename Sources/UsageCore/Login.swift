import Foundation

/// The login Claude Code keeps in the Keychain. It is only ever read: renewing it here would
/// replace the one Claude Code holds and sign it out, so that is left to Claude Code.
public struct Login: Sendable {
    let token: String
    public let expiresAt: Date?

    public func isExpired(by now: Date) -> Bool { expiresAt.map { $0 <= now } ?? false }

    /// Reads the JSON Claude Code saves.
    public init?(json data: Data) {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let login = root["claudeAiOauth"] as? [String: Any],
              let token = login["accessToken"] as? String, !token.isEmpty else { return nil }
        self.token = token
        expiresAt = (login["expiresAt"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
    }

    /// Goes through macOS's own `security`, which Claude Code saves it with, so the Keychain
    /// doesn't ask again after each build of this app.
    public static func fromKeychain() -> Login? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        task.arguments = ["find-generic-password", "-s", "Claude Code-credentials", "-w"]
        let output = Pipe()
        task.standardOutput = output
        task.standardError = FileHandle.nullDevice
        guard (try? task.run()) != nil else { return nil }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        return task.terminationStatus == 0 ? Login(json: data) : nil
    }
}
