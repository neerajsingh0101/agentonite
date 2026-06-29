# agentonite

agentonite is a Mac app that keeps track of your Claude Code sessions, prompts, so that after a machine restart you can easily restore your tabs.
<p align="center">
  <a href="https://github.com/neerajsingh0101/agentonite/releases/latest/download/agentonite-macos.dmg">
    <img src="./docs/assets/macos-badge.svg" alt="Download agentonite for macOS" width="180" />
  </a>
</p>

<img width="1442" height="726" alt="restore" src="https://github.com/user-attachments/assets/111d7a8b-4b01-4d1b-a494-eb2867f16bd8" />

## Features

* **Claude Code session tracking** - records session ids, working directories, models, panes, and start times.
* **Prompt history** - stores prompts by day and rolls them up per session for fast review.
* **One-click restore** - opens a WezTerm tab in the original working directory and runs `claude --resume <id>`.
* **Automatic updates** - checks the latest GitHub release with Sparkle and installs signed updates.
* **Dropbox-friendly storage** - uses plain files, so your history can sync across Macs.
* **No daemon or database** - Claude hooks write files, and the SwiftUI app reads them live.
* **Safe onboarding** - merges hooks into `~/.claude/settings.json` without clobbering existing settings.
* **Mac only** - agentonite is built for macOS and WezTerm.

## Installation instructions

1. Download [agentonite-macos.dmg](https://github.com/neerajsingh0101/agentonite/releases/latest/download/agentonite-macos.dmg), open the DMG, and drag `agentonite.app` to Applications.
2. Open `agentonite.app`.
3. During onboarding, choose where agentonite should store session data. Dropbox is suggested if you want the data synced.
4. Click **Allow** when agentonite shows the Claude Code hooks it will install.

agentonite merges into an existing `~/.claude/settings.json` and the install step is idempotent.

The app checks for updates daily. You can also use **agentonite > Check for Updates...** from the macOS menu bar.

### Build from source

```bash
git clone https://github.com/neerajsingh0101/agentonite.git
cd agentonite

# Run from source
swift run

# Build a double-clickable macOS app bundle
scripts/make-app.sh
open agentonite.app

# Build the release DMG
scripts/make-dmg.sh
```

## Cutting a release

Sparkle updates are published from GitHub Releases. Before cutting the first release, add the private Sparkle signing key as a GitHub Actions secret named `SPARKLE_ED_PRIVATE_KEY`.

```bash
.build/artifacts/sparkle/Sparkle/bin/generate_keys \
  --account com.neerajsingh.agentonite \
  -x sparkle_private_key.txt
```

Use the contents of `sparkle_private_key.txt` as the secret value, then delete the file after adding the secret.

To publish an update:

1. Create and publish a GitHub release tag such as `v0.2`.
2. The `Release macOS app` workflow builds `agentonite-macos.dmg`.
3. The workflow signs the update archive, generates `appcast.xml`, and uploads both files to the release.
4. Installed copies of agentonite see the new appcast and offer the update.

## How it works

Three layers, no daemon, no database - just files:

```text
Claude Code hooks  --writes-->  <root>/agentonite/  <--reads--  agentonite.app
      capture                       storage                    view + restore
```

1. **Capture** - two Claude Code hooks are installed during onboarding:
   * `SessionStart` writes `sessions/<id>/meta.json`.
   * `UserPromptSubmit` writes a date-bucketed prompt file and appends to the session's `prompts.jsonl`.
2. **Storage** - prompt and session data lives under the root selected during onboarding:

```text
agentonite/
├── sessions/<session-id>/{meta.json, prompts.jsonl}
└── prompts/<YYYY-MM-DD>/<timestamp>_<sess8>.md
```

3. **View + restore** - the SwiftUI app shows a newest-first **Prompts** view and a grouped **Sessions** view. Restore spawns a WezTerm tab in the session's `cwd` and resumes Claude.

## Not supported

`/branch` creates a new Claude session id and is intentionally not supported. Avoid `/branch` for sessions you want tracked.

## Tech Stack

<p>
  <a href="https://www.swift.org/"><img src="https://img.shields.io/badge/Swift-F05138?logo=swift&logoColor=white" alt="Swift"></a>
  <a href="https://developer.apple.com/xcode/swiftui/"><img src="https://img.shields.io/badge/SwiftUI-0071E3?logo=swift&logoColor=white" alt="SwiftUI"></a>
  <a href="https://developer.apple.com/swift/"><img src="https://img.shields.io/badge/Swift_Package_Manager-F05138?logo=swift&logoColor=white" alt="Swift Package Manager"></a>
  <a href="https://sparkle-project.org/"><img src="https://img.shields.io/badge/Sparkle-0A84FF?logo=macos&logoColor=white" alt="Sparkle"></a>
  <a href="https://wezfurlong.org/wezterm/"><img src="https://img.shields.io/badge/WezTerm-4E49A8?logo=iterm2&logoColor=white" alt="WezTerm"></a>
</p>

## Layout

* `Sources/agentonite/Resources/hooks/` - bash hooks bundled into the app.
* `Sources/agentonite/Install/HookInstaller.swift` - onboarding install and `settings.json` merge.
* `Sources/agentonite/Store/` - folder reader and FSEvents live refresh.
* `Sources/agentonite/Restore/WezTermRestore.swift` - spawn tab and resume.
* `Sources/agentonite/Views/` - onboarding, prompts view, and sessions view.
