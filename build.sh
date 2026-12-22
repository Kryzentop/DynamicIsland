#!/bin/zsh
set -e
SRC="$(cd "$(dirname "$0")" && pwd)"
# Version shown in the app and compared by the updater. Releases pass it from the tag (v2.2.0 → 2.2.0).
VERSION="${VERSION:-2.3.0}"
APP="${APP_OUT:-$HOME/Applications/Dynamic Island.app}"
EXE="DynamicIsland"

echo "[1/4] Compiling…"
mkdir -p "$SRC/build"
xcrun swiftc -O \
  -o "$SRC/build/$EXE" \
  "$SRC/main.swift" "$SRC/AudioMeter.swift" "$SRC/LockScreenPlayer.swift" "$SRC/SystemHUD.swift" "$SRC/Shelf.swift" "$SRC/Monitors.swift" "$SRC/Settings.swift" "$SRC/FocusTimer.swift" "$SRC/Lyrics.swift" "$SRC/Snapshots.swift" "$SRC/Updater.swift" \
  -framework AppKit -framework SwiftUI -framework CoreAudio -framework Accelerate -framework AVKit -framework IOKit -framework CoreMediaIO \
  -target arm64-apple-macos14.2
xcrun clang -dynamiclib -fobjc-arc -O2 -arch arm64 -mmacosx-version-min=13.0 \
  -framework Foundation -o "$SRC/build/NowPlayingBridge.dylib" "$SRC/NowPlayingBridge.m"

echo "[2/4] Assembling .app bundle…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$SRC/build/$EXE" "$APP/Contents/MacOS/$EXE"
cp "$SRC/build/NowPlayingBridge.dylib" "$APP/Contents/Resources/NowPlayingBridge.dylib"
[ -f "$SRC/assets/AppIcon.icns" ] && cp "$SRC/assets/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Dynamic Island</string>
  <key>CFBundleDisplayName</key><string>Dynamic Island</string>
  <key>CFBundleIdentifier</key><string>com.edgar.dynamicisland</string>
  <key>CFBundleExecutable</key><string>$EXE</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.2</string>
  <key>LSUIElement</key><true/>
  <key>NSAudioCaptureUsageDescription</key>
  <string>Faire bouger l’égaliseur de la Dynamic Island au rythme de la musique.</string>
  <key>NSAppleEventsUsageDescription</key>
  <string>Afficher et contrôler la musique en cours (Music et Spotify) dans la Dynamic Island.</string>
</dict>
</plist>
PLIST

echo "[3/4] Ad-hoc code signing…"
# Stable local identity (created once in the login keychain) so macOS keeps permissions
# (audio capture, accessibility) across rebuilds; falls back to ad-hoc if missing.
IDENTITY="Dynamic Island Local Signing"
if [ -z "${FORCE_ADHOC:-}" ] && security find-certificate -c "$IDENTITY" >/dev/null 2>&1; then SIGN="$IDENTITY"; else SIGN="-"; fi
codesign --force --deep --sign "$SIGN" "$APP" 2>&1 | tail -2 || true

echo "[4/4] Done:"
echo "$APP"
codesign -dv "$APP" 2>&1 | grep -E 'Identifier|Signature' || true
