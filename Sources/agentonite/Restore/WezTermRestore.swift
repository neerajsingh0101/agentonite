import Foundation

/// Restores a session: spawn a new WezTerm tab in the session's cwd, then type
/// `claude --resume <id>` into it. (Resume-by-id only searches the current dir,
/// so spawning in the original cwd is required.)
enum WezTermRestore {
    static func weztermPath() -> String? {
        for candidate in ["/opt/homebrew/bin/wezterm", "/usr/local/bin/wezterm"] {
            if FileManager.default.isExecutableFile(atPath: candidate) { return candidate }
        }
        return nil
    }

    static func restore(_ session: Session) throws {
        guard let wezterm = weztermPath() else {
            throw agentoniteError("Couldn't find the `wezterm` CLI in /opt/homebrew/bin or /usr/local/bin.")
        }

        // 1) Spawn a tab in the session's directory; capture the new pane id.
        let spawn = Process()
        spawn.executableURL = URL(fileURLWithPath: wezterm)
        spawn.arguments = ["cli", "spawn", "--cwd", session.meta.cwd]
        let pipe = Pipe()
        spawn.standardOutput = pipe
        try spawn.run()
        spawn.waitUntilExit()

        let paneData = pipe.fileHandleForReading.readDataToEndOfFile()
        let paneId = String(data: paneData, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !paneId.isEmpty else {
            throw agentoniteError("WezTerm did not return a pane id for the new tab.")
        }

        // 2) Type the resume command into that pane (trailing \n submits it).
        let send = Process()
        send.executableURL = URL(fileURLWithPath: wezterm)
        send.arguments = ["cli", "send-text", "--no-paste", "--pane-id", paneId,
                          "claude --resume \(session.id)\n"]
        try send.run()
        send.waitUntilExit()
    }
}
