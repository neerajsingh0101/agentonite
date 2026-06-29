import Foundation
import Combine

/// Reads the agentonite folder into memory and keeps it live via FSEvents.
@MainActor
final class agentoniteStore: ObservableObject {
    @Published private(set) var sessions: [Session] = []     // newest activity first
    @Published private(set) var allPrompts: [PromptRecord] = [] // flat, newest first

    let config: AppConfig
    private var watcher: FolderWatcher?

    init(config: AppConfig) {
        self.config = config
        reload()
        watcher = FolderWatcher(url: config.rootURL) { [weak self] in
            Task { @MainActor in self?.reload() }
        }
    }

    func reload() {
        let fm = FileManager.default
        var loaded: [Session] = []

        let dirs = (try? fm.contentsOfDirectory(
            at: config.sessionsURL,
            includingPropertiesForKeys: [.isDirectoryKey]
        )) ?? []

        for dir in dirs {
            let isDir = (try? dir.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            guard isDir else { continue }

            let metaURL = dir.appendingPathComponent("meta.json")
            let promptsURL = dir.appendingPathComponent("prompts.jsonl")

            let meta: SessionMeta
            if let metaData = try? Data(contentsOf: metaURL),
               let decoded = try? JSONDecoder().decode(SessionMeta.self, from: metaData) {
                meta = decoded
            } else if fm.fileExists(atPath: promptsURL.path) {
                // Session was already running when agentonite was installed, so
                // SessionStart never fired and there's no meta.json. Synthesize
                // one from the folder name so its prompts still appear.
                meta = SessionMeta(id: dir.lastPathComponent, cwd: "", model: nil, started_at: nil, pane: nil)
            } else {
                continue
            }

            let chronological = Self.loadPrompts(sessionId: meta.id, file: promptsURL)
            loaded.append(Session(meta: meta, prompts: chronological.reversed()))
        }

        loaded.sort { ($0.lastActive ?? "") > ($1.lastActive ?? "") }
        sessions = loaded
        allPrompts = loaded.flatMap { $0.prompts }.sorted { $0.ts > $1.ts }
    }

    /// Returns prompts in file (chronological) order.
    static func loadPrompts(sessionId: String, file: URL) -> [PromptRecord] {
        guard let text = try? String(contentsOf: file, encoding: .utf8) else { return [] }
        var result: [PromptRecord] = []
        for line in text.split(separator: "\n") {
            guard let data = line.data(using: .utf8),
                  var record = try? JSONDecoder().decode(PromptRecord.self, from: data)
            else { continue }
            record.sessionId = sessionId
            result.append(record)
        }
        return result
    }
}
