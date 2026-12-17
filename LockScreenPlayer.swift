import AppKit
import SwiftUI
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
            if #available(macOS 26.0, *) {
                content.glassEffect(.regular, in: shape)
            } else {
                content.background(VisualEffectBackground(material: .hudWindow, radius: radius))
                    .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
            }
        case "frosted":
            content.background(VisualEffectBackground(material: .hudWindow, radius: radius))
                .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
        default:
            content.background(shape.fill(Color.black.opacity(0.6)))
                .overlay(shape.strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
        }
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
                GlassPlayerCard(np: np, p: p, width: p.lockWidth, style: p.lockStyle)
                    .scaleEffect(p.lockScale, anchor: .bottom)
                    .transition(.modifier(active: BlurFade(hidden: true), identity: BlurFade(hidden: false)))
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: state.visible && np.hasTrack)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, 24)
    }
}

final class LockScreenState: ObservableObject {
    @Published var visible = false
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
    func place(on screen: NSScreen, offset: CGFloat) {
        let f = screen.frame
        let cardBottom = f.minY + f.height * 0.27 + offset
        setFrame(NSRect(x: f.midX - Self.size.width / 2, y: cardBottom - 24,
                        width: Self.size.width, height: Self.size.height), display: true)
    }
}

/// Shows the card while the Mac is locked (and for previews), hides it otherwise.
final class LockScreenController {
    let np: NowPlaying
    let prefs: Prefs
    let state = LockScreenState()
    private var panel: LockScreenPanel!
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

        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in
            self?.locked = true; self?.update()
        }
        dnc.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            self?.locked = false; self?.update()
        }
        // Debug/automation hook: `com.edgar.dynamicisland.previewLock` shows the card for 6 s.
        dnc.addObserver(forName: .init("com.edgar.dynamicisland.previewLock"), object: nil, queue: .main) { [weak self] _ in
            self?.preview()
        }
        // Fallback: poll the session lock state in case the notification is missed.
        lockTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let l = LockSpace.screenIsLocked
            if l != self.locked { self.locked = l; self.update() }
        }
        prefs.$lockWidget.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.update() } }.store(in: &bag)
        prefs.$lockOffset.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.reposition() } }.store(in: &bag)
    }

    private func reposition() {
        guard let screen = NSScreen.screens.first ?? NSScreen.main else { return }
        panel.place(on: screen, offset: prefs.lockOffset)
    }

    private func update() {
        let show = (locked && prefs.lockWidget) || previewWork != nil
        if show {
            reposition()
            panel.orderFrontRegardless()
            LockSpace.add(panel)
            state.visible = true
        } else if state.visible {
            state.visible = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self = self, !self.state.visible else { return }
                self.panel.orderOut(nil)
            }
        }
    }

    /// Show the card on the desktop for a few seconds, to tune it from Settings.
    func preview() {
        previewWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.previewWork = nil; self?.update() }
        previewWork = w
        update()
        DispatchQueue.main.asyncAfter(deadline: .now() + 6, execute: w)
    }
}
