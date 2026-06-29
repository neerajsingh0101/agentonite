import SwiftUI
import AppKit

/// Two-step first run:
///   1. Pick the data folder → Continue
///   2. Review and grant the two permissions → Allow (performs the install)
struct OnboardingView: View {
    var onDone: (AppConfig) -> Void

    enum Step { case folder, permissions, done }

    @State private var step: Step = .folder
    @State private var root: String = ConfigStore.defaultRoot
    @State private var installing = false
    @State private var errorMessage: String?
    @State private var installedConfig: AppConfig?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                switch step {
                case .folder: folderStep
                case .permissions: permissionsStep
                case .done: doneStep
                }
            }
            .padding(32)
            .frame(maxWidth: 700)
        }
    }

    // MARK: Step 1 — choose folder

    private var folderStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Welcome to agentonite").font(.largeTitle).bold()
                Text("agentonite keeps a tab on your Claude Code sessions so a crash, logout, or restart never loses track of which session was doing what — and lets you jump back into the right WezTerm tab in one click.")
                    .foregroundStyle(.secondary)
            }

            Text("Step 1 of 2").font(.caption).foregroundStyle(.secondary)

            GroupBox("Where should agentonite store its data?") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        TextField("Folder", text: $root).textFieldStyle(.roundedBorder)
                        Button("Choose…", action: chooseFolder)
                    }
                    Text("Tip: most people keep this inside Dropbox, iCloud Drive, or Google Drive so it's backed up automatically.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                .padding(6)
            }

            HStack {
                Spacer()
                Button(action: { step = .permissions }) {
                    Text("Continue").frame(minWidth: 90)
                }
                .buttonStyle(.borderedProminent)
                .disabled(root.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    // MARK: Step 2 — permissions

    private var permissionsStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Step 2 of 2").font(.caption).foregroundStyle(.secondary)
                Text("Here's what you're allowing agentonite to do").font(.title2).bold()
                Text("agentonite can't see your sessions on its own — Claude Code has to feed it the data. Granting the two permissions below is what makes that happen.")
                    .foregroundStyle(.secondary)
            }

            GroupBox {
                VStack(alignment: .leading, spacing: 18) {
                    permission(
                        title: "Allow installing two capture hooks",
                        body: "Two small scripts are saved to ~/.claude/hooks: one records each session when it starts, the other saves a copy of every prompt you send into your data folder. These are the source of everything agentonite shows you. If you don't allow this, agentonite has nothing to display and can't restore your sessions. The scripts only write to your data folder — they never read your code or send anything over the network."
                    )
                    Divider()
                    permission(
                        title: "Allow registering the hooks with Claude Code",
                        body: "Saving the scripts isn't enough — Claude Code only runs them if they're listed in its settings. This appends two entries to ~/.claude/settings.json (under SessionStart and UserPromptSubmit) that point at the scripts above. Your existing settings are kept exactly as they are; agentonite only adds its own entries and never overwrites anything."
                    )
                }
                .padding(6)
            }

            Label("Note: agentonite does not support /branch (forked sessions). Avoid /branch for sessions you want tracked.",
                  systemImage: "info.circle")
                .font(.callout).foregroundStyle(.secondary)

            Text("Data folder: \(root)")
                .font(.callout.monospaced()).foregroundStyle(.secondary)

            if let errorMessage {
                Text(errorMessage).foregroundStyle(.red).font(.callout)
            }

            HStack {
                Button("Back") { step = .folder }
                    .disabled(installing)
                Spacer()
                Button(action: runInstall) {
                    Text(installing ? "Setting up…" : "Allow").frame(minWidth: 90)
                }
                .buttonStyle(.borderedProminent)
                .disabled(installing)
            }
        }
    }

    // MARK: Step 3 — done

    private var doneStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Label("Setup complete", systemImage: "checkmark.circle.fill")
                    .font(.title2).bold().foregroundStyle(.green)
                Text("agentonite is now capturing your Claude Code sessions.")
                    .foregroundStyle(.secondary)
            }

            GroupBox("What about sessions you already have open?") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("You don't need to do anything. Claude Code reloads hooks while it's running, so sessions that are already open will start capturing prompts automatically — usually within a few seconds.")
                    Text("If a session you already had open hasn't shown up after a few seconds, restart it to force the reload — press Ctrl+C to exit, then run:")
                        .foregroundStyle(.secondary)
                    Text("claude --resume")
                        .font(.callout.monospaced())
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
                }
                .font(.callout)
                .padding(6)
            }

            HStack {
                Spacer()
                Button(action: { if let installedConfig { onDone(installedConfig) } }) {
                    Text("Open agentonite").frame(minWidth: 120)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func permission(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).fontWeight(.semibold)
            Text(body).font(.callout).foregroundStyle(.secondary)
        }
    }

    // MARK: Actions

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Select"
        panel.message = "Choose where to keep the agentonite folder"
        if panel.runModal() == .OK, let url = panel.url {
            root = url.appendingPathComponent("agentonite").path
        }
    }

    private func runInstall() {
        installing = true
        errorMessage = nil
        do {
            try HookInstaller.install(root: root)
            installedConfig = AppConfig(root: root)
            installing = false
            step = .done
        } catch {
            errorMessage = error.localizedDescription
            installing = false
        }
    }
}
