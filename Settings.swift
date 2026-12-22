import AppKit
import SwiftUI
import ServiceManagement
import UniformTypeIdentifiers

// MARK: - Settings window (glass sidebar on a deep-blue background, live preview of the island)

enum SettingsPage: String, CaseIterable, Identifiable {
    case general, themes, behavior, size, style, player, equalizer, animation
    case music, lock, hud, battery, shelf, clipboard, privacy, airpods, discretion
    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "Général"
        case .themes: return "Thèmes et sauvegarde"
        case .behavior: return "Comportement"
        case .size: return "Taille et forme"
        case .style: return "Couleurs et style"
        case .player: return "Lecteur"
        case .equalizer: return "Égaliseur"
        case .animation: return "Animations"
        case .music: return "Musique"
        case .lock: return "Écran verrouillé"
        case .hud: return "Son et luminosité"
        case .battery: return "Batterie"
        case .shelf: return "Étagère"
        case .clipboard: return "Presse-papiers"
        case .privacy: return "Micro et caméra"
        case .airpods: return "AirPods"
        case .discretion: return "Discrétion"
        }
    }
    var symbol: String {
        switch self {
        case .general: return "gearshape.fill"
        case .themes: return "paintpalette.fill"
        case .behavior: return "cursorarrow.click.2"
        case .size: return "rectangle.roundedtop.fill"
        case .style: return "paintbrush.fill"
        case .player: return "play.rectangle.fill"
        case .equalizer: return "slider.vertical.3"
        case .animation: return "wand.and.stars"
        case .music: return "play.fill"
        case .lock: return "lock.fill"
        case .hud: return "sun.max.fill"
        case .battery: return "bolt.fill"
        case .shelf: return "tray.full.fill"
        case .clipboard: return "doc.on.clipboard.fill"
        case .privacy: return "mic.fill"
        case .airpods: return "airpods"
        case .discretion: return "eye.slash.fill"
        }
    }
    /// Extra words the search field matches.
    var keywords: String {
        switch self {
        case .general: return "démarrage menu écran réinitialiser"
        case .themes: return "thème export import sauvegarde json néon minimal"
        case .behavior: return "survol clic délai vibration haptique onglet"
        case .size: return "largeur hauteur arrondi notch"
        case .style: return "couleur accent contour ombre fond"
        case .player: return "pochette titre artiste boutons disposition"
        case .equalizer: return "barres sub low mid pres air fréquence"
        case .animation: return "ressort rebond flou vitesse"
        case .music: return "source spotify music apple paroles lyrics"
        case .lock: return "verrouillage paroles pochette verre glass"
        case .hud: return "volume luminosité touches"
        case .battery: return "recharge chargeur faible"
        case .shelf: return "fichiers airdrop glisser"
        case .clipboard: return "copier historique"
        case .privacy: return "micro caméra point orange vert"
        case .airpods: return "écouteurs bluetooth batterie"
        case .discretion: return "plein écran capture partage"
        }
    }
    /// Pages whose settings change the look: they show the live preview on top.
    var showsPreview: Bool { [.themes, .size, .style, .player, .equalizer, .animation].contains(self) }

    static let groups: [(String, [SettingsPage])] = [
        ("", [.general]),
        ("Activités", [.music, .player, .equalizer, .hud, .battery, .airpods, .privacy]),
        ("Notch", [.style, .size, .animation, .behavior]),
        ("Outils", [.shelf, .clipboard]),
        ("Verrouillage", [.lock, .discretion]),
        ("App", [.themes]),
    ]
}

/// Deep navy → electric blue, with a soft glow: the backdrop of the whole window.
struct SettingsBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.14), Color(red: 0.09, green: 0.13, blue: 0.36),
                                    Color(red: 0.16, green: 0.27, blue: 0.78)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [Color(red: 0.35, green: 0.45, blue: 1).opacity(0.45), .clear],
                           center: .bottomTrailing, startRadius: 20, endRadius: 520)
            RadialGradient(colors: [Color(red: 0.45, green: 0.2, blue: 0.9).opacity(0.18), .clear],
                           center: .topTrailing, startRadius: 10, endRadius: 420)
        }
        .ignoresSafeArea()
    }
}

struct SettingsView: View {
    @ObservedObject var p: Prefs
    @ObservedObject var np: NowPlaying
    let model: IslandModel
    var lockPreview: () -> Void = {}
    var initialPage: SettingsPage = .general
    @State private var page: SettingsPage = .general
    @State private var search = ""

    private var filteredGroups: [(String, [SettingsPage])] {
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return SettingsPage.groups }
        return SettingsPage.groups.compactMap { g in
            let pages = g.1.filter { ($0.title + " " + $0.keywords).lowercased().contains(q) }
            return pages.isEmpty ? nil : (g.0, pages)
        }
    }

    var body: some View {
        ZStack {
            backdrop
            HStack(spacing: 0) {
                sidebar
                detail
            }
        }
        .environment(\.colorScheme, .dark)
        .frame(minWidth: 900, minHeight: 640)
        .onAppear { page = initialPage }
        .ignoresSafeArea()
    }

    @Environment(\.snapshot) private var snapshot

    /// Glass: the desktop shows through, blurred (like macOS's own settings). Blue: the deep-blue gradient.
    @ViewBuilder private var backdrop: some View {
        if snapshot {
            ZStack {
                LinearGradient(colors: [Color(red: 0.2, green: 0.22, blue: 0.45), Color(red: 0.42, green: 0.25, blue: 0.5),
                                        Color(red: 0.75, green: 0.42, blue: 0.45)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Color.black.opacity(0.45)
            }
            .ignoresSafeArea()
        } else if p.settingsStyle == "blue" {
            SettingsBackdrop()
        } else {
            // Dark smoked glass: the desktop shows through blurred, but text stays readable even
            // over a white window behind (the plain material alone turns light grey there).
            ZStack {
                VisualEffectBackground(material: .hudWindow, radius: 0)
                LinearGradient(colors: [Color.black.opacity(p.settingsGlassDim + 0.08), Color.black.opacity(p.settingsGlassDim - 0.06)],
                               startPoint: .top, endPoint: .bottom)
                LinearGradient(colors: [Color(red: 0.25, green: 0.35, blue: 1).opacity(0.10), .clear],
                               startPoint: .bottomTrailing, endPoint: .topLeading)
            }
            .ignoresSafeArea()
        }
    }

    @ViewBuilder private var sidebarBackground: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        if p.settingsStyle == "blue" {
            shape.fill(Color.black.opacity(0.28)).overlay(shape.strokeBorder(Color.white.opacity(0.07)))
        } else {
            shape.fill(Color.black.opacity(0.22))
                .overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.07), .white.opacity(0.02)],
                                                   startPoint: .top, endPoint: .bottom)))
                .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.3), .white.opacity(0.06)],
                                                           startPoint: .top, endPoint: .bottom)))
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 10) {
            Color.clear.frame(height: 40)   // room for the red/yellow/green buttons
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Rechercher", text: $search).textFieldStyle(.plain)
                if !search.isEmpty {
                    Button { search = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                        .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 11).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(0.08)))
            .padding(.horizontal, 12)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(filteredGroups, id: \.0) { group in
                        if !group.0.isEmpty {
                            Text(group.0)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white.opacity(0.45))
                                .padding(.leading, 14).padding(.top, 12).padding(.bottom, 3)
                        }
                        ForEach(group.1) { pg in row(pg) }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 14)
            }
            UpdateBanner()
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: Updater.shared.available)
        .frame(width: 228)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(sidebarBackground)
        // Keep the list inside the rounded panel (it used to scroll past its bottom edge).
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 12, y: 4)
        .padding(.vertical, 8).padding(.leading, 8)
    }

    private func row(_ pg: SettingsPage) -> some View {
        let selected = page == pg
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) { page = pg }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: pg.symbol)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.white.opacity(selected ? 0.22 : 0.1)))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.12)))
                Text(pg.title)
                    .font(.system(size: 13, weight: selected ? .semibold : .regular))
                    .foregroundColor(.white.opacity(selected ? 1 : 0.85))
                Spacer()
            }
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(selected ? 0.13 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var detail: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: page.symbol).font(.system(size: 20, weight: .semibold))
                Text(page.title).font(.system(size: 24, weight: .bold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 28).padding(.top, 38).padding(.bottom, 6)
            if page.showsPreview {
                IslandPreviewBox(np: np, p: p, metrics: model.metrics)
            }
            SettingsPageView(page: page, p: p, np: np, model: model, lockPreview: lockPreview)
                .id(page)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

// MARK: - Small custom controls

/// Choose which app's music shows: Auto / Spotify / Music, as big tiles with the real app icons.
struct SourcePicker: View {
    @Binding var selection: String
    private let items: [(id: String, name: String, bundle: String?, symbol: String)] = [
        ("auto", "Auto", nil, "person.2.wave.2.fill"),
        ("spotify", "Spotify", "com.spotify.client", "music.note"),
        ("music", "Musique", "com.apple.Music", "music.note"),
    ]

    var body: some View {
        HStack(spacing: 10) {
            ForEach(items, id: \.id) { it in
                let on = selection == it.id
                Button { withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { selection = it.id } } label: {
                    VStack(spacing: 8) {
                        Text(it.name).font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(on ? 1 : 0.7))
                        icon(it).frame(width: 40, height: 40)
                        Circle().fill(Color.white.opacity(on ? 0.9 : 0)).frame(width: 5, height: 5)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(on ? 0.12 : 0.03)))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(on ? 0.35 : 0.06), lineWidth: on ? 1.5 : 1))
                    .scaleEffect(on ? 1 : 0.97)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.black.opacity(0.45)))
    }

    @ViewBuilder private func icon(_ it: (id: String, name: String, bundle: String?, symbol: String)) -> some View {
        if let b = it.bundle, let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: b) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().scaledToFit()
        } else {
            Image(systemName: it.symbol).font(.system(size: 24, weight: .semibold)).foregroundColor(.white)
        }
    }
}

/// 5-point curve (SUB, LOW, MID, PRES, AIR) you drag with the mouse. It sets how strongly each
/// part of the sound moves the equalizer bars — it does not change the sound itself.
struct EQCurveEditor: View {
    @ObservedObject var p: Prefs
    @State private var dragging: Int? = nil
    private let labels = ["SUB", "LOW", "MID", "PRES", "AIR"]
    private let keys: [ReferenceWritableKeyPath<Prefs, Double>] = [\.eqSub, \.eqLow, \.eqMid, \.eqPres, \.eqAir]
    private let range = 0.25...2.0

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height - 22
            let xs = (0..<5).map { 22 + CGFloat($0) * (w - 44) / 4 }
            let ys = keys.map { y(p[keyPath: $0], h) }
            let pts = zip(xs, ys).map { CGPoint(x: $0, y: $1) }
            ZStack(alignment: .topLeading) {
                ForEach(0..<5, id: \.self) { i in
                    Path { $0.move(to: CGPoint(x: xs[i], y: 6)); $0.addLine(to: CGPoint(x: xs[i], y: h)) }
                        .stroke(Color.white.opacity(0.13), style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
                }
                Path { $0.move(to: CGPoint(x: 8, y: y(1, h))); $0.addLine(to: CGPoint(x: w - 8, y: y(1, h))) }
                    .stroke(Color.white.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                Self.smooth(pts, extendTo: w).applying(.identity)
                    .stroke(LinearGradient(colors: [Color(red: 0.2, green: 0.6, blue: 1), Color(red: 0.4, green: 1, blue: 0.75)],
                                           startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .shadow(color: Color(red: 0.3, green: 0.9, blue: 1).opacity(0.7), radius: 8)
                ForEach(0..<5, id: \.self) { i in
                    ZStack {
                        Circle().fill(Color(red: 0.55, green: 1, blue: 0.7)).frame(width: 15, height: 15)
                        Circle().strokeBorder(Color.white.opacity(0.85), lineWidth: 2).frame(width: 15, height: 15)
                    }
                    .shadow(color: Color(red: 0.4, green: 1, blue: 0.7).opacity(0.8), radius: dragging == i ? 10 : 5)
                    .scaleEffect(dragging == i ? 1.3 : 1)
                    .position(pts[i])
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            dragging = i
                            p[keyPath: keys[i]] = value(at: v.location.y, h)
                        }
                        .onEnded { _ in withAnimation(.spring(response: 0.3)) { dragging = nil } })
                    if dragging == i {
                        Text(db(p[keyPath: keys[i]]))
                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Capsule().fill(Color.black.opacity(0.6)))
                            .position(x: pts[i].x, y: max(10, pts[i].y - 22))
                    }
                    Text(labels[i])
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.55))
                        .position(x: xs[i], y: h + 14)
                }
            }
            .animation(.spring(response: 0.25, dampingFraction: 0.85), value: dragging)
        }
        .frame(height: 210)
    }

    private func y(_ g: Double, _ h: CGFloat) -> CGFloat {
        let u = (log2(g) - log2(range.lowerBound)) / (log2(range.upperBound) - log2(range.lowerBound))
        return 14 + (1 - CGFloat(u)) * (h - 28)
    }
    private func value(at y: CGFloat, _ h: CGFloat) -> Double {
        let u = 1 - Double(min(max((y - 14) / (h - 28), 0), 1))
        let g = pow(2, log2(range.lowerBound) + u * (log2(range.upperBound) - log2(range.lowerBound)))
        return abs(g - 1) < 0.06 ? 1 : (g * 100).rounded() / 100
    }
    private func db(_ g: Double) -> String { String(format: "%+.0f dB", 20 * log10(g)) }

    /// Smooth curve through the points (Catmull-Rom), extended flat to both edges.
    static func smooth(_ p: [CGPoint], extendTo w: CGFloat) -> Path {
        var path = Path()
        guard p.count > 1 else { return path }
        let all = [CGPoint(x: 8, y: p[0].y)] + p + [CGPoint(x: w - 8, y: p[p.count - 1].y)]
        path.move(to: all[0])
        for i in 0..<(all.count - 1) {
            let p0 = all[max(0, i - 1)], p1 = all[i], p2 = all[i + 1], p3 = all[min(all.count - 1, i + 2)]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: c1, control2: c2)
        }
        return path
    }
}

// MARK: - Live preview (the real island view, driven by its own model)

struct IslandPreviewBox: View {
    @ObservedObject var np: NowPlaying
    @ObservedObject var p: Prefs
    @StateObject private var model: IslandModel
    @State private var state = "open"

    init(np: NowPlaying, p: Prefs, metrics: NotchMetrics) {
        self.np = np
        self.p = p
        let m = IslandModel(np: np, prefs: p)
        m.metrics = metrics
        _model = StateObject(wrappedValue: m)
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .top) {
                LinearGradient(colors: [Color(red: 0.16, green: 0.2, blue: 0.42), Color(red: 0.45, green: 0.22, blue: 0.5),
                                        Color(red: 0.85, green: 0.45, blue: 0.4)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Rectangle().fill(Color.black.opacity(0.25)).frame(height: model.notchHeight)   // menu bar
                IslandView(np: np, model: model, p: p)
                    .frame(width: 660, height: 250)
                    .scaleEffect(min(1, 600 / max(1, model.geometry.totalWidth + 40)), anchor: .top)
                    .allowsHitTesting(state == "open")
            }
            .frame(height: 230, alignment: .top)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.1)))

            HStack {
                Picker("", selection: $state) {
                    Text("Au repos").tag("closed")
                    Text("Ouverte").tag("open")
                    Text("Volume").tag("hud")
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 280)
                Spacer()
                if !np.hasTrack {
                    Text("Lance une musique pour voir la pochette").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .onAppear { apply() }
        .onChange(of: state) { _ in apply() }
    }

    private func apply() {
        withAnimation(p.spring) {
            model.expanded = state == "open"
            if state == "hud" { SystemHUD.shared.show(.volume, level: Double(SystemVolume.get() ?? 0.5), muted: false) }
        }
    }
}

// MARK: - Pages

/// Own tiny view: the meter publishes up to 30 times a second, and observing it from the whole
/// page made every settings page redraw constantly (≈40 % CPU while the window was open).
struct MeterStatusRow: View {
    @ObservedObject private var meter = AudioMeter.shared
    var body: some View { LabeledContent("État", value: meter.status) }
}

struct SettingsPageView: View {
    let page: SettingsPage
    @ObservedObject var p: Prefs
    @ObservedObject var np: NowPlaying
    let model: IslandModel
    var lockPreview: () -> Void
    @ObservedObject var hud = SystemHUD.shared
    @ObservedObject var shelf = ShelfStore.shared
    @ObservedObject var clip = ClipboardHistory.shared
    @ObservedObject var pods = AirPodsMonitor.shared
    @ObservedObject var battery = BatteryMonitor.shared
    @ObservedObject var lyrics = LyricsStore.shared
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var confirmReset = false
    @State private var importMessage: String? = nil

    private let seconds: (Double) -> String = { String(format: "%.2f s", $0) }
    private let pts: (Double) -> String = { String(format: "%.0f pt", $0) }
    private let percent: (Double) -> String = { String(format: "%.0f %%", $0 * 100) }

    var body: some View {
        Form {
            switch page {
            case .general: general
            case .themes: themes
            case .behavior: behavior
            case .size: size
            case .style: style
            case .player: player
            case .equalizer: equalizer
            case .animation: animation
            case .music: music
            case .lock: lock
            case .hud: hudPage
            case .battery: batteryPage
            case .shelf: shelfPage
            case .clipboard: clipboardPage
            case .privacy: privacyPage
            case .airpods: airpodsPage
            case .discretion: discretion
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }

    private func resetButton(_ keys: [String]) -> some View {
        Section {
            HStack {
                Spacer()
                Button("Réinitialiser cette page") { withAnimation(p.spring) { p.reset(keys) } }
            }
        }
    }

    private func colorBinding(_ kp: ReferenceWritableKeyPath<Prefs, String>) -> Binding<Color> {
        Binding(get: { Color(hex: p[keyPath: kp]) }, set: { p[keyPath: kp] = $0.hexString })
    }

    // MARK: Général

    @ViewBuilder private var general: some View {
        Section {
            HStack(spacing: 14) {
                Text(initials)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(LinearGradient(colors: [Color(red: 0.35, green: 0.5, blue: 1), Color(red: 0.6, green: 0.3, blue: 0.95)],
                                                             startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.3), lineWidth: 2))
                VStack(alignment: .leading, spacing: 2) {
                    Text(NSFullUserName()).font(.system(size: 16, weight: .semibold))
                    Text("Dynamic Island · fait maison").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.vertical, 4)
        }
        UpdateSection()
        Section {
            Toggle("Ouvrir au démarrage du Mac", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { on in
                    do {
                        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch { NSLog("Login item: \(error)") }
                    let real = SMAppService.mainApp.status == .enabled
                    if real != launchAtLogin { launchAtLogin = real }
                }
            Toggle("Icône dans la barre des menus", isOn: $p.showMenuBarIcon)
            Picker("Fond des réglages", selection: $p.settingsStyle) {
                Text("Verre (transparent)").tag("glass")
                Text("Bleu").tag("blue")
            }
            .pickerStyle(.segmented)
            if p.settingsStyle == "glass" {
                SliderRow(title: "Opacité du verre", value: $p.settingsGlassDim, range: 0.15...0.8, step: 0.05,
                          format: { String(format: "%.0f %%", $0 * 100) })
            }
            if !p.showMenuBarIcon {
                Text("Pour rouvrir ces réglages : clic droit sur l'île → Réglages…, ou relance l'app.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        Section("Affichage") {
            Picker("Écran", selection: $p.screenChoice) {
                Text("Écran avec notch").tag("notch")
                Text("Écran principal").tag("main")
            }
            Toggle("Masquer l'île quand rien ne joue", isOn: $p.hideWhenIdle)
            Button("Montrer l'île ouverte 4 s") { model.preview() }
        }
        Section {
            HStack {
                Spacer()
                Button("Tout réinitialiser…", role: .destructive) { confirmReset = true }
            }
        }
        .confirmationDialog("Remettre tous les réglages par défaut ?", isPresented: $confirmReset) {
            Button("Tout réinitialiser", role: .destructive) { withAnimation(p.spring) { p.resetAll() } }
        }
    }

    private var initials: String {
        let parts = NSFullUserName().split(separator: " ").prefix(2)
        let s = parts.compactMap { $0.first }.map(String.init).joined()
        return s.isEmpty ? "🙂" : s.uppercased()
    }

    // MARK: Thèmes

    @ViewBuilder private var themes: some View {
        Section("Thèmes") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(Prefs.themes, id: \.id) { th in
                    Button { withAnimation(p.spring) { p.applyTheme(th.id) } } label: {
                        VStack(spacing: 6) {
                            Image(systemName: th.symbol).font(.system(size: 18, weight: .semibold))
                            Text(th.name).font(.system(size: 12, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 62)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.06)))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("Un thème change seulement l'apparence (taille, couleurs, lecteur, égaliseur, animation). Tu peux ensuite tout retoucher.")
                .font(.caption).foregroundStyle(.secondary)
        }
        Section("Sauvegarde") {
            HStack {
                Button("Exporter mes réglages…") { exportSettings() }
                Button("Importer des réglages…") { importSettings() }
                Spacer()
            }
            if let m = importMessage { Text(m).font(.caption).foregroundStyle(.secondary) }
            Text("Un fichier .json que tu peux garder ou partager.").font(.caption).foregroundStyle(.secondary)
        }
    }

    private func exportSettings() {
        guard let data = p.exportData() else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Dynamic Island - réglages.json"
        panel.allowedContentTypes = [.json]
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            do { try data.write(to: url); importMessage = "Réglages exportés ✓" }
            catch { importMessage = "Impossible d'enregistrer le fichier." }
        }
    }

    private func importSettings() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url, let data = try? Data(contentsOf: url) {
            let n = withAnimation(p.spring) { p.importData(data) }
            importMessage = n > 0 ? "\(n) réglages importés ✓" : "Ce fichier ne contient pas de réglages valides."
        }
    }

    // MARK: Comportement

    @ViewBuilder private var behavior: some View {
        Section("Ouverture") {
            Picker("Ouvrir l'île", selection: $p.openMode) {
                Text("Au survol").tag("hover")
                Text("Au clic").tag("click")
            }
            .pickerStyle(.segmented)
            if p.openMode == "hover" {
                SliderRow(title: "Délai avant ouverture", value: $p.openDelay, range: 0...1, step: 0.05, format: seconds)
            }
            SliderRow(title: "Délai avant fermeture", value: $p.closeDelay, range: 0...2, step: 0.05, format: seconds)
            Toggle("Vibration du trackpad à l'ouverture", isOn: $p.haptics)
        }
        Section("Onglet à l'ouverture") {
            Picker("Ouvrir sur", selection: $p.defaultTab) {
                Text("Musique").tag("music")
                if p.shelfEnabled { Text("Étagère").tag("shelf") }
                if p.clipboardEnabled { Text("Presse-papiers").tag("clipboard") }
                Text("Minuteur").tag("timer")
                Text("Le dernier utilisé").tag("last")
            }
        }
        Section("Changement de morceau") {
            Toggle("Montrer le morceau quand il change", isOn: $p.peekOnChange)
            if p.peekOnChange {
                SliderRow(title: "Durée d'affichage", value: $p.peekDuration, range: 1...8, step: 0.5,
                          format: { String(format: "%.1f s", $0) })
            }
            Toggle("Rester visible quand la musique est en pause", isOn: $p.showWhenPaused)
        }
        resetButton(["openMode", "openDelay", "closeDelay", "haptics", "defaultTab", "peekOnChange", "peekDuration", "showWhenPaused"])
    }

    // MARK: Taille et forme

    /// "185 × 32 pt · écran 1512 × 982", measured on the island's screen (works on every notched Mac).
    private var detectedNotch: String {
        let m = model.metrics
        let scr = NotchMetrics.targetScreen(p).map { " · écran \(Int($0.frame.width)) × \(Int($0.frame.height))" } ?? ""
        return m.hasNotch ? "\(Int(m.width)) × \(Int(m.height)) pt\(scr)" : "aucune (île en pilule)\(scr)"
    }

    @ViewBuilder private var size: some View {
        Section("Au repos") {
            LabeledContent("Notch détectée", value: detectedNotch)
            SliderRow(title: "Ajuster la largeur du notch", value: $p.notchWidthOffset, range: -30...60,
                      format: { String(format: "%+.0f pt", $0) })
            SliderRow(title: "Ajuster la hauteur du notch", value: $p.notchHeightOffset, range: -6...12,
                      format: { String(format: "%+.0f pt", $0) })
            SliderRow(title: "Largeur ajoutée pendant la lecture", value: $p.liveExtraWidth, range: 40...220)
            SliderRow(title: "Arrondi du bas", value: $p.closedRadius, range: 4...20)
        }
        Section("Ouverte") {
            SliderRow(title: "Largeur", value: $p.expandedWidth, range: 340...640)
            SliderRow(title: "Hauteur", value: $p.expandedHeight, range: 120...230)
            SliderRow(title: "Arrondi des coins", value: $p.cornerRadius, range: 14...56)
        }
        resetButton(["notchWidthOffset", "notchHeightOffset", "liveExtraWidth", "closedRadius",
                     "expandedWidth", "expandedHeight", "cornerRadius"])
    }

    // MARK: Couleurs et style

    @ViewBuilder private var style: some View {
        Section("Fond") {
            ColorPicker("Couleur de l'île", selection: colorBinding(\.islandColor), supportsOpacity: false)
            Text("Le noir pur se fond avec le notch : une autre couleur le laisse voir.")
                .font(.caption).foregroundStyle(.secondary)
        }
        Section("Couleur d'accent") {
            Picker("Accent", selection: $p.accentMode) {
                Text("Selon la pochette").tag("artwork")
                Text("Personnalisée").tag("custom")
            }
            .pickerStyle(.segmented)
            if p.accentMode == "custom" {
                ColorPicker("Couleur", selection: colorBinding(\.customAccent), supportsOpacity: false)
            }
        }
        Section("Contour") {
            Toggle("Contour quand l'île est ouverte", isOn: $p.outline)
            if p.outline {
                ColorPicker("Couleur du contour", selection: colorBinding(\.outlineColor), supportsOpacity: false)
                SliderRow(title: "Épaisseur", value: $p.outlineWidth, range: 0.5...4, step: 0.5,
                          format: { String(format: "%.1f pt", $0) })
                SliderRow(title: "Intensité", value: $p.outlineOpacity, range: 0.05...1, step: 0.01, format: percent)
            }
        }
        Section("Ombre") {
            Toggle("Ombre portée", isOn: $p.shadow)
            if p.shadow {
                SliderRow(title: "Taille", value: $p.shadowRadius, range: 4...40)
                SliderRow(title: "Intensité", value: $p.shadowOpacity, range: 0.1...1, step: 0.01, format: percent)
            }
        }
        resetButton(["islandColor", "accentMode", "customAccent", "outline", "outlineColor", "outlineWidth",
                     "outlineOpacity", "shadow", "shadowRadius", "shadowOpacity"])
    }

    // MARK: Lecteur

    @ViewBuilder private var player: some View {
        Section("Île au repos pendant la lecture") {
            Picker("Disposition", selection: $p.compactLayout) {
                Text("Pochette à gauche, égaliseur à droite").tag("artLeft")
                Text("Égaliseur à gauche, pochette à droite").tag("artRight")
                Text("Pochette seule").tag("artOnly")
                Text("Égaliseur seul").tag("eqOnly")
            }
            SliderRow(title: "Arrondi de la mini-pochette", value: $p.compactArtworkCorner, range: 0...14)
        }
        Section("Île ouverte") {
            SliderRow(title: "Taille de la pochette", value: $p.artworkSize, range: 36...90)
            SliderRow(title: "Arrondi de la pochette", value: $p.artworkCorner, range: 0...30)
            SliderRow(title: "Taille du titre", value: $p.titleSize, range: 11...20, step: 0.5,
                      format: { String(format: "%.1f pt", $0) })
            SliderRow(title: "Taille de l'artiste", value: $p.artistSize, range: 10...17, step: 0.5,
                      format: { String(format: "%.1f pt", $0) })
            SliderRow(title: "Taille des boutons", value: $p.controlsScale, range: 0.7...1.5, step: 0.05, format: percent)
            Toggle("Icône de l'app sur la pochette", isOn: $p.showSourceIcon)
            Toggle("Afficher les temps (écoulé / restant)", isOn: $p.showTimes)
            Toggle("Glisser la barre de progression pour avancer", isOn: $p.allowSeek)
        }
        resetButton(["compactLayout", "compactArtworkCorner", "artworkSize", "artworkCorner", "titleSize",
                     "artistSize", "controlsScale", "showSourceIcon", "showTimes", "allowSeek"])
    }

    // MARK: Égaliseur

    @ViewBuilder private var equalizer: some View {
        Section("Mouvement") {
            Picker("Égaliseur", selection: $p.eqStyle) {
                Text("Suit le son (comme Apple)").tag("audio")
                Text("Animation simple").tag("bars")
                Text("Masqué").tag("none")
            }
            if p.eqStyle == "audio" { MeterStatusRow() }
        }
        if p.eqStyle != "none" {
            Section("Forme") {
                SliderRow(title: "Nombre de barres", value: $p.eqBarCount, range: 2...6, step: 1,
                          format: { String(format: "%.0f", $0) })
                SliderRow(title: "Épaisseur des barres", value: $p.eqBarWidth, range: 2...5, step: 0.5,
                          format: { String(format: "%.1f pt", $0) })
            }
            if p.eqStyle == "audio" {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Réglage par fréquence").font(.system(size: 13, weight: .semibold))
                            Spacer()
                            Button("Remettre à plat") {
                                withAnimation(.spring(response: 0.4)) { p.reset(["eqSub", "eqLow", "eqMid", "eqPres", "eqAir"]) }
                            }
                            .controlSize(.small)
                        }
                        EQCurveEditor(p: p)
                        Text("Glisse les points : plus haut = cette partie du son fait plus bouger les barres. Ça ne change pas le son.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            Section("Couleur") {
                Picker("Couleur", selection: $p.eqColorMode) {
                    Text("Accent").tag("accent")
                    Text("Blanc").tag("white")
                    Text("Personnalisée").tag("custom")
                }
                .pickerStyle(.segmented)
                if p.eqColorMode == "custom" {
                    ColorPicker("Couleur des barres", selection: colorBinding(\.eqCustomColor), supportsOpacity: false)
                }
            }
        }
        resetButton(["eqStyle", "eqSub", "eqLow", "eqMid", "eqPres", "eqAir", "eqBarCount", "eqBarWidth", "eqColorMode", "eqCustomColor"])
    }

    // MARK: Animations

    @ViewBuilder private var animation: some View {
        Section("Ressort") {
            SliderRow(title: "Durée", value: $p.springResponse, range: 0.2...0.9, step: 0.01, format: seconds)
            SliderRow(title: "Amortissement (bas = plus de rebond)", value: $p.springDamping, range: 0.45...1, step: 0.01,
                      format: { String(format: "%.2f", $0) })
            HStack {
                Text("Préréglages")
                Spacer()
                Button("Doux") { p.springResponse = 0.55; p.springDamping = 0.95 }
                Button("Apple") { p.springResponse = 0.42; p.springDamping = 0.80 }
                Button("Rebond") { p.springResponse = 0.45; p.springDamping = 0.58 }
                Button("Rapide") { p.springResponse = 0.26; p.springDamping = 0.85 }
            }
        }
        Section {
            Toggle("Transitions floues du contenu", isOn: $p.blurTransitions)
        }
        resetButton(["springResponse", "springDamping", "blurTransitions"])
    }

    // MARK: Musique

    @ViewBuilder private var music: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Text("Source").font(.system(size: 13, weight: .semibold))
                SourcePicker(selection: $p.appFilter)
                Text("« Auto » montre l'app qui joue de la musique. Choisis Spotify ou Musique pour n'afficher que celle-là.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        Section("En cours") {
            if np.hasTrack {
                LabeledContent("Morceau", value: "\(np.title) — \(np.artist)")
                LabeledContent("App", value: np.sourceName)
            } else {
                LabeledContent("Morceau", value: "Rien")
            }
        }
        Section("Paroles") {
            Toggle("Paroles synchronisées (lecteur agrandi)", isOn: $p.lockLyrics)
            if p.lockLyrics {
                LabeledContent("Morceau actuel", value: lyrics.status)
            }
            Text("Les paroles viennent de lrclib.net (base gratuite). Seuls le titre, l'artiste, l'album et la durée du morceau y sont envoyés.")
                .font(.caption).foregroundStyle(.secondary)
        }
        Section("Avancé") {
            Picker("Lire la musique avec", selection: $p.source) {
                Text("Toutes les apps (recommandé)").tag("auto")
                Text("AppleScript (Music et Spotify)").tag("applescript")
            }
            LabeledContent("Méthode active", value: np.backend)
        }
    }

    // MARK: Écran verrouillé

    @ViewBuilder private var lock: some View {
        Section {
            Toggle("Afficher le lecteur sur l'écran verrouillé", isOn: $p.lockWidget)
            Text("Apparaît quand tu verrouilles le Mac et qu'une musique joue.")
                .font(.caption).foregroundStyle(.secondary)
        }
        Section("Disposition") {
            Picker("Disposition", selection: $p.lockLayout) {
                Text("Grande pochette + paroles").tag("big")
                Text("Carte large").tag("card")
            }
            .pickerStyle(.segmented)
            if p.lockLayout == "big" {
                Toggle("Paroles (bouton dans le lecteur agrandi)", isOn: $p.lockLyrics)
            }
        }
        Section("Style") {
            Picker("Fond", selection: $p.lockStyle) {
                Text("Verre (Liquid Glass)").tag("glass")
                Text("Givré").tag("frosted")
                Text("Sombre").tag("dark")
            }
            Toggle("Pochette", isOn: $p.lockShowArtwork)
            Toggle("Petits points animés", isOn: $p.lockShowWave)
        }
        Section("Taille et position") {
            SliderRow(title: "Taille", value: $p.lockScale, range: 0.7...1.2, step: 0.01, format: percent)
            if p.lockLayout == "card" {
                SliderRow(title: "Largeur", value: $p.lockWidth, range: 400...760)
            }
            SliderRow(title: "Hauteur au-dessus du profil (+ = plus haut)", value: $p.lockOffset, range: -150...400,
                      format: { String(format: "%+.0f pt", $0) })
            Button("Aperçu sur le bureau (6 s)") { lockPreview() }
        }
        resetButton(["lockWidget", "lockLayout", "lockLyrics", "lockStyle", "lockShowArtwork", "lockShowWave", "lockScale", "lockWidth", "lockOffset"])
    }

    // MARK: Volume et luminosité

    @ViewBuilder private var hudPage: some View {
        Section {
            Toggle("Afficher le volume et la luminosité dans l'île", isOn: $p.hudEnabled)
            Toggle("Remplacer l'affichage de macOS", isOn: $p.hudReplace).disabled(!p.hudEnabled)
            if p.hudEnabled && p.hudReplace {
                if hud.accessibilityGranted {
                    LabeledContent("Touches du clavier", value: hud.intercepting ? "Prises en charge ✓" : "En attente…")
                } else {
                    HStack {
                        Text("Autorise l'accessibilité pour remplacer l'affichage de macOS.")
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("Autoriser…") { hud.requestAccessibility() }
                    }
                }
            }
        }
        Section("Apparence") {
            Picker("Affichage", selection: $p.hudStyle) {
                Text("Barre").tag("bar")
                Text("Barre + %").tag("barPercent")
                Text("% seul").tag("percent")
            }
            .pickerStyle(.segmented)
            Picker("Couleur de la barre", selection: $p.hudColorMode) {
                Text("Blanc").tag("white")
                Text("Accent").tag("accent")
            }
            .pickerStyle(.segmented)
            SliderRow(title: "Reste affiché", value: $p.hudDuration, range: 0.6...4, step: 0.1,
                      format: { String(format: "%.1f s", $0) })
            Button("Tester") { SystemHUD.shared.show(.volume, level: Double(SystemVolume.get() ?? 0.5), muted: false) }
        }
        Section("Précision") {
            Picker("Crans par touche", selection: $p.hudSteps) {
                Text("8 (rapide)").tag(8.0)
                Text("16 (comme macOS)").tag(16.0)
                Text("32 (précis)").tag(32.0)
            }
            Text("⌥⇧ + touche : 4 fois plus fin.").font(.caption).foregroundStyle(.secondary)
        }
        resetButton(["hudEnabled", "hudReplace", "hudStyle", "hudColorMode", "hudDuration", "hudSteps"])
    }

    // MARK: Batterie

    @ViewBuilder private var batteryPage: some View {
        Section {
            if battery.hasBattery {
                LabeledContent("Batterie", value: "\(battery.percent) %" + (battery.onAC ? " · branché" : ""))
            }
            Toggle("Pourcentage en haut à droite de l'île ouverte", isOn: $p.batteryInHeader)
        }
        Section("Recharge") {
            Toggle("Animation quand je branche le chargeur", isOn: $p.batteryOnPlug)
            if p.batteryOnPlug {
                SliderRow(title: "Durée", value: $p.chargeDuration, range: 1.5...8, step: 0.5,
                          format: { String(format: "%.1f s", $0) })
            }
            Button("Tester la recharge") { BatteryMonitor.shared.fire(.charging, duration: p.chargeDuration) }
        }
        Section("Batterie faible") {
            Toggle("Prévenir quand la batterie est faible", isOn: $p.batteryLow)
            if p.batteryLow {
                SliderRow(title: "Seuil", value: $p.batteryLowLevel, range: 5...50, step: 5,
                          format: { String(format: "%.0f %%", $0) })
            }
            Button("Tester batterie faible") { BatteryMonitor.shared.fire(.low, duration: 4) }
        }
        resetButton(["batteryInHeader", "batteryOnPlug", "chargeDuration", "batteryLow", "batteryLowLevel"])
    }

    // MARK: Étagère

    @ViewBuilder private var shelfPage: some View {
        Section {
            Toggle("Activer l'étagère à fichiers", isOn: $p.shelfEnabled)
            Toggle("Ouvrir l'étagère quand je glisse un fichier vers le notch", isOn: $p.shelfOpenOnDrag)
                .disabled(!p.shelfEnabled)
        }
        Section("Contenu") {
            LabeledContent("Fichiers sur l'étagère", value: "\(shelf.items.count)")
            if !shelf.items.isEmpty { Button("Vider l'étagère") { shelf.clear() } }
        }
    }

    // MARK: Presse-papiers

    @ViewBuilder private var clipboardPage: some View {
        Section {
            Toggle("Historique du presse-papiers", isOn: $p.clipboardEnabled)
            if p.clipboardEnabled {
                SliderRow(title: "Nombre d'éléments gardés", value: $p.clipboardLimit, range: 5...40, step: 1,
                          format: { String(format: "%.0f", $0) })
                LabeledContent("En ce moment", value: "\(clip.entries.count)")
                if !clip.entries.isEmpty { Button("Effacer l'historique") { clip.clear() } }
            }
            Text("Gardé seulement en mémoire, jamais enregistré. Les mots de passe copiés depuis un gestionnaire sont ignorés.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    // MARK: Micro et caméra

    @ViewBuilder private var privacyPage: some View {
        Section {
            Toggle("Montrer quand une app utilise le micro ou la caméra", isOn: $p.privacyEnabled)
            Toggle("Garder un point allumé tant que c'est utilisé", isOn: $p.privacyDotPersistent)
                .disabled(!p.privacyEnabled)
            Text("Point orange = micro, point vert = caméra. Le nom de l'app s'affiche 3 s au démarrage.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    // MARK: AirPods

    @ViewBuilder private var airpodsPage: some View {
        Section {
            Toggle("Animation à la connexion avec la batterie", isOn: $p.airpodsEnabled)
            SliderRow(title: "Durée", value: $p.airpodsDuration, range: 2...10, step: 0.5,
                      format: { String(format: "%.1f s", $0) })
            LabeledContent("Connectés", value: pods.connected?.name ?? "Aucun")
            Button("Tester l'animation") {
                AirPodsMonitor.shared.refresh(announce: false)
                if AirPodsMonitor.shared.connected != nil { AirPodsMonitor.shared.announce() }
            }
            .disabled(pods.connected == nil)
        }
    }

    // MARK: Discrétion

    @ViewBuilder private var discretion: some View {
        Section {
            Toggle("Cacher l'île en plein écran", isOn: $p.hideFullscreen)
            Toggle("Seulement si l'app en plein écran joue le son (vidéo, film…)", isOn: $p.fullscreenOnlyMedia)
                .disabled(!p.hideFullscreen)
            Toggle("Invisible dans les captures et partages d'écran", isOn: $p.hideFromCapture)
        }
    }
}
