import AppKit
import SwiftUI
import IOKit.pwr_mgt
import CoreImage
import AVKit
import Combine

// MARK: - Backgrounds

/// Behind-window blur, masked to a rounded rect (works on transparent panels).
struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var radius: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.blendingMode = .behindWindow
        v.state = .active
        v.material = material
        v.maskImage = Self.mask(radius)
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {
        v.material = material
        v.maskImage = Self.mask(radius)
    }
    static func mask(_ r: CGFloat) -> NSImage {
        let size = NSSize(width: r * 2 + 1, height: r * 2 + 1)
        let img = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r).fill()
            return true
        }
        img.capInsets = NSEdgeInsets(top: r, left: r, bottom: r, right: r)
        img.resizingMode = .stretch
        return img
    }
}

struct PlayerBackground: ViewModifier {
    let style: String
    let radius: CGFloat

    @ViewBuilder func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        switch style {
        case "glass":
            #if compiler(>=6.2)
            if #available(macOS 26.0, *) {
                content.glassEffect(.regular, in: shape)
            } else {
                content.background(VisualEffectBackground(material: .hudWindow, radius: radius))
                    .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
            }
            #else
            content.background(VisualEffectBackground(material: .hudWindow, radius: radius))
                .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
            #endif
        case "snapshot":
            content.background(shape.fill(Color.white.opacity(0.13)))
                .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.08)],
                                                           startPoint: .top, endPoint: .bottom), lineWidth: 1))
        case "frosted":
            content.background(VisualEffectBackground(material: .hudWindow, radius: radius))
                .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
        default:
            content.background(shape.fill(Color.black.opacity(0.6)))
                .overlay(shape.strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
        }
    }
}

// MARK: - Snapshot mode (README images): AppKit-backed views are swapped for plain SwiftUI ones

private struct SnapshotKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var snapshot: Bool {
        get { self[SnapshotKey.self] }
        set { self[SnapshotKey.self] = newValue }
    }
}

// MARK: - Small pieces

struct ExplicitBadge: View {
    var body: some View {
        Text("E")
            .font(.system(size: 10, weight: .heavy))
            .foregroundColor(.black.opacity(0.85))
            .frame(width: 15, height: 15)
            .background(RoundedRectangle(cornerRadius: 3, style: .continuous).fill(Color.white.opacity(0.88)))
    }
}

/// The "······" indicator: flat dots when paused, a small live waveform while playing.
struct DotsWave: View {
    var playing: Bool
    @ObservedObject private var meter = AudioMeter.shared
    private let map = [1, 0, 3, 2, 0, 1]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !playing || meter.active)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            HStack(spacing: 2.5) {
                ForEach(0..<6, id: \.self) { i in
                    let lv: CGFloat = !playing ? 0
                        : meter.active ? meter.levels[map[i]]
                        : CGFloat(0.5 + 0.5 * sin(t * (2.4 + Double(i) * 0.5) + Double(i)))
                    Capsule().fill(Color.white.opacity(0.45))
                        .frame(width: 2.5, height: 2.5 + 11 * lv)
                }
            }
            .frame(height: 14)
            .animation(.linear(duration: 0.08), value: meter.levels)
        }
    }
}

struct AirPlayButton: NSViewRepresentable {
    func makeNSView(context: Context) -> AVRoutePickerView {
        let v = AVRoutePickerView()
        v.isRoutePickerButtonBordered = false
        v.setRoutePickerButtonColor(NSColor.white.withAlphaComponent(0.55), for: .normal)
        v.setRoutePickerButtonColor(NSColor.white, for: .active)
        return v
    }
    func updateNSView(_ nsView: AVRoutePickerView, context: Context) {}
}

// MARK: - Glass player card (Apple Music style)

struct GlassPlayerCard: View {
    @ObservedObject var np: NowPlaying
    @ObservedObject var p: Prefs
    var width: CGFloat
    var style: String
    @State private var dragFrac: Double? = nil

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                if p.lockShowArtwork {
                Artwork(image: np.artwork, accent: np.artAccent ?? Color(white: 0.35))
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5))
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
                    .onTapGesture { np.openSourceApp() }
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        Text(np.title.isEmpty ? "—" : np.title)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        if np.explicit { ExplicitBadge() }
                    }
                    Text(np.artist.isEmpty ? np.sourceName : np.artist)
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.6))
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if p.lockShowWave { DotsWave(playing: np.isPlaying) }
            }
            scrubber
            HStack {
                Button { np.openSourceApp() } label: {
                    Image(systemName: "quote.bubble")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundColor(.white.opacity(0.55))
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
                .help("Paroles — ouvre \(np.sourceName)")
                Spacer()
                HStack(spacing: 46) {
                    big("backward.fill", 26) { np.previous() }
                    big(np.isPlaying ? "pause.fill" : "play.fill", 34) { np.playPause() }
                    big("forward.fill", 26) { np.next() }
                }
                Spacer()
                AirPlayButton().frame(width: 32, height: 32).help("AirPlay")
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 22)
        .padding(.bottom, 16)
        .frame(width: width)
        .environment(\.colorScheme, .dark)
        .modifier(PlayerBackground(style: style, radius: 30))
    }

    private var scrubber: some View {
        let frac = dragFrac ?? (np.duration > 0 ? min(1, np.position / np.duration) : 0)
        return HStack(spacing: 14) {
            Text(fmt(frac * np.duration)).modifier(CardTime()).frame(minWidth: 40, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.18))
                    Capsule().fill(Color.white.opacity(0.85))
                        .frame(width: max(7, geo.size.width * CGFloat(frac)))
                        .animation(dragFrac == nil ? .linear(duration: 1) : nil, value: frac)
                }
                .frame(height: dragFrac == nil ? 7 : 10)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        guard p.allowSeek, np.duration > 0 else { return }
                        dragFrac = min(1, max(0, Double(v.location.x / geo.size.width)))
                    }
                    .onEnded { _ in
                        if let f = dragFrac { np.seek(to: f * np.duration) }
                        dragFrac = nil
                    })
            }
            .frame(height: 16)
            Text("−" + fmt(max(0, np.duration - frac * np.duration))).modifier(CardTime()).frame(minWidth: 40, alignment: .trailing)
        }
    }

    private func big(_ symbol: String, _ size: CGFloat, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: size + 16, height: size + 10)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
    }

    private func fmt(_ s: Double) -> String {
        guard s.isFinite else { return "0:00" }
        let t = Int(s.rounded())
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}

// MARK: - Compact lock-screen player (under the big artwork)

struct CompactLockCard: View {
    @ObservedObject var np: NowPlaying
    @ObservedObject var p: Prefs
    var style: String
    var state: LockScreenState? = nil
    @Environment(\.snapshot) private var snapshot
    @State private var dragFrac: Double? = nil

    var body: some View {
        VStack(spacing: 9) {
            ZStack {
                VStack(spacing: 1) {
                    HStack(spacing: 5) {
                        Text(np.title.isEmpty ? "—" : np.title)
                            .font(.system(size: 13, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                        if np.explicit { ExplicitBadge().scaleEffect(0.8) }
                    }
                    Text(np.artist.isEmpty ? np.sourceName : np.artist)
                        .font(.system(size: 12)).foregroundColor(.white.opacity(0.6)).lineLimit(1)
                }
                .padding(.horizontal, 40)
                if p.lockShowWave {
                    HStack { Spacer(); DotsWave(playing: np.isPlaying).scaleEffect(0.75) }
                }
            }
            scrubber
            HStack {
                leftButton
                Spacer()
                HStack(spacing: 30) {
                    button("backward.fill", 19) { np.previous() }
                    button(np.isPlaying ? "pause.fill" : "play.fill", 27) { np.playPause() }
                    button("forward.fill", 19) { np.next() }
                }
                Spacer()
                if snapshot {
                    Image(systemName: "laptopcomputer").font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7)).frame(width: 28, height: 28)
                } else {
                    AirPlayButton().frame(width: 28, height: 28).help("Sortie audio")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 15)
        .padding(.bottom, 11)
        .frame(width: 340)
        .environment(\.colorScheme, .dark)
        .modifier(PlayerBackground(style: style, radius: 26))
        .onAppear { if !snapshot { np.refreshFavorite() } }
        .onChange(of: np.trackChanges) { _ in np.refreshFavorite() }
    }

    @ViewBuilder private var leftButton: some View {
        if np.sourceBundle == "com.apple.Music", let fav = np.favorited {
            Button { np.toggleFavorite() } label: {
                Image(systemName: fav ? "heart.fill" : "heart")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(fav ? Color(red: 1, green: 0.27, blue: 0.4) : .white.opacity(0.85))
                    .frame(width: 28, height: 28).contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            .help(fav ? "Retirer des favoris" : "Ajouter aux favoris")
        } else if let state = state {
            Button { withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) { state.expanded = true } } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.8))
                    .frame(width: 28, height: 28).contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            .help("Agrandir")
        } else {
            Color.clear.frame(width: 28, height: 28)
        }
    }

    private var scrubber: some View {
        let frac = dragFrac ?? (np.duration > 0 ? min(1, np.position / np.duration) : 0)
        return HStack(spacing: 9) {
            Text(fmt(frac * np.duration)).modifier(SmallTime()).frame(minWidth: 30, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.2))
                    Capsule().fill(Color.white.opacity(0.9))
                        .frame(width: max(5, geo.size.width * CGFloat(frac)))
                        .animation(dragFrac == nil ? .linear(duration: 1) : nil, value: frac)
                }
                .frame(height: dragFrac == nil ? 5 : 8)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        guard p.allowSeek, np.duration > 0 else { return }
                        dragFrac = min(1, max(0, Double(v.location.x / geo.size.width)))
                    }
                    .onEnded { _ in
                        if let f = dragFrac { np.seek(to: f * np.duration) }
                        dragFrac = nil
                    })
            }
            .frame(height: 14)
            Text("-" + fmt(max(0, np.duration - frac * np.duration))).modifier(SmallTime()).frame(minWidth: 30, alignment: .trailing)
        }
    }

    private func button(_ symbol: String, _ size: CGFloat, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: size + 12, height: size + 8)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
    }

    private func fmt(_ s: Double) -> String {
        guard s.isFinite else { return "0:00" }
        let t = Int(s.rounded())
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}

struct SmallTime: ViewModifier {
    func body(content: Content) -> some View {
        content.font(.system(size: 10.5, weight: .semibold).monospacedDigit()).foregroundColor(.white.opacity(0.6))
    }
}

/// Where the big-artwork column sits: centered, or on the left when lyrics are shown on the right.
enum LockLayout {
    static let cardHeight: CGFloat = 128
    /// Lyrics only appear in the full-screen player now (button there), never on the small layout.
    static func lyricsShown(_ p: Prefs) -> Bool { false }
    static func columnFraction(_ p: Prefs) -> CGFloat { lyricsShown(p) ? 0.34 : 0.5 }
}

/// Big artwork + synced lyrics, above the compact card. Lives in its own click-through window.
struct LockArtRoot: View {
    @ObservedObject var np: NowPlaying
    @ObservedObject var p: Prefs
    @ObservedObject var state: LockScreenState
    @ObservedObject var lyrics = LyricsStore.shared

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let showLyrics = LockLayout.lyricsShown(p)
            let cx = w * LockLayout.columnFraction(p)
            let side = max(80, min(230 * p.lockScale, h - 12))
            ZStack {
                if state.visible && np.hasTrack {
                    if p.lockShowArtwork {
                        Button {
                            withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) { state.expanded = true }
                        } label: {
                            Artwork(image: np.artwork, accent: np.artAccent ?? Color(white: 0.35))
                                .frame(width: side, height: side)
                                .clipShape(RoundedRectangle(cornerRadius: side * 0.08, style: .continuous))
                                .contentShape(RoundedRectangle(cornerRadius: side * 0.08, style: .continuous))
                        }
                        .buttonStyle(PressScale())
                        .help("Agrandir")
                        .shadow(color: (np.artAccent ?? .black).opacity(0.45), radius: 40, y: 10)
                        .shadow(color: .black.opacity(0.4), radius: 14, y: 6)
                        .scaleEffect(state.expanded ? 1.6 : 1)
                        .opacity(state.expanded ? 0 : 1)
                        .position(x: cx, y: h / 2)
                            .transition(.modifier(active: BlurFade(hidden: true), identity: BlurFade(hidden: false)))
                    }
                    if showLyrics {
                        LyricsView(np: np, fontSize: 23 * min(1.1, p.lockScale + 0.1))
                            .frame(width: w * 0.30, height: h + 40)
                            .opacity(state.expanded ? 0 : 1)
                            .allowsHitTesting(false)
                            .position(x: w * 0.66, y: h / 2)
                            .transition(.opacity)
                    }
                }
            }
            .animation(.spring(response: 0.6, dampingFraction: 0.88), value: showLyrics)
            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: state.visible && np.hasTrack)
            .animation(.spring(response: 0.55, dampingFraction: 0.86), value: state.expanded)
        }
        .environment(\.colorScheme, .dark)
    }
}

// MARK: - Full-screen lock player (tap the artwork, like on iPhone)

/// Background made from the artwork itself: a tiny, heavily blurred copy fills the whole screen, so
/// the wallpaper is hidden and the colours melt together from the album (like Apple Music).
struct AlbumBackdrop: View {
    var image: NSImage?
    var accent: Color

    var body: some View {
        ZStack {
            Color.black
            if let img = image.flatMap(AlbumBackdrop.blurred) {
                // Overlay on a flexible Color so the filled image can't make the layout wider than the screen
                // (that pushed the whole player ~30 pt to the left).
                Color.clear.overlay(
                    Image(nsImage: img).resizable().interpolation(.high).aspectRatio(contentMode: .fill)
                )
                .clipped()
                .id(ObjectIdentifier(img))
                .transition(.opacity)
            } else {
                LinearGradient(colors: [accent, accent.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            LinearGradient(colors: [.black.opacity(0.12), .black.opacity(0.42)], startPoint: .top, endPoint: .bottom)
        }
        .clipped()
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.9), value: image.map(ObjectIdentifier.init))
    }

    private static var cache: (ObjectIdentifier, NSImage)?
    private static let ciContext = CIContext(options: [.cacheIntermediates: false])

    /// Two copies of the cover mixed on a small canvas, then blurred and saturated with Core Image.
    /// Done once per cover, so the full-screen background costs nothing while it is shown.
    static func blurred(_ src: NSImage) -> NSImage? {
        let id = ObjectIdentifier(src)
        if let c = cache, c.0 == id { return c.1 }
        let W = 320, H = 200
        guard let cg = src.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        ctx.interpolationQuality = .high
        ctx.setFillColor(.black); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        // Big copy turned upside down on the right, smaller one on the top-left.
        ctx.saveGState()
        ctx.translateBy(x: CGFloat(W) * 0.78, y: CGFloat(H) * 0.3)
        ctx.rotate(by: .pi)
        ctx.draw(cg, in: CGRect(x: -230, y: -230, width: 460, height: 460))
        ctx.restoreGState()
        ctx.setAlpha(0.9)
        ctx.draw(cg, in: CGRect(x: -60, y: CGFloat(H) * 0.62 - 150, width: 300, height: 300))
        guard let mixed = ctx.makeImage() else { return nil }
        let ci = CIImage(cgImage: mixed).clampedToExtent()
            .applyingGaussianBlur(sigma: 22)
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 1.45, kCIInputBrightnessKey: -0.02])
            .cropped(to: CGRect(x: 0, y: 0, width: W, height: H))
        guard let out = ciContext.createCGImage(ci, from: ci.extent) else { return nil }
        let img = NSImage(cgImage: out, size: NSSize(width: W, height: H))
        cache = (id, img)
        return img
    }
}

struct LockFullRoot: View {
    @ObservedObject var np: NowPlaying
    @ObservedObject var p: Prefs
    @ObservedObject var state: LockScreenState
    @ObservedObject var lyrics: LyricsStore = .shared
    /// Notch / menu-bar height of the lock screen; nil = read from the screen (set for test renders).
    var topInset: CGFloat? = nil
    @Environment(\.snapshot) private var snapshot
    @State private var dragFrac: Double? = nil
    @State private var playingShown = true

    private var shown: Bool { state.expanded && np.hasTrack }
    private var showLyrics: Bool { state.lyricsOn }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            // Clock just under the notch; the player (and lyrics) centered in the space left below it.
            let notch = topInset ?? (LockScreenController.lockScreen?.topInset ?? 24)
            // Small screens (13" Air with "larger text", 1024×665…) get a tighter layout.
            let compact = h < 760
            let clockTop = notch + (compact ? 24 : 44)   // well clear of the notch
            let clockH: CGFloat = compact ? 96 : 112
            let areaTop = clockTop + clockH + (compact ? 10 : 22)
            let areaH = max(300, h - areaTop - (compact ? 20 : 34))
            let controlsH: CGFloat = 262
            let side = max(170, min(areaH - controlsH, w * (showLyrics ? 0.28 : 0.40), 470))
            let lyricsW = min(w * 0.30, 460)
            let gap: CGFloat = 70
            let groupW = showLyrics ? side + gap + lyricsW : side
            let startX = (w - groupW) / 2
            let midY = areaTop + areaH / 2
            ZStack {
                if shown {
                    AlbumBackdrop(image: np.artwork, accent: np.artAccent ?? Color(white: 0.3))
                        .frame(width: w, height: h)
                        .position(x: w / 2, y: h / 2)
                        .transition(.opacity)
                    clock(compact: compact).frame(height: clockH, alignment: .top)
                        .position(x: w / 2, y: clockTop + clockH / 2).transition(.opacity)
                    player(side: side)
                        .frame(width: side)
                        .position(x: startX + side / 2, y: midY)
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                    if showLyrics {
                        ZStack {
                            if lyrics.lines.isEmpty {
                                Text(lyrics.status == "Recherche…" ? "Recherche des paroles…" : "Pas de paroles pour ce morceau")
                                    .font(.system(size: min(30, h * 0.028), weight: .bold))
                                    .foregroundColor(.white.opacity(0.4))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .transition(.opacity)
                            } else {
                                LyricsView(np: np, store: lyrics, fontSize: min(34, h * 0.032))
                                    .id(np.trackChanges)
                                    .transition(.opacity)
                            }
                        }
                        .animation(.easeInOut(duration: 0.4), value: lyrics.lines.isEmpty)
                        .frame(width: lyricsW, height: min(areaH, side + controlsH + 40))
                        .position(x: startX + side + gap + lyricsW / 2, y: midY)
                        .transition(.opacity)
                    }
                }
            }
            .frame(width: w, height: h)
            .animation(.spring(response: 0.6, dampingFraction: 0.88), value: showLyrics)
        }
        .animation(.spring(response: 0.55, dampingFraction: 0.86), value: shown)
        .environment(\.colorScheme, .dark)
        .onChange(of: np.hasTrack) { has in if !has { state.expanded = false } }
        .onChange(of: np.trackChanges) { _ in if !snapshot { np.refreshFavorite() } }
    }

    /// French, like the rest of the app (the Mac itself may be set to English).
    static let locale = Locale(identifier: "fr_FR")

    private func collapse() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) { state.expanded = false }
    }

    private func clock(compact: Bool) -> some View {
        TimelineView(.everyMinute) { ctx in
            VStack(spacing: 0) {
                Text(ctx.date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Self.locale)).capitalized)
                    .font(.system(size: compact ? 16 : 19, weight: .semibold))
                    .foregroundColor(.white.opacity(0.75))
                Text(ctx.date.formatted(.dateTime.hour().minute().locale(Self.locale)))
                    .font(.system(size: compact ? 60 : 72, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.92))
            }
            .shadow(color: .black.opacity(0.2), radius: 10)
        }
    }

    private func player(side: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: collapse) {
                Artwork(image: np.artwork, accent: np.artAccent ?? Color(white: 0.35))
                    .frame(width: side, height: side)
                    .clipShape(RoundedRectangle(cornerRadius: side * 0.06, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: side * 0.06, style: .continuous))
            }
            .buttonStyle(PressScale())
            .help("Réduire")
            .shadow(color: .black.opacity(0.35), radius: 30, y: 14)
            .scaleEffect(playingShown ? 1 : 0.86)
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: playingShown)
            .onAppear { playingShown = np.isPlaying }
            .onChange(of: np.isPlaying) { playing in
                if playing { playingShown = true; return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { if !np.isPlaying { playingShown = false } }
            }
            .padding(.bottom, 26)

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(np.title.isEmpty ? "—" : np.title)
                            .font(.system(size: 21, weight: .bold)).foregroundColor(.white).lineLimit(1)
                        if np.explicit { ExplicitBadge() }
                    }
                    Text(np.artist.isEmpty ? np.sourceName : np.artist)
                        .font(.system(size: 17, weight: .medium)).foregroundColor(.white.opacity(0.62)).lineLimit(1)
                }
                Spacer(minLength: 4)
                if np.sourceBundle == "com.apple.Music", let fav = np.favorited {
                    round(fav ? "heart.fill" : "heart", tint: fav ? Color(red: 1, green: 0.3, blue: 0.42) : .white) { np.toggleFavorite() }
                        .help(fav ? "Retirer des favoris" : "Ajouter aux favoris")
                }
            }
            .padding(.bottom, 16)

            scrubber.padding(.bottom, 20)

            HStack(spacing: 0) {
                Spacer()
                bigButton("backward.fill", 30) { np.previous() }
                Spacer()
                bigButton(np.isPlaying ? "pause.fill" : "play.fill", 42) { np.playPause() }
                Spacer()
                bigButton("forward.fill", 30) { np.next() }
                Spacer()
            }
            .padding(.bottom, 22)

            HStack {
                round(state.lyricsOn ? "quote.bubble.fill" : "quote.bubble", tint: .white, on: state.lyricsOn) {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) { state.lyricsOn.toggle() }
                }
                .help("Paroles")
                Spacer()
                round("chevron.down", tint: .white, action: collapse).help("Réduire")
                Spacer()
                if snapshot {
                    Image(systemName: "laptopcomputer").font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white.opacity(0.75)).frame(width: 36, height: 36)
                } else {
                    AirPlayButton().frame(width: 36, height: 36).help("Sortie audio")
                }
            }
        }
    }

    private var scrubber: some View {
        let frac = dragFrac ?? (np.duration > 0 ? min(1, np.position / np.duration) : 0)
        return VStack(spacing: 7) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.22))
                    Capsule().fill(Color.white.opacity(0.92))
                        .frame(width: max(7, geo.size.width * CGFloat(frac)))
                        .animation(dragFrac == nil ? .linear(duration: 1) : nil, value: frac)
                }
                .frame(height: dragFrac == nil ? 7 : 11)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        guard p.allowSeek, np.duration > 0 else { return }
                        dragFrac = min(1, max(0, Double(v.location.x / geo.size.width)))
                    }
                    .onEnded { _ in
                        if let f = dragFrac { np.seek(to: f * np.duration) }
                        dragFrac = nil
                    })
            }
            .frame(height: 16)
            HStack {
                Text(fmt(frac * np.duration))
                Spacer()
                Text("-" + fmt(max(0, np.duration - frac * np.duration)))
            }
            .font(.system(size: 12, weight: .semibold).monospacedDigit())
            .foregroundColor(.white.opacity(0.55))
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: dragFrac == nil)
    }

    private func bigButton(_ symbol: String, _ size: CGFloat, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: size + 26, height: size + 18)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
    }

    private func round(_ symbol: String, tint: Color, on: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(tint.opacity(on ? 1 : 0.85))
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.white.opacity(on ? 0.26 : 0.12)))
                .contentShape(Circle())
        }
        .buttonStyle(PressScale())
    }

    private func fmt(_ s: Double) -> String {
        guard s.isFinite else { return "0:00" }
        let t = Int(s.rounded())
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}

struct CardTime: ViewModifier {
    func body(content: Content) -> some View {
        content.font(.system(size: 13, weight: .semibold).monospacedDigit())
            .foregroundColor(.white.opacity(0.55))
    }
}

// MARK: - Lock-screen window

/// Private SkyLight "space" APIs, as used by Alcove and boring.notch (via Lakr233/SkyLightWindow, MIT).
/// A dedicated space at absolute level 400 ("notification center at screen lock") is drawn above
/// the lock screen (level 300), so windows moved into it stay visible while the Mac is locked.
enum LockSpace {
    private typealias MainConn = @convention(c) () -> Int32
    private typealias SpaceCreate = @convention(c) (Int32, Int32, Int32) -> Int32
    private typealias SetLevel = @convention(c) (Int32, Int32, Int32) -> Int32
    private typealias ShowSpaces = @convention(c) (Int32, CFArray) -> Int32
    private typealias AddWindows = @convention(c) (Int32, Int32, CFArray, Int32) -> Int32

    private static let lib = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/Versions/A/SkyLight", RTLD_NOW)
    private static func sym<T>(_ name: String, _ t: T.Type) -> T? {
        guard let lib = lib, let p = dlsym(lib, name) else { return nil }
        return unsafeBitCast(p, to: t)
    }
    private static var conn: Int32 = 0
    private static var space: Int32 = 0

    static func add(_ window: NSWindow) {
        guard let mainConn = sym("SLSMainConnectionID", MainConn.self),
              let create = sym("SLSSpaceCreate", SpaceCreate.self),
              let setLevel = sym("SLSSpaceSetAbsoluteLevel", SetLevel.self),
              let show = sym("SLSShowSpaces", ShowSpaces.self),
              let addWindows = sym("SLSSpaceAddWindowsAndRemoveFromSpaces", AddWindows.self) else { return }
        if space == 0 {
            conn = mainConn()
            space = create(conn, 1, 0)
            _ = setLevel(conn, space, 400)
            _ = show(conn, [space] as CFArray)
        }
        guard window.windowNumber > 0 else { return }
        _ = addWindows(conn, space, [window.windowNumber] as CFArray, 7)
    }

    /// Public CoreGraphics session info, used as a fallback lock detector.
    static var screenIsLocked: Bool {
        guard let d = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return (d["CGSSessionScreenIsLocked"] as? NSNumber)?.boolValue ?? false
    }
}

struct LockScreenRoot: View {
    @ObservedObject var np: NowPlaying
    @ObservedObject var p: Prefs
    @ObservedObject var state: LockScreenState

    var body: some View {
        ZStack {
            if state.visible && np.hasTrack {
                Group {
                    if p.lockLayout == "big" {
                        CompactLockCard(np: np, p: p, style: p.lockStyle, state: state)
                    } else {
                        GlassPlayerCard(np: np, p: p, width: p.lockWidth, style: p.lockStyle)
                    }
                }
                .scaleEffect(p.lockScale, anchor: .bottom)
                .opacity(state.expanded ? 0 : 1)
                .allowsHitTesting(!state.expanded)
                    .transition(.modifier(active: BlurFade(hidden: true), identity: BlurFade(hidden: false)))
            }
        }
        .animation(.easeOut(duration: 0.25), value: state.expanded)
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: state.visible && np.hasTrack)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, 24)
    }
}

final class LockScreenState: ObservableObject {
    @Published var visible = false
    /// Full-screen player (tap the artwork, like on iPhone).
    @Published var expanded = false { didSet { if expanded != oldValue { lyricsOn = false } } }
    /// Lyrics column of the full-screen player (the "Paroles" button).
    @Published var lyricsOn = false
}

final class LockScreenPanel: NSPanel {
    static let size = NSSize(width: 820, height: 320)

    init(content: NSView) {
        super.init(contentRect: NSRect(origin: .zero, size: Self.size),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        hasShadow = false
        backgroundColor = .clear
        isOpaque = false
        isMovable = false
        isReleasedWhenClosed = false
        canBecomeVisibleWithoutLogin = true
        animationBehavior = .none
        level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()) + 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        contentView = content
    }
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// Centered horizontally, its bottom just above the lock-screen user picture
    /// (≈ 27 % of the screen height from the bottom) + user offset (positive = higher).
    static func cardBottom(_ f: NSRect, offset: CGFloat) -> CGFloat { f.minY + f.height * 0.27 + offset }

    func place(on screen: NSScreen, offset: CGFloat, columnX: CGFloat, animate: Bool = false) {
        let f = screen.frame
        let r = NSRect(x: columnX - Self.size.width / 2, y: Self.cardBottom(f, offset: offset) - 24,
                       width: Self.size.width, height: Self.size.height)
        if frame != r { setFrame(r, display: true, animate: animate && isVisible) }
    }
}

/// Shows the card while the Mac is locked (and for previews), hides it otherwise.
final class LockScreenController {
    let np: NowPlaying
    let prefs: Prefs
    let state = LockScreenState()
    private var panel: LockScreenPanel!
    private var artPanel: LockScreenPanel!
    private var fullPanel: LockScreenPanel!
    private var locked = false
    private var previewWork: DispatchWorkItem?
    private var bag = Set<AnyCancellable>()
    private var lockTimer: Timer?

    init(np: NowPlaying, prefs: Prefs) {
        self.np = np; self.prefs = prefs
        let host = SafeAreaFreeHostingView(rootView: LockScreenRoot(np: np, p: prefs, state: state))
        host.frame = NSRect(origin: .zero, size: LockScreenPanel.size)
        host.autoresizingMask = [.width, .height]
        panel = LockScreenPanel(content: host)
        let artHost = SafeAreaFreeHostingView(rootView: LockArtRoot(np: np, p: prefs, state: state))
        artHost.autoresizingMask = [.width, .height]
        artPanel = LockScreenPanel(content: artHost)
        // Clickable artwork; clicks on the panel's fully transparent pixels still reach the lock screen.
        artPanel.ignoresMouseEvents = false
        let fullHost = SafeAreaFreeHostingView(rootView: LockFullRoot(np: np, p: prefs, state: state))
        fullHost.autoresizingMask = [.width, .height]
        fullPanel = LockScreenPanel(content: fullHost)

        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in
            self?.locked = true; self?.update()
        }
        dnc.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            self?.locked = false; self?.update()
        }
        // Debug/automation hook: `com.edgar.dynamicisland.previewLock` shows the card for 6 s.
        // object "full" also opens the full-screen player, "lyrics" opens it with the lyrics shown.
        dnc.addObserver(forName: .init("com.edgar.dynamicisland.previewLock"), object: nil, queue: .main) { [weak self] n in
            self?.preview()
            let o = n.object as? String
            if o == "full" || o == "lyrics" { self?.state.expanded = true }
            if o == "lyrics" { self?.state.lyricsOn = true }
            if o == "collapse" { self?.state.expanded = false }
        }
        // Fallback: poll the session lock state in case the notification is missed.
        lockTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let l = LockSpace.screenIsLocked
            if l != self.locked { self.locked = l; self.update() }
        }
        prefs.$lockWidget.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.update() } }.store(in: &bag)
        prefs.$lockOffset.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.reposition() } }.store(in: &bag)
        prefs.$lockLayout.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.update() } }.store(in: &bag)
        prefs.$lockScale.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.reposition() } }.store(in: &bag)
        prefs.$lockLyrics.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.reposition(animate: true) } }.store(in: &bag)
        state.$expanded.dropFirst().removeDuplicates().sink { [weak self] e in
            DispatchQueue.main.async { self?.setExpanded(e) }
        }.store(in: &bag)
        // Keep the display on while lyrics are on screen (re-evaluated on every relevant change).
        state.$expanded.combineLatest(state.$lyricsOn, LyricsStore.shared.$lines.map { !$0.isEmpty }, np.$isPlaying)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateKeepAwake() }
            .store(in: &bag)
        // Resolution change, display plugged/unplugged, lid closed: follow the new screen.
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in guard let self, self.state.visible else { return }; self.reposition() }
            .store(in: &bag)
        LyricsStore.shared.$lines.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.reposition(animate: true) } }.store(in: &bag)
    }

    /// The login window is shown on the primary display (the one with the menu bar).
    static var lockScreen: NSScreen? { NSScreen.screens.first ?? NSScreen.main }

    private func reposition(animate: Bool = false) {
        guard let screen = Self.lockScreen else { return }
        if state.expanded, fullPanel.frame != screen.frame { fullPanel.setFrame(screen.frame, display: true) }
        let f = screen.frame
        let big = prefs.lockLayout == "big"
        let colX = big ? f.minX + f.width * LockLayout.columnFraction(prefs) : f.midX
        panel.place(on: screen, offset: prefs.lockOffset, columnX: colX, animate: animate)
        guard big else { return }
        // Art area: from just above the card to just under the clock.
        let bottom = LockScreenPanel.cardBottom(f, offset: prefs.lockOffset) + LockLayout.cardHeight * prefs.lockScale + 22
        let top = f.maxY - f.height * 0.29
        let r = NSRect(x: f.minX, y: bottom, width: f.width, height: max(90, top - bottom))
        if artPanel.frame != r { artPanel.setFrame(r, display: true) }
    }

    private func setExpanded(_ e: Bool) {
        if e {
            guard state.visible, let screen = Self.lockScreen else { state.expanded = false; return }
            fullPanel.setFrame(screen.frame, display: true)
            fullPanel.orderFrontRegardless()
            LockSpace.add(fullPanel)
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                guard let self = self, !self.state.expanded else { return }
                self.fullPanel.orderOut(nil)
            }
        }
    }

    private var awakeAssertion: IOPMAssertionID = 0

    /// While the Mac is locked and the full-screen player shows lyrics with music playing, ask macOS
    /// not to turn the display off (the same request video players make). Released as soon as one
    /// of these stops being true, so the screen goes dark normally otherwise.
    private func updateKeepAwake() {
        let want = (locked || previewWork != nil) && state.visible && state.expanded && state.lyricsOn
            && !LyricsStore.shared.lines.isEmpty && np.isPlaying
        if want && awakeAssertion == 0 {
            var id: IOPMAssertionID = 0
            if IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                                           IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                           "Dynamic Island : paroles affichées sur l'écran verrouillé" as CFString,
                                           &id) == kIOReturnSuccess {
                awakeAssertion = id
            }
        } else if !want && awakeAssertion != 0 {
            IOPMAssertionRelease(awakeAssertion)
            awakeAssertion = 0
        }
    }

    private func update() {
        defer { updateKeepAwake() }
        let show = (locked && prefs.lockWidget) || previewWork != nil
        if show {
            reposition()
            panel.orderFrontRegardless()
            LockSpace.add(panel)
            if prefs.lockLayout == "big" {
                artPanel.orderFrontRegardless()
                LockSpace.add(artPanel)
            } else {
                artPanel.orderOut(nil)
            }
            state.visible = true
        } else if state.visible {
            state.expanded = false
            state.visible = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self = self, !self.state.visible else { return }
                self.panel.orderOut(nil)
                self.artPanel.orderOut(nil)
                self.fullPanel.orderOut(nil)
            }
        }
    }

    /// Show the card on the desktop for a few seconds, to tune it from Settings.
    func preview() {
        previewWork?.cancel()
        previewWork = DispatchWorkItem {}
        previewToken += 1
        update()
        endPreviewLater(previewToken)
    }
    private var previewToken = 0

    /// The desktop preview stays while the full-screen player is open, then hides a few seconds later.
    private func endPreviewLater(_ token: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
            guard let self = self, self.previewWork != nil, token == self.previewToken else { return }
            if self.state.expanded { self.endPreviewLater(token); return }
            self.previewWork = nil
            self.update()
        }
    }
}
