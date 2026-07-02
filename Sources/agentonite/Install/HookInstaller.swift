import Foundation

/// Performs the onboarding install: data folder, hook scripts, env file, and
/// an idempotent merge into ~/.claude/settings.json.
enum HookInstaller {
    static var claudeDir: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude", isDirectory: true)
    }
    static var hooksDir: URL { claudeDir.appendingPathComponent("hooks", isDirectory: true) }
    static var settingsURL: URL { claudeDir.appendingPathComponent("settings.json") }

    static let promptCommand = "$HOME/.claude/hooks/log-prompt.sh"
    static let startCommand  = "$HOME/.claude/hooks/session-start.sh"

    static func install(root: String) throws {
        let fm = FileManager.default
        let rootURL = URL(fileURLWithPath: root, isDirectory: true)

        try fm.createDirectory(at: rootURL.appendingPathComponent("sessions"), withIntermediateDirectories: true)
        try fm.createDirectory(at: rootURL.appendingPathComponent("prompts"), withIntermediateDirectories: true)
        try fm.createDirectory(at: hooksDir, withIntermediateDirectories: true)

        try copyBundledHook("log-prompt.sh")
        try copyBundledHook("session-start.sh")

        // Single source of truth for the chosen root, sourced by both scripts.
        let env = "AGENTONITE_ROOT=\"\(root)\"\n"
        try env.write(to: hooksDir.appendingPathComponent("agentonite.env"), atomically: true, encoding: .utf8)

        try mergeSettings()
        try ConfigStore.save(AppConfig(root: root))
    }

    private static func copyBundledHook(_ name: String) throws {
        guard let src = Bundle.module.url(forResource: name, withExtension: nil, subdirectory: "hooks") else {
            throw agentoniteError("Bundled hook \(name) not found in app resources.")
        }
        let dst = hooksDir.appendingPathComponent(name)
        try Data(contentsOf: src).write(to: dst, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: dst.path)
    }

    /// Merge our two hooks into settings.json without clobbering anything. Idempotent.
    static func mergeSettings() throws {
        let fm = FileManager.default
        try fm.createDirectory(at: claudeDir, withIntermediateDirectories: true)

        // Many people keep ~/.claude/settings.json under a dotfile manager, so it's
        // a symlink into their dotfiles repo. Write through to the real target: an
        // atomic write onto the link path would replace the link with a plain file,
        // and the next time the manager re-links, our hooks would silently vanish.
        let target = resolveSymlink(settingsURL)

        var rootObj: [String: Any] = [:]
        if let data = try? Data(contentsOf: target),
           let parsed = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
            rootObj = parsed
        }

        var hooks = rootObj["hooks"] as? [String: Any] ?? [:]
        hooks["UserPromptSubmit"] = addCommand(to: hooks["UserPromptSubmit"], command: promptCommand, timeout: 30)
        hooks["SessionStart"]     = addCommand(to: hooks["SessionStart"], command: startCommand, timeout: nil)
        rootObj["hooks"] = hooks

        let out = try JSONSerialization.data(withJSONObject: rootObj, options: [.prettyPrinted, .sortedKeys])
        try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        // Write in place (non-atomic) so the target's inode is preserved. This is
        // correct for every layout: a plain file, a symlink (resolved above, and an
        // in-place write keeps the link valid), and a hardlinked dotfile (every
        // link sees the change). An atomic temp+rename would swap the inode and so
        // sever a hardlink or, on the link path, replace the symlink with a plain
        // file. settings.json is tiny, so losing crash-atomicity is a non-issue.
        // We keep no .bak — the merge only adds our entries.
        try out.write(to: target)
    }

    /// Follow a symlink (through relative links and chains) to its final path.
    /// Returns the input unchanged when it isn't a symlink, so callers can always
    /// write to the returned URL. Guards against symlink cycles.
    static func resolveSymlink(_ url: URL) -> URL {
        let fm = FileManager.default
        var current = url.standardizedFileURL
        var seen = Set<String>()
        while seen.insert(current.path).inserted,
              let dest = try? fm.destinationOfSymbolicLink(atPath: current.path) {
            let destURL = (dest as NSString).isAbsolutePath
                ? URL(fileURLWithPath: dest)
                : current.deletingLastPathComponent().appendingPathComponent(dest)
            current = destURL.standardizedFileURL
        }
        return current
    }

    /// Each hook event is an array of matcher-groups; each group has a "hooks" array.
    /// We append a matcher-less group unless our command is already registered.
    private static func addCommand(to existing: Any?, command: String, timeout: Int?) -> [[String: Any]] {
        var groups = existing as? [[String: Any]] ?? []

        let alreadyPresent = groups.contains { group in
            let inner = group["hooks"] as? [[String: Any]] ?? []
            return inner.contains { ($0["command"] as? String) == command }
        }
        if alreadyPresent { return groups }

        var hook: [String: Any] = ["type": "command", "command": command]
        if let timeout { hook["timeout"] = timeout }
        groups.append(["hooks": [hook]])
        return groups
    }
}

struct agentoniteError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
