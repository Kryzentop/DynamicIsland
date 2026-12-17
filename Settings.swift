import AppKit
import SwiftUI
import ServiceManagement
import UniformTypeIdentifiers

// MARK: - Settings window (sidebar like System Settings, live preview of the island)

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
        case .music: return "Source musicale"
        case .lock: return "Écran verrouillé"
        case .hud: return "Volume et luminosité"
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
        case .equalizer: return "waveform"
        case .animation: return "wand.and.stars"
        case .music: return "music.note"
        case .lock: return "lock.fill"
        case .hud: return "speaker.wave.2.fill"
        case .battery: return "battery.75percent"
        case .shelf: return "tray.full.fill"
        case .clipboard: return "doc.on.clipboard.fill"
        case .privacy: return "mic.fill"
        case .airpods: return "airpods"
        case .discretion: return "eye.slash.fill"
        }
    }
    var tint: Color {
        switch self {
        case .general: return .gray
        case .themes: return .pink
        case .behavior: return .blue
        case .size: return .indigo
        case .style: return .purple
        case .player: return .red
        case .equalizer: return .orange
        case .animation: return .teal
        case .music: return Color(red: 0.98, green: 0.2, blue: 0.35)
        case .lock: return .blue
        case .hud: return .gray
        case .battery: return .green
        case .shelf: return .cyan
        case .clipboard: return .brown
        case .privacy: return .orange
        case .airpods: return .gray
        case .discretion: return .indigo
        }
    }
    /// Pages whose settings change the look: they show the live preview on top.
    var showsPreview: Bool { [.themes, .size, .style, .player, .equalizer, .animation].contains(self) }

    static let groups: [(String, [SettingsPage])] = [
        ("", [.general, .themes]),
        ("Île", [.behavior, .size, .style, .player, .equalizer, .animation]),
        ("Musique", [.music, .lock]),
        ("Fonctions", [.hud, .battery, .shelf, .clipboard, .privacy, .airpods, .discretion]),
    ]
}

struct SettingsView: View {
    @ObservedObject var p: Prefs
    @ObservedObject var np: NowPlaying
    let model: IslandModel
    var lockPreview: () -> Void = {}
    @State private var page: SettingsPage? = .themes

    var body: some View {
        NavigationSplitView {
            List(selection: $page) {
                ForEach(SettingsPage.groups, id: \.0) { group in
                    Section(group.0) {
                        ForEach(group.1) { pg in
                            Label {
                                Text(pg.title)
                            } icon: {
                                Image(systemName: pg.symbol)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 22, height: 22)
                                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(pg.tint.gradient))
                            }
                            .tag(pg)
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 210, ideal: 230, max: 260)
        } detail: {
            let pg = page ?? .general
            VStack(spacing: 0) {
                if pg.showsPreview {
                    IslandPreviewBox(np: np, p: p, metrics: model.metrics)
                    Divider()
                }
                SettingsPageView(page: pg, p: p, np: np, model: model, lockPreview: lockPreview)
                    .id(pg)
            }
            .navigationTitle(pg.title)
        }
        .frame(minWidth: 880, minHeight: 640)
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
            .frame(height: 230)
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

struct SettingsPageView: View {
    let page: SettingsPage
    @ObservedObject var p: Prefs
    @ObservedObject var np: NowPlaying
    let model: IslandModel
    var lockPreview: () -> Void
    @ObservedObject var meter = AudioMeter.shared
    @ObservedObject var hud = SystemHUD.shared
    @ObservedObject var shelf = ShelfStore.shared
    @ObservedObject var clip = ClipboardHistory.shared
    @ObservedObject var pods = AirPodsMonitor.shared
    @ObservedObject var battery = BatteryMonitor.shared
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
            Toggle("Ouvrir au démarrage du Mac", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { on in
                    do {
                        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch { NSLog("Login item: \(error)") }
                    let real = SMAppService.mainApp.status == .enabled
                    if real != launchAtLogin { launchAtLogin = real }
                }
            Toggle("Icône dans la barre des menus", isOn: $p.showMenuBarIcon)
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

    @ViewBuilder private var size: some View {
        Section("Au repos") {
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
            if p.eqStyle == "audio" { LabeledContent("État", value: meter.status) }
        }
        if p.eqStyle != "none" {
            Section("Forme") {
                SliderRow(title: "Nombre de barres", value: $p.eqBarCount, range: 2...6, step: 1,
                          format: { String(format: "%.0f", $0) })
                SliderRow(title: "Épaisseur des barres", value: $p.eqBarWidth, range: 2...5, step: 0.5,
                          format: { String(format: "%.1f pt", $0) })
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
        resetButton(["eqStyle", "eqBarCount", "eqBarWidth", "eqColorMode", "eqCustomColor"])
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
        Section("Source") {
            Picker("Lire la musique depuis", selection: $p.source) {
                Text("Toutes les apps (recommandé)").tag("auto")
                Text("Music et Spotify seulement (AppleScript)").tag("applescript")
            }
            LabeledContent("Source active", value: np.backend)
            if np.hasTrack {
                LabeledContent("En cours", value: "\(np.title) — \(np.artist)")
                LabeledContent("App", value: np.sourceName)
            } else {
                LabeledContent("En cours", value: "Rien")
            }
        }
    }

    // MARK: Écran verrouillé

    @ViewBuilder private var lock: some View {
        Section {
            Toggle("Afficher le lecteur sur l'écran verrouillé", isOn: $p.lockWidget)
            Text("Apparaît quand tu verrouilles le Mac et qu'une musique joue.")
                .font(.caption).foregroundStyle(.secondary)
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
            SliderRow(title: "Largeur", value: $p.lockWidth, range: 400...760)
            SliderRow(title: "Hauteur au-dessus du profil (+ = plus haut)", value: $p.lockOffset, range: -150...400,
                      format: { String(format: "%+.0f pt", $0) })
            Button("Aperçu sur le bureau (6 s)") { lockPreview() }
        }
        resetButton(["lockWidget", "lockStyle", "lockShowArtwork", "lockShowWave", "lockScale", "lockWidth", "lockOffset"])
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
