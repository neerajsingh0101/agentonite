import Foundation

/// Mirrors sessions/<id>/meta.json written by session-start.sh.
struct SessionMeta: Codable {
    var id: String
    var cwd: String
    var model: String?
    var started_at: String?
    var pane: String?
}

/// One line of sessions/<id>/prompts.jsonl: {"ts": "...", "prompt": "..."}.
/// `id` and `sessionId` are not in the file; they're filled in after decode.
struct PromptRecord: Identifiable, Codable {
    var id = UUID()
    var sessionId: String = ""
    var ts: String
    var prompt: String

    enum CodingKeys: String, CodingKey { case ts, prompt }

    /// "2026-06-26T14-03-22" -> "2026-06-26 14:03:22" for display.
    var displayTime: String {
        guard let tIndex = ts.firstIndex(of: "T") else { return ts }
        let date = ts[..<tIndex]
        let time = ts[ts.index(after: tIndex)...].replacingOccurrences(of: "-", with: ":")
        return "\(date) \(time)"
    }
}

struct Session: Identifiable {
    var meta: SessionMeta
    var prompts: [PromptRecord]    // newest first

    var id: String { meta.id }
    var shortId: String { String(meta.id.prefix(8)) }
    var lastActive: String? { prompts.first?.ts }

    /// First prompt of the session — a useful "what is this" hint.
    var firstPromptHint: String { prompts.last?.prompt ?? meta.cwd }

    var displayCwd: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return meta.cwd.replacingOccurrences(of: home, with: "~")
    }
}
