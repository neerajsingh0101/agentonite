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

## Signing key

Updates are only installable if they are signed with the one key installed copies
trust. Each build carries a public key in its `Info.plist`, and Sparkle rejects an
update signed by any other key — reporting that to users as nothing at all, so
updates simply stop arriving.

agentonite's key lives on the macOS keychain account **`com.neerajsingh.agentonite`**,
and the app ships the public key `tsLfpMKlx9XZ7MwOqYWyjnXPzVYekR6Xpm9J+dGJbxM=`.
The private key is also in the `SPARKLE_ED_PRIVATE_KEY` repository secret, which
GitHub never shows back.

Neither copy survives a new laptop. A fresh Mac has no key, and `generate_keys`
quietly mints a *new* one; ship with that and every existing install stops
updating. So keep a backup outside both:

```bash
# Back the key up — paste into a password manager, then clear the clipboard
.build/artifacts/sparkle/Sparkle/bin/generate_keys --account com.neerajsingh.agentonite -x /tmp/k.key
pbcopy < /tmp/k.key && rm -P /tmp/k.key

# Confirm the local key is the one the app ships
.build/artifacts/sparkle/Sparkle/bin/generate_keys --account com.neerajsingh.agentonite -p
```

### Restoring the key on a new Mac

Releases keep working before you do any of this — CI signs with the repository
secret, not with your keychain. This restores the local copy, and keeps you from
minting a new key by accident.

**Never run `generate_keys` without `--account`, and never accept a newly
generated key.** Bare `generate_keys` reads a different, unrelated account, finds
a key there, and reports nothing wrong.

```bash
xcode-select --install                    # Command Line Tools; no Xcode needed

git clone git@github.com:neerajsingh0101/agentonite.git ~/code/neerajsingh0101/agentonite
cd ~/code/neerajsingh0101/agentonite && swift build

# Copy the key out of the password manager, then import it. The tr strips a
# trailing newline the clipboard may add; the file must be the 44 base64 chars.
pbpaste | tr -d '[:space:]' > /tmp/k.key \
  && .build/artifacts/sparkle/Sparkle/bin/generate_keys --account com.neerajsingh.agentonite -f /tmp/k.key \
  && rm -P /tmp/k.key

# Must print exactly: tsLfpMKlx9XZ7MwOqYWyjnXPzVYekR6Xpm9J+dGJbxM=
.build/artifacts/sparkle/Sparkle/bin/generate_keys --account com.neerajsingh.agentonite -p
```

That public key is safe to keep in the open — it already ships inside every copy
of the app. That is what makes the check meaningful: if the printed value differs,
stop, because the key in hand is not the one installed copies trust.

If the key is ever lost from both places, it cannot be recovered. The only way
forward is to publish a build carrying a new public key and have everyone install
it by hand once — auto-update cannot cross that gap.

## Cutting a release

Sparkle updates are published from GitHub Releases, signed with the
`SPARKLE_ED_PRIVATE_KEY` repository secret described above.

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
