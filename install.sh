#!/bin/bash
# Dynamic Island for macOS — one-line installer.
#
#   curl -fsSL https://raw.githubusercontent.com/Kryzentop/DynamicIsland/main/install.sh | bash
#
# 1. Downloads the ready-made app from the latest GitHub release (no tools needed).
# 2. If there is none yet, builds it from the source code instead (installs Apple's free
#    command line tools first if they are missing).
# Then puts "Dynamic Island.app" in Applications and opens it.
#
# Uninstall:  curl -fsSL https://raw.githubusercontent.com/Kryzentop/DynamicIsland/main/install.sh | bash -s -- --uninstall
#             (settings are kept; add --purge after --uninstall to erase them too)
#
# Options (environment variables):
#   DI_DIR=/path      install folder (default: /Applications, or ~/Applications if not writable)
#   DI_FROM_SOURCE=1  always build from source
#   DI_NO_OPEN=1      don't quit/open the app (for testing)
#   DI_TARBALL=path   build from a local source archive instead of downloading it (for testing)
set -euo pipefail

REPO="Kryzentop/DynamicIsland"
APP_NAME="Dynamic Island.app"
EXE="DynamicIsland"

bold=$'\033[1m'; green=$'\033[32m'; yellow=$'\033[33m'; red=$'\033[31m'; reset=$'\033[0m'
say()  { printf '%s\n' "${bold}==>${reset} $*"; }
ok()   { printf '%s\n' "${green}✓${reset} $*"; }
warn() { printf '%s\n' "${yellow}!${reset} $*"; }
die()  { printf '%s\n' "${red}✗ $*${reset}" >&2; exit 1; }

# ---------------------------------------------------------------- where to install
if [ -n "${DI_DIR:-}" ]; then
  DEST="$DI_DIR"
elif [ -w /Applications ]; then
  DEST="/Applications"
else
  DEST="$HOME/Applications"
fi
mkdir -p "$DEST"
TARGET="$DEST/$APP_NAME"

# ---------------------------------------------------------------- uninstall
# Removes only the app (in DI_DIR if given, else the standard Applications folders).
# Settings are kept, so reinstalling brings them back; add --purge to erase them too.
if [ "${1:-}" = "--uninstall" ]; then
  say "Removing Dynamic Island…"
  if [ -n "${DI_DIR:-}" ]; then DIRS="$DI_DIR"; else DIRS="/Applications $HOME/Applications"; fi
  removed=0
  for d in $DIRS; do
    if [ -d "$d/$APP_NAME" ]; then
      [ -z "${DI_NO_OPEN:-}" ] && { pkill -x "$EXE" 2>/dev/null || true; }
      rm -rf "$d/$APP_NAME"; removed=1
    fi
  done
  if [ "${2:-}" = "--purge" ]; then
    defaults delete com.edgar.dynamicisland 2>/dev/null || true
    ok "Settings erased."
  fi
  [ "$removed" = 1 ] && ok "Dynamic Island has been removed." || warn "Dynamic Island was not found."
  exit 0
fi

# ---------------------------------------------------------------- checks
[ "$(uname -s)" = "Darwin" ] || die "Dynamic Island only runs on macOS."
OS_VER="$(sw_vers -productVersion)"
OS_MAJOR="${OS_VER%%.*}"; OS_REST="${OS_VER#*.}"; OS_MINOR="${OS_REST%%.*}"
[ "$OS_MAJOR" = "$OS_VER" ] && OS_MINOR=0
if [ "$OS_MAJOR" -lt 14 ] || { [ "$OS_MAJOR" -eq 14 ] && [ "$OS_MINOR" -lt 2 ]; }; then
  die "macOS 14.2 (Sonoma) or newer is required — this Mac has $OS_VER."
fi
[ "$(uname -m)" = "arm64" ] || die "An Apple Silicon Mac (M1 or newer) is required."

WORK="$(mktemp -d -t dynamicisland)"
trap 'rm -rf "$WORK"' EXIT

echo
printf '%s\n' "${bold}Dynamic Island for macOS${reset} — installing into $DEST"
echo

# ---------------------------------------------------------------- 1. ready-made app
installed_from=""
if [ -z "${DI_FROM_SOURCE:-}" ] && [ -z "${DI_TARBALL:-}" ]; then
  say "Looking for the latest ready-made version…"
  URL="$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null \
        | grep -o '"browser_download_url": *"[^"]*/DynamicIsland\.zip"' \
        | head -1 | sed 's/.*"\(https[^"]*\)"/\1/' || true)"
  if [ -n "$URL" ]; then
    say "Downloading $(basename "$URL")…"
    curl -fL --progress-bar "$URL" -o "$WORK/app.zip"
    ditto -x -k "$WORK/app.zip" "$WORK/unzipped"
    FOUND="$(find "$WORK/unzipped" -maxdepth 2 -name "$APP_NAME" -type d | head -1)"
    [ -n "$FOUND" ] || die "The download did not contain $APP_NAME."
    mv "$FOUND" "$WORK/$APP_NAME"
    installed_from="release"
  else
    warn "No ready-made version published yet: building it from the source code instead."
  fi
fi

# ---------------------------------------------------------------- 2. build from source
if [ -z "$installed_from" ]; then
  if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find swiftc >/dev/null 2>&1; then
    say "Apple's command line tools are needed to build the app (free, about 1 GB)."
    say "A macOS window is opening: click « Install » and wait until it finishes."
    xcode-select --install < /dev/null 2>/dev/null || true
    printf "   waiting"
    for _ in $(seq 1 720); do   # up to 1 hour
      if xcode-select -p >/dev/null 2>&1 && xcrun --find swiftc >/dev/null 2>&1; then break; fi
      printf "."; sleep 5
    done
    echo
    xcrun --find swiftc >/dev/null 2>&1 || die "The command line tools are not installed yet. Run this command again once they are."
    ok "Command line tools ready."
  fi

  if [ -n "${DI_TARBALL:-}" ]; then
    cp "$DI_TARBALL" "$WORK/src.tar.gz"
  else
    say "Downloading the source code…"
    curl -fsSL "https://codeload.github.com/$REPO/tar.gz/refs/heads/main" -o "$WORK/src.tar.gz"
  fi
  mkdir -p "$WORK/src"
  tar -xzf "$WORK/src.tar.gz" -C "$WORK/src" --strip-components 1
  [ -f "$WORK/src/build.sh" ] || die "The source archive looks incomplete."

  say "Building (about a minute)…"
  if ! APP_OUT="$WORK/$APP_NAME" FORCE_ADHOC=1 zsh "$WORK/src/build.sh" < /dev/null > "$WORK/build.log" 2>&1; then
    tail -20 "$WORK/build.log" >&2
    die "The build failed (details above)."
  fi
  installed_from="source"
fi

[ -x "$WORK/$APP_NAME/Contents/MacOS/$EXE" ] || die "Something went wrong: the app is incomplete."

# ---------------------------------------------------------------- 3. install
if [ -z "${DI_NO_OPEN:-}" ]; then
  pkill -x "$EXE" 2>/dev/null && sleep 1 || true
fi
rm -rf "$TARGET"
ditto "$WORK/$APP_NAME" "$TARGET"
# Downloaded with curl, so macOS adds no quarantine flag; remove it anyway in case.
xattr -dr com.apple.quarantine "$TARGET" 2>/dev/null || true
ok "Installed: $TARGET  (from the $installed_from)"

if [ -z "${DI_NO_OPEN:-}" ]; then
  open "$TARGET" < /dev/null
  echo
  ok "Dynamic Island is running — look at your notch!"
fi

cat <<EOF

${bold}Good to know${reset}
  • Settings: right-click the island → Réglages…
  • To control the volume/brightness keys, macOS will ask for Accessibility access
    (System Settings → Privacy & Security → Accessibility → Dynamic Island).
  • The audio-reactive equalizer asks once for permission to capture system audio.
  • Update: run the same command again.   Uninstall: add  --uninstall  (see README).

EOF
