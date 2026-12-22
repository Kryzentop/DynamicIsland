import AppKit
import SwiftUI

// MARK: - README images
// Renders the real island / lock-screen views into PNGs, with a made-up demo song (generated cover,
// own lyrics) so no real album art ends up on GitHub. Trigger:
//   distributed notification "com.edgar.dynamicisland.selftest.render", object = output folder.

@MainActor
enum Snapshots {
    static func render(app: AppDelegate, to dir: String) {
        let out = URL(fileURLWithPath: dir, isDirectory: true)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let p = app.prefs
        let demo = demoTrack()

        func island(_ name: String, height: CGFloat = 230, setup: (IslandModel) -> Void) {
            let m = IslandModel(np: demo, prefs: p)
            m.metrics = app.model.metrics
            setup(m)
            let view = ZStack(alignment: .top) {
                Wallpaper()
                Rectangle().fill(Color.black.opacity(0.35)).frame(height: m.notchHeight)
                IslandView(np: demo, model: m, p: p).frame(width: 900, height: height)
            }
            .frame(width: 900, height: height)
            .environment(\.snapshot, true)
            capture(view, size: NSSize(width: 900, height: height), to: out.appendingPathComponent(name))
        }

        island("island-live.png", height: 120) { $0.expanded = false }
        island("island-open.png") { $0.expanded = true }

        // Volume after the first two captures (the HUD state is shared).
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            SystemHUD.shared.show(.volume, level: 0.62, muted: false)
            island("island-volume.png", height: 120) { $0.expanded = false }
        }

        // Lock screen (big artwork + lyrics + compact card)
        let lyrics = LyricsStore()
        lyrics.setLines(demoLyrics)
        let lock = LockMock(np: demo, p: p, lyrics: lyrics)
            .frame(width: 1512, height: 982)
            .environment(\.snapshot, true)
            .environment(\.colorScheme, .dark)
        save(lock, out.appendingPathComponent("lockscreen.png"), scale: 1.5)

        // Full-screen lock player (after tapping the artwork)
        let fullState = LockScreenState()
        fullState.visible = true
        fullState.expanded = true
        fullState.lyricsOn = true
        let full = LockFullRoot(np: demo, p: p, state: fullState, lyrics: lyrics)
            .environment(\.snapshot, true)
        capture(full, size: NSSize(width: 1512, height: 982), to: out.appendingPathComponent("lockscreen-full.png"), delay: 1.2)

        // Settings window on two pages (not "Général", which shows the Mac user's name).
        for (page, name, h) in [(SettingsPage.equalizer, "settings-equalizer.png", 1180.0), (SettingsPage.music, "settings-music.png", 760.0)] {
            let view = SettingsView(p: p, np: demo, model: app.model, initialPage: page).environment(\.snapshot, true)
            capture(view, size: NSSize(width: 960, height: h), to: out.appendingPathComponent(name), delay: 1.5, titled: true)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { dlog("snapshots written to \(dir)") }
    }

    /// Test renders for every notched MacBook (approximate notch sizes in points for each scaled
    /// resolution, from the physical notch and the panel density). Trigger: "selftest.matrix", object = folder.
    static let models: [(String, CGFloat, CGFloat, CGFloat, CGFloat)] = [
        ("air13-1024x665", 1024, 665, 130, 24), ("air13-1280x832", 1280, 832, 163, 28),
        ("air13-1470x956", 1470, 956, 187, 32), ("air13-1710x1112", 1710, 1112, 218, 37),
        ("air15-1440x932", 1440, 932, 163, 28), ("air15-1710x1107", 1710, 1107, 194, 33),
        ("pro14-1147x745", 1147, 745, 140, 24), ("pro14-1512x982", 1512, 982, 185, 32),
        ("pro14-1800x1169", 1800, 1169, 220, 38), ("pro16-1312x848", 1312, 848, 140, 24),
        ("pro16-1728x1117", 1728, 1117, 185, 32), ("pro16-2056x1329", 2056, 1329, 220, 38),
    ]

    static func renderMatrix(app: AppDelegate, to dir: String) {
        let out = URL(fileURLWithPath: dir, isDirectory: true)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let p = app.prefs
        let demo = demoTrack()
        let lyrics = LyricsStore()
        lyrics.setLines(demoLyrics)
        for (i, (name, w, h, nw, nh)) in models.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.6) {
                let metrics = NotchMetrics(width: nw, height: nh, hasNotch: true)
                for (suffix, open) in [("live", false), ("open", true)] {
                    let mdl = IslandModel(np: demo, prefs: p)
                    mdl.metrics = metrics
                    mdl.expanded = open
                    let ih: CGFloat = open ? 300 : 90
                    let view = ZStack(alignment: .top) {
                        Wallpaper()
                        Rectangle().fill(Color.black.opacity(0.35)).frame(height: nh)
                        IslandView(np: demo, model: mdl, p: p).frame(width: min(w, 900), height: ih)
                        // Hardware notch outline, on top: nothing important may sit inside it.
                        UnevenRoundedRectangle(bottomLeadingRadius: 8, bottomTrailingRadius: 8)
                            .fill(Color.red.opacity(0.35)).frame(width: nw, height: nh)
                    }
                    .frame(width: min(w, 900), height: ih)
                    .environment(\.snapshot, true)
                    capture(view, size: NSSize(width: min(w, 900), height: ih), to: out.appendingPathComponent("\(name)-island-\(suffix).png"))
                }
                let st = LockScreenState()
                st.visible = true; st.expanded = true; st.lyricsOn = true
                let full = ZStack(alignment: .top) {
                    LockFullRoot(np: demo, p: p, state: st, lyrics: lyrics, topInset: nh)
                    Capsule().fill(Color.red.opacity(0.7)).frame(width: nw, height: nh)   // hardware notch
                }
                .environment(\.snapshot, true)
                capture(full, size: NSSize(width: w, height: h), to: out.appendingPathComponent("\(name)-lock-full.png"), delay: 1.2)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(models.count) * 0.6 + 2) { dlog("matrix written to \(dir)") }
    }

    /// Puts the view in an off-screen window and copies its pixels (renders AppKit-backed controls too).
    private static var keep: [NSWindow] = []
    private static func capture<V: View>(_ view: V, size: NSSize, to url: URL, delay: Double = 0.8, titled: Bool = false) {
        let w = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                         styleMask: titled ? [.titled, .fullSizeContentView] : [.borderless],
                         backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.appearance = NSAppearance(named: .darkAqua)
        w.isReleasedWhenClosed = false
        w.contentView = NSHostingView(rootView: view)
        w.setFrameOrigin(NSPoint(x: -4000, y: -4000))
        w.orderFrontRegardless()
        keep.append(w)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if let v = w.contentView, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
                v.cacheDisplay(in: v.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: url)
            }
            w.orderOut(nil)
            keep.removeAll { $0 === w }
            dlog("snapshot \(url.lastPathComponent)")
        }
    }

    private static func save<V: View>(_ view: V, _ url: URL, scale: CGFloat = 2) {
        let r = ImageRenderer(content: view)
        r.scale = scale
        guard let cg = r.cgImage else { dlog("render failed \(url.lastPathComponent)"); return }
        let rep = NSBitmapImageRep(cgImage: cg)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    static func demoTrack() -> NowPlaying {
        let np = NowPlaying()
        np.title = "Néon Nocturne"
        np.artist = "Dynamic Island"
        np.album = "Demo"
        np.duration = 214
        np.position = 78
        np.positionDate = Date()
        np.isPlaying = true
        np.hasTrack = true
        np.sourceBundle = "com.apple.Music"
        np.sourceName = "Musique"
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Music") {
            np.sourceIcon = NSWorkspace.shared.icon(forFile: url.path)
        }
        np.favorited = true
        let art = demoArtwork()
        np.artwork = art
        np.artAccent = Color(red: 0.95, green: 0.35, blue: 0.55)
        return np
    }

    static let demoLyrics: [LyricLine] = [
        "Les lumières de la ville", "dansent au bord de l'écran", "on roule sans regarder l'heure",
        "le son monte doucement", "jusqu'au lever du soleil", "et la nuit reste avec nous",
    ].enumerated().map { LyricLine(id: $0.offset, time: Double($0.offset) * 12 + 54, text: $0.element) }

    /// Abstract cover drawn in code (sunset over a grid).
    static func demoArtwork() -> NSImage {
        NSImage(size: NSSize(width: 600, height: 600), flipped: false) { r in
            NSGradient(colors: [NSColor(red: 0.12, green: 0.05, blue: 0.3, alpha: 1),
                                NSColor(red: 0.75, green: 0.2, blue: 0.55, alpha: 1),
                                NSColor(red: 1, green: 0.55, blue: 0.3, alpha: 1)])!.draw(in: r, angle: 90)
            let sun = NSRect(x: 150, y: 210, width: 300, height: 300)
            NSGradient(colors: [NSColor(red: 1, green: 0.85, blue: 0.4, alpha: 1),
                                NSColor(red: 1, green: 0.35, blue: 0.5, alpha: 1)])!
                .draw(in: NSBezierPath(ovalIn: sun), angle: -90)
            NSColor(red: 0.12, green: 0.05, blue: 0.3, alpha: 1).setFill()
            for i in 0..<6 { NSRect(x: 140, y: 250 + CGFloat(i) * 22, width: 320, height: 4 + CGFloat(6 - i)).fill() }
            NSColor(red: 0.08, green: 0.03, blue: 0.2, alpha: 1).setFill()
            NSRect(x: 0, y: 0, width: 600, height: 230).fill()
            NSColor(red: 1, green: 0.4, blue: 0.75, alpha: 0.8).setStroke()
            for i in 0...12 {
                let x = CGFloat(i) * 50
                let pth = NSBezierPath(); pth.move(to: NSPoint(x: 300 + (x - 300) * 0.2, y: 230)); pth.line(to: NSPoint(x: x * 2 - 300, y: 0))
                pth.lineWidth = 2; pth.stroke()
            }
            for j in 0..<6 {
                let y = 230 - pow(CGFloat(j), 1.7) * 14
                let pth = NSBezierPath(); pth.move(to: NSPoint(x: 0, y: y)); pth.line(to: NSPoint(x: 600, y: y))
                pth.lineWidth = 2; pth.stroke()
            }
            return true
        }
    }
}

private struct Wallpaper: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.1, green: 0.08, blue: 0.25), Color(red: 0.32, green: 0.14, blue: 0.42),
                                    Color(red: 0.75, green: 0.36, blue: 0.42)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [Color(red: 0.3, green: 0.4, blue: 1).opacity(0.5), .clear],
                           center: .topLeading, startRadius: 10, endRadius: 500)
        }
    }
}

/// Static lock-screen composition for the README (same pieces as the real one).
private struct LockMock: View {
    let np: NowPlaying
    let p: Prefs
    let lyrics: LyricsStore

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                LinearGradient(colors: [Color(red: 0.07, green: 0.04, blue: 0.1), Color(red: 0.22, green: 0.1, blue: 0.26),
                                        Color(red: 0.4, green: 0.17, blue: 0.32)],
                               startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Color(red: 0.75, green: 0.3, blue: 0.6).opacity(0.35), .clear],
                               center: UnitPoint(x: 0.3, y: 0.55), startRadius: 10, endRadius: 600)
                VStack(spacing: 0) {
                    Text("jeudi 17 décembre").font(.system(size: 22, weight: .semibold)).foregroundColor(.white.opacity(0.85))
                    Text("13:47").font(.system(size: 108, weight: .semibold, design: .rounded)).foregroundColor(.white.opacity(0.92))
                }
                .position(x: w / 2, y: h * 0.15)
                Artwork(image: np.artwork, accent: np.artAccent ?? .gray)
                    .frame(width: 230, height: 230)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: (np.artAccent ?? .black).opacity(0.5), radius: 40, y: 10)
                    .position(x: w * 0.5, y: h * 0.47)
                CompactLockCard(np: np, p: p, style: "snapshot", state: LockScreenState())
                    .position(x: w * 0.5, y: h * 0.73 - 64)
            }
        }
    }
}
