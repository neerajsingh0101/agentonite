import SwiftUI

/// Master-detail: session IDs on the left, the selected session's prompts on
/// the right. Selection is bound to the parent so the Prompts view can jump
/// straight to a specific session.
struct SessionListView: View {
    @ObservedObject var store: agentoniteStore
    @Binding var selection: String?
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if store.sessions.isEmpty {
                EmptyState(text: "No sessions yet.\nThey appear here as soon as Claude Code starts or continues one.")
            } else {
                NavigationSplitView {
                    List(store.sessions, selection: $selection) { session in
                        sessionRow(session)
                    }
                    .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 360)
                } detail: {
                    detail
                }
            }
        }
        .alert("Restore failed", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .onAppear(perform: ensureSelection)
        .onChange(of: store.sessions.map(\.id)) { _ in ensureSelection() }
    }

    /// Default to the most recent session when nothing valid is selected.
    private func ensureSelection() {
        let isValid = selection.map { sel in store.sessions.contains { $0.id == sel } } ?? false
        if !isValid { selection = store.sessions.first?.id }
    }

    private func sessionRow(_ session: Session) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(session.shortId).font(AppFont.sessionID)
            Text(session.displayCwd)
                .font(AppFont.cwd).foregroundStyle(.secondary).lineLimit(1)
            Text("\(session.prompts.count) prompts")
                .font(AppFont.meta).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 3)
    }

    @ViewBuilder
    private var detail: some View {
        if let selection, let session = store.sessions.first(where: { $0.id == selection }) {
            SessionDetailView(session: session, onRestore: restore)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "sidebar.left").font(.largeTitle).foregroundStyle(.secondary)
                Text("Select a session to see its prompts").foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func restore(_ session: Session) {
        do { try WezTermRestore.restore(session) }
        catch { errorMessage = error.localizedDescription }
    }
}

/// Right-hand pane: a session's header (id, cwd, Restore) and its prompts newest-first.
struct SessionDetailView: View {
    let session: Session
    let onRestore: (Session) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.shortId)
                        .font(AppFont.sessionID)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(.quaternary, in: Capsule())
                    Text(session.displayCwd)
                        .font(AppFont.cwd).foregroundStyle(.secondary)
                    Text("\(session.prompts.count) prompts")
                        .font(AppFont.meta).foregroundStyle(.tertiary)
                }
                Spacer()
                Button {
                    onRestore(session)
                } label: {
                    Label("Restore", systemImage: "arrow.uturn.backward.circle")
                }
                .buttonStyle(.bordered)
                .disabled(session.meta.cwd.isEmpty)
                .help(session.meta.cwd.isEmpty
                      ? "No directory recorded for this session yet"
                      : "Open a WezTerm tab and resume this session")
            }
            .padding()

            Divider()

            List(session.prompts) { prompt in
                VStack(alignment: .leading, spacing: 4) {
                    Text(prompt.displayTime)
                        .font(AppFont.time)
                        .foregroundStyle(.secondary)
                    ExpandablePromptText(text: prompt.prompt)
                }
                .padding(.vertical, 2)
            }
        }
    }
}
