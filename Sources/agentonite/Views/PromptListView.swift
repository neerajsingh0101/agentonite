import SwiftUI
import AppKit

/// Flat, newest-first stream of every prompt across all sessions.
struct PromptListView: View {
    @ObservedObject var store: agentoniteStore
    /// Tapping a prompt's session badge asks the parent to select that session.
    var onSelectSession: (String) -> Void

    var body: some View {
        if store.allPrompts.isEmpty {
            EmptyState(text: "No prompts captured yet.\nSend a prompt in any Claude Code session — including ones already open — and it'll show up here.")
        } else {
            List(store.allPrompts) { prompt in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(prompt.displayTime)
                            .font(AppFont.time)
                            .foregroundStyle(.secondary)
                        SessionBadge(sessionId: prompt.sessionId) {
                            onSelectSession(prompt.sessionId)
                        }
                    }
                    Text(prompt.prompt)
                        .lineLimit(3)
                        .font(AppFont.prompt)
                }
                .padding(.vertical, 4)
            }
        }
    }
}

/// A clickable session link: plain black text that underlines on hover, with a
/// pointing-hand cursor so it's clearly interactive. No background.
struct SessionBadge: View {
    let sessionId: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Text(sessionId.prefix(8))
                .font(AppFont.link)
                .foregroundStyle(.primary)
                .underline(hovering)
        }
        .buttonStyle(.plain)
        .help("Show this session")
        .onHover { inside in
            hovering = inside
            if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }
}

struct EmptyState: View {
    let text: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "tray").font(.largeTitle).foregroundStyle(.secondary)
            Text(text).multilineTextAlignment(.center).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
