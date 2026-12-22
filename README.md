<div align="center">
  <img src="./assets/banner.png" alt="DynamicIsland banner" width="100%" />
</div>
<p align="center">
  <a href="https://github.com/Kryzentop/DynamicIsland/actions/workflows/ci.yml"><img src="https://github.com/Kryzentop/DynamicIsland/actions/workflows/ci.yml/badge.svg" alt="DynamicIsland CI" /></a>
</p>


<div align="center">

# Dynamic Island for macOS

**A 100% native, free, open-source Dynamic Island for notched MacBooks — written in pure Swift (`SwiftUI` + `AppKit` + `Core Audio` + `Objective-C`) with zero Xcode project and zero dependencies.**

[![macOS 14.2+](https://img.shields.io/badge/macOS-14.2%2B%20Apple%20Silicon-161b22?style=flat-square&logo=apple&logoColor=e6edf3)](https://github.com/Kryzentop/DynamicIsland/releases/latest)
[![Swift 6](https://img.shields.io/badge/Swift-6-161b22?style=flat-square&logo=swift&logoColor=F05138)](https://swift.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-161b22?style=flat-square)](./LICENSE)
[![Download Release](https://img.shields.io/badge/Download-v2.0.0-238636?style=flat-square&logo=github&logoColor=white)](https://github.com/Kryzentop/DynamicIsland/releases/latest)

</div>

<!-- TIP: Drag & drop a 10-second macOS screen recording (.mp4/.mov) right here in GitHub's README editor for instant autoplay preview! -->

---

## Screenshots

| Live activity | Volume HUD |
| --- | --- |
| ![Compact live activity](./assets/screenshots/island-live.png) | ![Volume HUD in the notch](./assets/screenshots/island-volume.png) |

![Expanded player](./assets/screenshots/island-open.png)

**Lock screen** — big artwork and a glass mini player:

![Lock screen player](./assets/screenshots/lockscreen.jpg)

Click the artwork and the player goes full screen, iPhone-style: the wallpaper is replaced by a blurred blend of the album colours, and a button adds time-synced lyrics next to it. Click the artwork again to shrink it back.

![Full-screen lock screen player](./assets/screenshots/lockscreen-full.jpg)

**Settings** — Liquid Glass window with live preview, 5-band equalizer curve and source picker:

| Equalizer | Music source |
| --- | --- |
| ![Equalizer settings](./assets/screenshots/settings-equalizer.jpg) | ![Music settings](./assets/screenshots/settings-music.jpg) |

<sub>Images are rendered by the app itself (`com.edgar.dynamicisland.selftest.render`) with a demo track and a generated cover.</sub>

## Why Dynamic Island?

| Feature | **DynamicIsland (This Repo)** | Paid Notch Apps ($10–$20 / sub) |
| :--- | :---: | :---: |
| **Price & License** | **Free & Open Source (MIT)** | Paid / Subscription |
| **Engine** | Pure Swift + AppKit + Core Audio | Often heavy / closed-source |
| **Real-time FFT Audio Equalizer** | Native Core Audio tap + Accelerate FFT | Fake animation or none |
| **Lock Screen Liquid Glass Player** | Built-in | Rarely supported |
| **AirDrop File Shelf & Clipboard** | Built-in (memory-only, ignores passwords) | Paywalled |
| **Telemetry / Tracking** | **Zero (100% local)** | Varies |

---

## Features

- **Focus / Pomodoro Timer (New in v2.0)** — Native timer tab right inside the notch (`5m`, `15m`, `25m`, `50m` presets, live countdown wing while collapsed, animated progress capsule, and subtle Glass chime on completion).
- **Universal Now Playing** — Works with Apple Music, Spotify, browsers, and any media app via a lightweight Objective-C MediaRemote bridge. Displays album artwork, adaptive accent color extracted from the cover, scrubber bar, and playback controls.
- **Reactive Audio Equalizer** — Live spectrum bars driven by real system audio (`Core Audio` process tap + `Accelerate` FFT — not fake randomized animations).
- **Liquid Glass Lock Screen Player** — Sleek frosted media player with album art right above your macOS lock-screen profile avatar.
- **Volume & Brightness HUD** — Replaces the default macOS square HUD directly inside the notch (supports `⌥⇧` fine-grained quarter-step adjustments).
- **Battery & Charging** — Smooth charging animation and low-battery indicator.
- **AirDrop File Shelf** — Drag any file or folder from Finder or the Dock straight onto the notch to hold it temporarily or send it via AirDrop.
- **Privacy-First Clipboard History** — Stores the last 12 copied items strictly in RAM (never written to disk; concealed/password manager items automatically ignored).
- **Mic & Camera Privacy Pill** — Live orange/green indicator showing which app is actively using your microphone or camera.
- **AirPods Popup** — Native connection animation showing battery levels for left/right earbuds and charging case.
- **Stealth & Customization** — Automatically hides in fullscreen apps, optional invisibility in screenshots/recordings, and a full Settings window (right-click the island → *Réglages…*).
- **Lock Screen Player** — Big artwork and a compact glass player (favourite for Apple Music, seek, audio output). Click the artwork for an iPhone-style full-screen player with an album-colour background and time-synced lyrics (from the free [LRCLIB](https://lrclib.net) database: only title, artist, album and duration are sent). While lyrics are shown on the locked screen, the display stays on.
- **Deep Customization** — System Settings–style window with 17 pages and a live preview of the island: island, outline and shadow colors, artwork and text sizes, compact layout, equalizer bars (count, width, color), volume HUD style, durations and more. 6 one-click themes (Apple, Minimal, Neon, Big, Compact, Bouncy) plus JSON export / import of all settings.

---

## Install

### Easiest — one command

Open **Terminal** (Applications → Utilities), paste this line and press Return:

```bash
curl -fsSL https://raw.githubusercontent.com/Kryzentop/DynamicIsland/main/install.sh | bash
```

That's it: it downloads the app, puts **Dynamic Island** in your Applications folder and opens it. No Xcode, no Gatekeeper warning.

- It uses the ready-made app from the latest [release](https://github.com/Kryzentop/DynamicIsland/releases/latest) when there is one; otherwise it builds the app from the source (about a minute — macOS may first offer to install Apple's free command line tools: click **Install**, the script waits).
- **Update:** when a new version is out, a **Mettre à jour** button appears in Settings (and in the island's right-click menu and the menu-bar icon): one click downloads it, replaces the app and restarts it. The app checks GitHub's public release page at launch and every 6 hours — nothing about you or your Mac is sent — and you can turn that off in Settings → Général. Running the install command again also updates.
- **Uninstall** (your settings are kept; add `--purge` to erase them too):
  ```bash
  curl -fsSL https://raw.githubusercontent.com/Kryzentop/DynamicIsland/main/install.sh | bash -s -- --uninstall
  ```

Requires macOS 14.2 or newer on an Apple Silicon Mac (every Mac with a notch is one).

Works on **every MacBook with a notch** — MacBook Air 13" and 15" (M2 and later), MacBook Pro 14" and 16" (2021 and later) — at any display scaling: the island measures the real notch of your screen (Settings → Taille shows it) and the open island always keeps its buttons clear of it. With an external display as main screen it stays on the built-in one; with the lid closed it moves to the main display.

### Option 1 — Homebrew

```bash
brew tap Kryzentop/tap
brew install --cask --no-quarantine dynamic-island
```

### Option 2 — Download Pre-Built App

1. Download **`DynamicIsland.zip`** (or `DynamicIsland-macos-arm64.zip` on older releases) from [**Releases**](https://github.com/Kryzentop/DynamicIsland/releases/latest).
2. Unzip and move `Dynamic Island.app` into `/Applications` or `~/Applications`.
3. Because the release is ad-hoc signed (no paid Apple Developer notarization), clear Gatekeeper quarantine once:
   ```bash
   xattr -dr com.apple.quarantine "/Applications/Dynamic Island.app"
   open "/Applications/Dynamic Island.app"
   ```

### Option 3 — Build from Source (No Xcode Project Needed)

Requires **macOS 14.2+ (Apple Silicon)** and Xcode Command Line Tools (`swiftc` / Swift 6).

```bash
git clone https://github.com/Kryzentop/DynamicIsland.git
cd DynamicIsland
zsh build.sh
open ~/Applications/"Dynamic Island.app"
```

The build script compiles everything into `~/Applications/Dynamic Island.app`. If a local keychain signing certificate named `Dynamic Island Local Signing` exists, `build.sh` reuses it so macOS preserves permissions across rebuilds; otherwise it falls back to ad-hoc signing.

### For maintainers — publishing a release

Publishing a release on GitHub (**Releases → Draft a new release → Publish**) runs `.github/workflows/release.yml`, which builds the app and attaches `DynamicIsland.zip`. From then on, the one-command installer downloads that ready-made app instead of building it.

---

## Permissions

- **System Audio Recording** — Required for the live Core Audio FFT equalizer.
- **Accessibility** — Required to intercept and replace the system Volume & Brightness HUD.

---

## Architecture

| File | Responsibility |
| :--- | :--- |
| `main.swift` | Application lifecycle, Dynamic Island views, animations, preferences |
| `NowPlayingBridge.m` | Objective-C dynamic library bridging macOS universal Now Playing |
| `AudioMeter.swift` | Real-time Core Audio tap & `Accelerate` FFT spectrum analyzer |
| `LockScreenPlayer.swift` | Liquid Glass lock-screen media controller |
| `SystemHUD.swift` | Volume, brightness, battery, fullscreen & screen-capture stealth |
| `Shelf.swift` | Drag-and-drop file shelf & AirDrop integration |
| `Monitors.swift` | Mic/camera usage monitor, in-memory clipboard history, AirPods battery |
| `FocusTimer.swift` | Native Focus / Pomodoro timer tab & live notch countdown wing |
| `Lyrics.swift` | Time-synced lyrics (LRCLIB) for the lock screen |
| `Snapshots.swift` | Renders the README images |
| `Updater.swift` | In-app updates from GitHub releases (check, download, swap, restart) |
| `install.sh` | One-command installer (release download or source build) |
| `Settings.swift` | Settings window, live preview, themes, export / import |
| `build.sh` | Single-command `swiftc` + `clang` compiler & `.app` bundler |

> **Note:** Uses private macOS frameworks (`MediaRemote`, `SkyLight`, `DisplayServices`) for deep system integration and is therefore distributed directly via GitHub Releases rather than the Mac App Store.

---

## License

MIT © [Edgar (Kryzentop)](https://github.com/Kryzentop)
