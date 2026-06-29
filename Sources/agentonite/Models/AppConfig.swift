import Foundation

/// Where agentonite reads/writes its data. Persisted in Application Support.
struct AppConfig: Codable {
    var root: String   // absolute path to the agentonite folder

    var rootURL: URL { URL(fileURLWithPath: root, isDirectory: true) }
    var sessionsURL: URL { rootURL.appendingPathComponent("sessions", isDirectory: true) }
    var promptsURL: URL { rootURL.appendingPathComponent("prompts", isDirectory: true) }
}

enum ConfigStore {
    static var supportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("agentonite", isDirectory: true)
    }
    static var configURL: URL { supportDir.appendingPathComponent("config.json") }

    static func load() -> AppConfig? {
        guard let data = try? Data(contentsOf: configURL) else { return nil }
        return try? JSONDecoder().decode(AppConfig.self, from: data)
    }

    static func save(_ config: AppConfig) throws {
        try FileManager.default.createDirectory(at: supportDir, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(config)
        try data.write(to: configURL, options: .atomic)
    }

    /// Default suggestion: the first cloud-synced folder we can find
    /// (Dropbox, iCloud Drive, or Google Drive), else the home folder.
    static var defaultRoot: String {
        let base = cloudSyncBase() ?? FileManager.default.homeDirectoryForCurrentUser
        return base.appendingPathComponent("agentonite", isDirectory: true).path
    }

    /// Common cloud-sync roots in preference order; returns the first that exists.
    static func cloudSyncBase() -> URL? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        var candidates: [URL] = [
            home.appendingPathComponent("Dropbox", isDirectory: true),
            home.appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs", isDirectory: true), // iCloud Drive
            home.appendingPathComponent("Google Drive/My Drive", isDirectory: true),
            home.appendingPathComponent("Google Drive", isDirectory: true),
        ]

        // Modern providers mount under ~/Library/CloudStorage/<Provider>-<account>.
        let cloudStorage = home.appendingPathComponent("Library/CloudStorage", isDirectory: true)
        if let entries = try? fm.contentsOfDirectory(at: cloudStorage, includingPropertiesForKeys: nil) {
            for entry in entries where entry.lastPathComponent.hasPrefix("GoogleDrive") {
                let myDrive = entry.appendingPathComponent("My Drive", isDirectory: true)
                candidates.append(fm.fileExists(atPath: myDrive.path) ? myDrive : entry)
            }
            for entry in entries where entry.lastPathComponent.hasPrefix("Dropbox") {
                candidates.append(entry)
            }
        }

        return candidates.first { fm.fileExists(atPath: $0.path) }
    }
}
