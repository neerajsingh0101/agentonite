#!/usr/bin/env bash
# Build agentonite.app — a real, double-clickable macOS app bundle.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
BIN="$(swift build -c release --show-bin-path)"
APP_VERSION="${APP_VERSION:-0.1}"
APP_BUILD="${APP_BUILD:-$APP_VERSION}"
CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"
SPARKLE_FRAMEWORK="$BIN/Sparkle.framework"

APP="agentonite.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"

cp "$BIN/agentonite" "$APP/Contents/MacOS/agentonite"
install_name_tool -add_rpath "@executable_path/../Frameworks" "$APP/Contents/MacOS/agentonite" 2>/dev/null || true

cp "Sources/agentonite/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

if [ -d "$SPARKLE_FRAMEWORK" ]; then
  cp -R "$SPARKLE_FRAMEWORK" "$APP/Contents/Frameworks/"
fi

# Resource bundle that backs Bundle.module (the hook scripts live here).
# Bundle.module finds it via Bundle.main.resourceURL = Contents/Resources.
if [ -d "$BIN/agentonite_agentonite.bundle" ]; then
  cp -R "$BIN/agentonite_agentonite.bundle" "$APP/Contents/Resources/"
fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>agentonite</string>
  <key>CFBundleDisplayName</key><string>agentonite</string>
  <key>CFBundleIdentifier</key><string>com.neerajsingh.agentonite</string>
  <key>CFBundleExecutable</key><string>agentonite</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>${APP_BUILD}</string>
  <key>CFBundleShortVersionString</key><string>${APP_VERSION}</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>SUEnableInstallerLauncherService</key><true/>
  <key>SUEnableAutomaticChecks</key><true/>
  <key>SUAutomaticallyUpdate</key><true/>
  <key>SUScheduledCheckInterval</key><integer>86400</integer>
  <key>SUFeedURL</key><string>https://github.com/neerajsingh0101/agentonite/releases/latest/download/appcast.xml</string>
  <key>SUPublicEDKey</key><string>tsLfpMKlx9XZ7MwOqYWyjnXPzVYekR6Xpm9J+dGJbxM=</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign "$CODE_SIGN_IDENTITY" "$APP"

echo "Built $APP"
echo "Launch it:   open $APP"
echo "Install it:  cp -R $APP /Applications/"
