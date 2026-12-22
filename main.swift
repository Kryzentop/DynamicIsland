import AppKit
import SwiftUI
import Combine
import CoreImage
import ServiceManagement
import AVKit

// MARK: - Preferences (everything editable from the Settings window)

final class Prefs: ObservableObject {
    static let shared = Prefs()
    private let d = UserDefaults.standard

    static let defaults: [String: Any] = [
        "screenChoice": "notch", "hideWhenIdle": false, "showMenuBarIcon": true,
        "openMode": "hover", "openDelay": 0.10, "closeDelay": 0.30, "haptics": true,
        "peekOnChange": true, "peekDuration": 3.0, "showWhenPaused": false,
        "notchWidthOffset": 0.0, "notchHeightOffset": 0.0, "liveExtraWidth": 84.0,
        "expandedWidth": 420.0, "expandedHeight": 140.0, "cornerRadius": 32.0,
        "shadow": true, "outline": false, "accentMode": "artwork", "customAccent": "#FF4569",
        "eqStyle": "audio", "showSourceIcon": true, "showTimes": true,
        "springResponse": 0.42, "springDamping": 0.80, "blurTransitions": true,
        "source": "auto", "allowSeek": true,
        "lockWidget": true, "lockStyle": "glass", "lockWidth": 520.0, "lockOffset": 0.0, "lockScale": 0.9,
        "hudEnabled": true, "hudReplace": true, "batteryOnPlug": true, "batteryLow": true, "batteryLowLevel": 20.0,
        "hideFullscreen": true, "fullscreenOnlyMedia": false, "hideFromCapture": false,
        "shelfEnabled": true, "shelfOpenOnDrag": true,
        "privacyEnabled": true, "clipboardEnabled": true, "airpodsEnabled": true,
        "appFilter": "auto", "settingsStyle": "glass", "settingsGlassDim": 0.5, "lockLayout": "big", "lockLyrics": true, "eqSub": 1.0, "eqLow": 1.0, "eqMid": 1.0, "eqPres": 1.0, "eqAir": 1.0,
        "islandColor": "#000000", "outlineColor": "#FFFFFF", "outlineWidth": 1.0, "outlineOpacity": 0.14, "shadowRadius": 18.0, "shadowOpacity": 0.55, "closedRadius": 11.0, "artworkSize": 58.0, "artworkCorner": 14.0, "compactArtworkCorner": 6.0, "titleSize": 15.0, "artistSize": 13.0, "controlsScale": 1.0, "compactLayout": "artLeft", "eqBarCount": 4.0, "eqBarWidth": 3.0, "eqColorMode": "accent", "eqCustomColor": "#FFFFFF", "defaultTab": "music", "hudStyle": "bar", "hudDuration": 1.6, "hudSteps": 16.0, "hudColorMode": "white", "batteryInHeader": true, "chargeDuration": 3.2, "clipboardLimit": 12.0, "privacyDotPersistent": true, "airpodsDuration": 4.5, "lockShowArtwork": true, "lockShowWave": true,
    ]

    @Published var screenChoice = "notch" { didSet { d.set(screenChoice, forKey: "screenChoice") } }
    @Published var hideWhenIdle = false { didSet { d.set(hideWhenIdle, forKey: "hideWhenIdle") } }
    @Published var showMenuBarIcon = true { didSet { d.set(showMenuBarIcon, forKey: "showMenuBarIcon") } }
    @Published var openMode = "hover" { didSet { d.set(openMode, forKey: "openMode") } }
    @Published var openDelay = 0.10 { didSet { d.set(openDelay, forKey: "openDelay") } }
    @Published var closeDelay = 0.30 { didSet { d.set(closeDelay, forKey: "closeDelay") } }
    @Published var haptics = true { didSet { d.set(haptics, forKey: "haptics") } }
    @Published var peekOnChange = true { didSet { d.set(peekOnChange, forKey: "peekOnChange") } }
    @Published var peekDuration = 3.0 { didSet { d.set(peekDuration, forKey: "peekDuration") } }
    @Published var showWhenPaused = false { didSet { d.set(showWhenPaused, forKey: "showWhenPaused") } }
    @Published var notchWidthOffset = 0.0 { didSet { d.set(notchWidthOffset, forKey: "notchWidthOffset") } }
    @Published var notchHeightOffset = 0.0 { didSet { d.set(notchHeightOffset, forKey: "notchHeightOffset") } }
    @Published var liveExtraWidth = 84.0 { didSet { d.set(liveExtraWidth, forKey: "liveExtraWidth") } }
    @Published var expandedWidth = 420.0 { didSet { d.set(expandedWidth, forKey: "expandedWidth") } }
    @Published var expandedHeight = 140.0 { didSet { d.set(expandedHeight, forKey: "expandedHeight") } }
    @Published var cornerRadius = 32.0 { didSet { d.set(cornerRadius, forKey: "cornerRadius") } }
    @Published var shadow = true { didSet { d.set(shadow, forKey: "shadow") } }
    @Published var outline = false { didSet { d.set(outline, forKey: "outline") } }
    @Published var accentMode = "artwork" { didSet { d.set(accentMode, forKey: "accentMode") } }
    @Published var customAccent = "#FF4569" { didSet { d.set(customAccent, forKey: "customAccent") } }
    @Published var eqStyle = "audio" { didSet { d.set(eqStyle, forKey: "eqStyle") } }
    @Published var showSourceIcon = true { didSet { d.set(showSourceIcon, forKey: "showSourceIcon") } }
    @Published var showTimes = true { didSet { d.set(showTimes, forKey: "showTimes") } }
    @Published var springResponse = 0.42 { didSet { d.set(springResponse, forKey: "springResponse") } }
    @Published var springDamping = 0.80 { didSet { d.set(springDamping, forKey: "springDamping") } }
    @Published var blurTransitions = true { didSet { d.set(blurTransitions, forKey: "blurTransitions") } }
    @Published var source = "auto" { didSet { d.set(source, forKey: "source") } }
    @Published var allowSeek = true { didSet { d.set(allowSeek, forKey: "allowSeek") } }
    @Published var lockWidget = true { didSet { d.set(lockWidget, forKey: "lockWidget") } }
    @Published var lockStyle = "glass" { didSet { d.set(lockStyle, forKey: "lockStyle") } }
    @Published var lockWidth = 520.0 { didSet { d.set(lockWidth, forKey: "lockWidth") } }
    @Published var lockOffset = 0.0 { didSet { d.set(lockOffset, forKey: "lockOffset") } }
    @Published var lockScale = 0.9 { didSet { d.set(lockScale, forKey: "lockScale") } }
    @Published var hudEnabled = true { didSet { d.set(hudEnabled, forKey: "hudEnabled") } }
    @Published var hudReplace = true { didSet { d.set(hudReplace, forKey: "hudReplace") } }
    @Published var batteryOnPlug = true { didSet { d.set(batteryOnPlug, forKey: "batteryOnPlug") } }
    @Published var batteryLow = true { didSet { d.set(batteryLow, forKey: "batteryLow") } }
    @Published var batteryLowLevel = 20.0 { didSet { d.set(batteryLowLevel, forKey: "batteryLowLevel") } }
    @Published var hideFullscreen = true { didSet { d.set(hideFullscreen, forKey: "hideFullscreen") } }
    @Published var fullscreenOnlyMedia = false { didSet { d.set(fullscreenOnlyMedia, forKey: "fullscreenOnlyMedia") } }
    @Published var hideFromCapture = false { didSet { d.set(hideFromCapture, forKey: "hideFromCapture") } }
    @Published var shelfEnabled = true { didSet { d.set(shelfEnabled, forKey: "shelfEnabled") } }
    @Published var shelfOpenOnDrag = true { didSet { d.set(shelfOpenOnDrag, forKey: "shelfOpenOnDrag") } }
    @Published var privacyEnabled = true { didSet { d.set(privacyEnabled, forKey: "privacyEnabled") } }
    @Published var clipboardEnabled = true { didSet { d.set(clipboardEnabled, forKey: "clipboardEnabled") } }
    @Published var airpodsEnabled = true { didSet { d.set(airpodsEnabled, forKey: "airpodsEnabled") } }
    @Published var settingsStyle = "glass" { didSet { d.set(settingsStyle, forKey: "settingsStyle") } }
    @Published var settingsGlassDim = 0.5 { didSet { d.set(settingsGlassDim, forKey: "settingsGlassDim") } }
    @Published var appFilter = "auto" { didSet { d.set(appFilter, forKey: "appFilter") } }
    @Published var lockLayout = "big" { didSet { d.set(lockLayout, forKey: "lockLayout") } }
    @Published var lockLyrics = true { didSet { d.set(lockLyrics, forKey: "lockLyrics") } }
    @Published var eqSub = 1.0 { didSet { d.set(eqSub, forKey: "eqSub") } }
    @Published var eqLow = 1.0 { didSet { d.set(eqLow, forKey: "eqLow") } }
    @Published var eqMid = 1.0 { didSet { d.set(eqMid, forKey: "eqMid") } }
    @Published var eqPres = 1.0 { didSet { d.set(eqPres, forKey: "eqPres") } }
    @Published var eqAir = 1.0 { didSet { d.set(eqAir, forKey: "eqAir") } }
    @Published var islandColor = "#000000" { didSet { d.set(islandColor, forKey: "islandColor") } }
    @Published var outlineColor = "#FFFFFF" { didSet { d.set(outlineColor, forKey: "outlineColor") } }
    @Published var outlineWidth = 1.0 { didSet { d.set(outlineWidth, forKey: "outlineWidth") } }
    @Published var outlineOpacity = 0.14 { didSet { d.set(outlineOpacity, forKey: "outlineOpacity") } }
    @Published var shadowRadius = 18.0 { didSet { d.set(shadowRadius, forKey: "shadowRadius") } }
    @Published var shadowOpacity = 0.55 { didSet { d.set(shadowOpacity, forKey: "shadowOpacity") } }
    @Published var closedRadius = 11.0 { didSet { d.set(closedRadius, forKey: "closedRadius") } }
    @Published var artworkSize = 58.0 { didSet { d.set(artworkSize, forKey: "artworkSize") } }
    @Published var artworkCorner = 14.0 { didSet { d.set(artworkCorner, forKey: "artworkCorner") } }
    @Published var compactArtworkCorner = 6.0 { didSet { d.set(compactArtworkCorner, forKey: "compactArtworkCorner") } }
    @Published var titleSize = 15.0 { didSet { d.set(titleSize, forKey: "titleSize") } }
    @Published var artistSize = 13.0 { didSet { d.set(artistSize, forKey: "artistSize") } }
    @Published var controlsScale = 1.0 { didSet { d.set(controlsScale, forKey: "controlsScale") } }
    @Published var compactLayout = "artLeft" { didSet { d.set(compactLayout, forKey: "compactLayout") } }
    @Published var eqBarCount = 4.0 { didSet { d.set(eqBarCount, forKey: "eqBarCount") } }
    @Published var eqBarWidth = 3.0 { didSet { d.set(eqBarWidth, forKey: "eqBarWidth") } }
    @Published var eqColorMode = "accent" { didSet { d.set(eqColorMode, forKey: "eqColorMode") } }
    @Published var eqCustomColor = "#FFFFFF" { didSet { d.set(eqCustomColor, forKey: "eqCustomColor") } }
    @Published var defaultTab = "music" { didSet { d.set(defaultTab, forKey: "defaultTab") } }
    @Published var hudStyle = "bar" { didSet { d.set(hudStyle, forKey: "hudStyle") } }
    @Published var hudDuration = 1.6 { didSet { d.set(hudDuration, forKey: "hudDuration") } }
    @Published var hudSteps = 16.0 { didSet { d.set(hudSteps, forKey: "hudSteps") } }
    @Published var hudColorMode = "white" { didSet { d.set(hudColorMode, forKey: "hudColorMode") } }
    @Published var batteryInHeader = true { didSet { d.set(batteryInHeader, forKey: "batteryInHeader") } }
    @Published var chargeDuration = 3.2 { didSet { d.set(chargeDuration, forKey: "chargeDuration") } }
    @Published var clipboardLimit = 12.0 { didSet { d.set(clipboardLimit, forKey: "clipboardLimit") } }
    @Published var privacyDotPersistent = true { didSet { d.set(privacyDotPersistent, forKey: "privacyDotPersistent") } }
    @Published var airpodsDuration = 4.5 { didSet { d.set(airpodsDuration, forKey: "airpodsDuration") } }
    @Published var lockShowArtwork = true { didSet { d.set(lockShowArtwork, forKey: "lockShowArtwork") } }
    @Published var lockShowWave = true { didSet { d.set(lockShowWave, forKey: "lockShowWave") } }

    init() {
        d.register(defaults: Self.defaults)
        load()
        // v4: the equalizer now follows the real sound by default.
        if !d.bool(forKey: "migratedV4") { eqStyle = "audio"; d.set(true, forKey: "migratedV4") }
        // v5: lock-screen card now sits above the user picture, in Liquid Glass.
        if !d.bool(forKey: "migratedV5") { lockOffset = 0; lockStyle = "glass"; d.set(true, forKey: "migratedV5") }
    }

    private func load() {
        screenChoice = d.string(forKey: "screenChoice") ?? "notch"
        hideWhenIdle = d.bool(forKey: "hideWhenIdle")
        showMenuBarIcon = d.bool(forKey: "showMenuBarIcon")
        openMode = d.string(forKey: "openMode") ?? "hover"
        openDelay = d.double(forKey: "openDelay")
        closeDelay = d.double(forKey: "closeDelay")
        haptics = d.bool(forKey: "haptics")
        peekOnChange = d.bool(forKey: "peekOnChange")
        peekDuration = d.double(forKey: "peekDuration")
        showWhenPaused = d.bool(forKey: "showWhenPaused")
        notchWidthOffset = d.double(forKey: "notchWidthOffset")
        notchHeightOffset = d.double(forKey: "notchHeightOffset")
        liveExtraWidth = d.double(forKey: "liveExtraWidth")
        expandedWidth = d.double(forKey: "expandedWidth")
        expandedHeight = d.double(forKey: "expandedHeight")
        cornerRadius = d.double(forKey: "cornerRadius")
        shadow = d.bool(forKey: "shadow")
        outline = d.bool(forKey: "outline")
        accentMode = d.string(forKey: "accentMode") ?? "artwork"
        customAccent = d.string(forKey: "customAccent") ?? "#FF4569"
        eqStyle = d.string(forKey: "eqStyle") ?? "audio"
        showSourceIcon = d.bool(forKey: "showSourceIcon")
        showTimes = d.bool(forKey: "showTimes")
        springResponse = d.double(forKey: "springResponse")
        springDamping = d.double(forKey: "springDamping")
        blurTransitions = d.bool(forKey: "blurTransitions")
        source = d.string(forKey: "source") ?? "auto"
        allowSeek = d.bool(forKey: "allowSeek")
        lockWidget = d.bool(forKey: "lockWidget")
        lockStyle = d.string(forKey: "lockStyle") ?? "glass"
        lockWidth = d.double(forKey: "lockWidth")
        lockOffset = d.double(forKey: "lockOffset")
        lockScale = d.double(forKey: "lockScale")
        hudEnabled = d.bool(forKey: "hudEnabled")
        hudReplace = d.bool(forKey: "hudReplace")
        batteryOnPlug = d.bool(forKey: "batteryOnPlug")
        batteryLow = d.bool(forKey: "batteryLow")
        batteryLowLevel = d.double(forKey: "batteryLowLevel")
        hideFullscreen = d.bool(forKey: "hideFullscreen")
        fullscreenOnlyMedia = d.bool(forKey: "fullscreenOnlyMedia")
        hideFromCapture = d.bool(forKey: "hideFromCapture")
        shelfEnabled = d.bool(forKey: "shelfEnabled")
        shelfOpenOnDrag = d.bool(forKey: "shelfOpenOnDrag")
        privacyEnabled = d.bool(forKey: "privacyEnabled")
        clipboardEnabled = d.bool(forKey: "clipboardEnabled")
        airpodsEnabled = d.bool(forKey: "airpodsEnabled")
        appFilter = d.string(forKey: "appFilter") ?? "auto"
        settingsStyle = d.string(forKey: "settingsStyle") ?? "glass"
        settingsGlassDim = d.double(forKey: "settingsGlassDim")
        lockLayout = d.string(forKey: "lockLayout") ?? "big"
        lockLyrics = d.bool(forKey: "lockLyrics")
        eqSub = d.double(forKey: "eqSub")
        eqLow = d.double(forKey: "eqLow")
        eqMid = d.double(forKey: "eqMid")
        eqPres = d.double(forKey: "eqPres")
        eqAir = d.double(forKey: "eqAir")
        islandColor = d.string(forKey: "islandColor") ?? "#000000"
        outlineColor = d.string(forKey: "outlineColor") ?? "#FFFFFF"
        outlineWidth = d.double(forKey: "outlineWidth")
        outlineOpacity = d.double(forKey: "outlineOpacity")
        shadowRadius = d.double(forKey: "shadowRadius")
        shadowOpacity = d.double(forKey: "shadowOpacity")
        closedRadius = d.double(forKey: "closedRadius")
        artworkSize = d.double(forKey: "artworkSize")
        artworkCorner = d.double(forKey: "artworkCorner")
        compactArtworkCorner = d.double(forKey: "compactArtworkCorner")
        titleSize = d.double(forKey: "titleSize")
        artistSize = d.double(forKey: "artistSize")
        controlsScale = d.double(forKey: "controlsScale")
        compactLayout = d.string(forKey: "compactLayout") ?? "artLeft"
        eqBarCount = d.double(forKey: "eqBarCount")
        eqBarWidth = d.double(forKey: "eqBarWidth")
        eqColorMode = d.string(forKey: "eqColorMode") ?? "accent"
        eqCustomColor = d.string(forKey: "eqCustomColor") ?? "#FFFFFF"
        defaultTab = d.string(forKey: "defaultTab") ?? "music"
        hudStyle = d.string(forKey: "hudStyle") ?? "bar"
        hudDuration = d.double(forKey: "hudDuration")
        hudSteps = d.double(forKey: "hudSteps")
        hudColorMode = d.string(forKey: "hudColorMode") ?? "white"
        batteryInHeader = d.bool(forKey: "batteryInHeader")
        chargeDuration = d.double(forKey: "chargeDuration")
        clipboardLimit = d.double(forKey: "clipboardLimit")
        privacyDotPersistent = d.bool(forKey: "privacyDotPersistent")
        airpodsDuration = d.double(forKey: "airpodsDuration")
        lockShowArtwork = d.bool(forKey: "lockShowArtwork")
        lockShowWave = d.bool(forKey: "lockShowWave")
    }

    func resetAll() {
        for k in Self.defaults.keys { d.removeObject(forKey: k) }
        load()
    }

    /// Puts only these settings back to their default value.
    func reset(_ keys: [String]) {
        for k in keys where Self.defaults[k] != nil { d.removeObject(forKey: k) }
        load()
    }

    /// Keys that make up the look of the island (what a theme changes).
    static let lookKeys = ["expandedWidth", "expandedHeight", "cornerRadius", "closedRadius", "liveExtraWidth",
        "shadow", "shadowRadius", "shadowOpacity", "outline", "outlineColor", "outlineWidth", "outlineOpacity",
        "islandColor", "accentMode", "customAccent", "eqStyle", "eqSub", "eqLow", "eqMid", "eqPres", "eqAir", "eqBarCount", "eqBarWidth", "eqColorMode", "eqCustomColor",
        "artworkSize", "artworkCorner", "compactArtworkCorner", "titleSize", "artistSize", "controlsScale",
        "compactLayout", "showSourceIcon", "showTimes", "springResponse", "springDamping", "blurTransitions"]

    static let themes: [(id: String, name: String, symbol: String, values: [String: Any])] = [
        ("apple", "Apple", "apple.logo", [:]),
        ("minimal", "Minimal", "minus", ["compactLayout": "eqOnly", "showSourceIcon": false, "showTimes": false,
            "shadow": false, "eqBarCount": 3.0, "artworkSize": 48.0, "expandedHeight": 130.0, "titleSize": 14.0]),
        ("neon", "Néon", "sparkles", ["outline": true, "outlineColor": "#FF2D95", "outlineWidth": 1.5, "outlineOpacity": 0.85,
            "shadowRadius": 26.0, "shadowOpacity": 0.7, "accentMode": "custom", "customAccent": "#FF2D95",
            "eqColorMode": "custom", "eqCustomColor": "#FF2D95", "eqBarCount": 5.0]),
        ("big", "Grand", "arrow.up.left.and.arrow.down.right", ["expandedWidth": 520.0, "expandedHeight": 172.0,
            "artworkSize": 74.0, "artworkCorner": 18.0, "titleSize": 17.0, "artistSize": 14.0, "controlsScale": 1.2,
            "cornerRadius": 40.0, "liveExtraWidth": 110.0]),
        ("compact", "Compact", "arrow.down.right.and.arrow.up.left", ["expandedWidth": 360.0, "expandedHeight": 130.0,
            "artworkSize": 46.0, "artworkCorner": 11.0, "titleSize": 13.0, "artistSize": 11.5, "controlsScale": 0.9,
            "cornerRadius": 26.0, "liveExtraWidth": 64.0]),
        ("bouncy", "Rebond", "figure.jumprope", ["springResponse": 0.45, "springDamping": 0.58, "eqBarCount": 5.0,
            "eqBarWidth": 3.5]),
    ]

    func applyTheme(_ id: String) {
        guard let th = Self.themes.first(where: { $0.id == id }) else { return }
        for k in Self.lookKeys { d.removeObject(forKey: k) }
        for (k, v) in th.values { d.set(v, forKey: k) }
        load()
    }

    /// All settings as JSON, to back them up or share them.
    func exportData() -> Data? {
        var out: [String: Any] = [:]
        for k in Self.defaults.keys { if let v = d.object(forKey: k) { out[k] = v } }
        return try? JSONSerialization.data(withJSONObject: out, options: [.prettyPrinted, .sortedKeys])
    }

    @discardableResult
    func importData(_ data: Data) -> Int {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return 0 }
        var n = 0
        for (k, v) in obj {
            // Only accept known settings, with a value of the same kind as the default.
            guard let def = Self.defaults[k] else { continue }
            let ok = (def is String && v is String) || (!(def is String) && v is NSNumber)
            if ok { d.set(v, forKey: k); n += 1 }
        }
        load()
        return n
    }

    var eqGains: [Double] { [eqSub, eqLow, eqMid, eqPres, eqAir] }
    var spring: Animation { .spring(response: springResponse, dampingFraction: springDamping) }
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        let v = UInt64(s, radix: 16) ?? 0xFF4569
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
    var hexString: String {
        guard let c = NSColor(self).usingColorSpace(.sRGB) else { return "#FF4569" }
        return String(format: "#%02X%02X%02X", Int(c.redComponent * 255), Int(c.greenComponent * 255), Int(c.blueComponent * 255))
    }
}

// MARK: - Notch metrics

struct NotchMetrics: Equatable {
    var width: CGFloat
    var height: CGFloat
    var hasNotch: Bool

    static func measure(_ screen: NSScreen?) -> NotchMetrics {
        guard let s = screen else { return .init(width: 190, height: 32, hasNotch: false) }
        let top = s.safeAreaInsets.top
        if top > 0, let l = s.auxiliaryTopLeftArea, let r = s.auxiliaryTopRightArea {
            return .init(width: s.frame.width - l.width - r.width, height: top, hasNotch: true)
        }
        let menuBar = s.frame.maxY - s.visibleFrame.maxY
        return .init(width: 190, height: menuBar > 0 ? menuBar : 32, hasNotch: false)
    }

    /// Screen for the island. "notch": the screen with a notch (every notched Mac: Air 13"/15",
    /// Pro 14"/16", any scaling). If the notch is hidden (a 16:10 "below the notch" resolution) or
    /// the lid is open next to an external main display, the built-in screen is still preferred;
    /// with the lid closed it falls back to the main display.
    static func targetScreen(_ p: Prefs) -> NSScreen? {
        if p.screenChoice == "main" { return NSScreen.screens.first ?? NSScreen.main }
        return NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 })
            ?? NSScreen.screens.first(where: { $0.isBuiltIn })
            ?? NSScreen.screens.first ?? NSScreen.main
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID? { deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID }
    var isBuiltIn: Bool { displayID.map { CGDisplayIsBuiltin($0) != 0 } ?? false }
    /// Height of the notch / menu bar at the top of this screen (24 pt minimum).
    var topInset: CGFloat {
        let notch = safeAreaInsets.top
        if notch > 0 { return notch }
        return max(24, frame.maxY - visibleFrame.maxY)
    }
}

struct IslandGeometry: Equatable {
    var bodyWidth: CGFloat
    var height: CGFloat
    var ear: CGFloat
    var bottomRadius: CGFloat
    var totalWidth: CGFloat { bodyWidth + ear * 2 }
}

// MARK: - Shape: flat top flush with the screen edge, concave ears, rounded bottom

struct NotchShape: Shape {
    var ear: CGFloat
    var bottomRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { .init(ear, bottomRadius) }
        set { ear = newValue.first; bottomRadius = newValue.second }
    }

    func path(in r: CGRect) -> Path {
        let e = ear, b = max(0, min(bottomRadius, r.height / 2, (r.width - 2 * e) / 2))
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.minX + e, y: r.minY + e),
                   control1: CGPoint(x: r.minX + e * 0.62, y: r.minY),
                   control2: CGPoint(x: r.minX + e, y: r.minY + e * 0.38))
        p.addLine(to: CGPoint(x: r.minX + e, y: r.maxY - b))
        p.addCurve(to: CGPoint(x: r.minX + e + b, y: r.maxY),
                   control1: CGPoint(x: r.minX + e, y: r.maxY - b * 0.45),
                   control2: CGPoint(x: r.minX + e + b * 0.45, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - e - b, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.maxX - e, y: r.maxY - b),
                   control1: CGPoint(x: r.maxX - e - b * 0.45, y: r.maxY),
                   control2: CGPoint(x: r.maxX - e, y: r.maxY - b * 0.45))
        p.addLine(to: CGPoint(x: r.maxX - e, y: r.minY + e))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY),
                   control1: CGPoint(x: r.maxX - e, y: r.minY + e * 0.38),
                   control2: CGPoint(x: r.maxX - e * 0.62, y: r.minY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Now Playing
// Primary: system-wide MediaRemote state via NowPlayingBridge.dylib hosted by /usr/bin/perl
// (every app: Music, Spotify, Chrome/Safari/YouTube…). Fallback: AppleScript (Music + Spotify).

final class NowPlaying: ObservableObject {
    @Published var hasTrack = false
    @Published var isPlaying = false
    @Published var title = ""
    @Published var artist = ""
    @Published var album = ""
    @Published var explicit = false
    @Published var position: Double = 0
    @Published var duration: Double = 0
    @Published var artwork: NSImage? = nil
    @Published var artAccent: Color? = nil
    @Published var sourceBundle = ""
    @Published var sourceName = ""
    @Published var sourceIcon: NSImage? = nil
    @Published var backend = "Démarrage…"
    @Published var trackChanges = 0
    /// When `position` was last set: the live position is position + time since then while playing.
    @Published var positionDate = Date()
    @Published var favorited: Bool? = nil
    /// "auto" shows any app; "spotify" / "music" show only that app.
    var appFilter = "auto" { didSet { if appFilter != oldValue { trackKey = ""; clearTrack(now: true) } } }

    var livePosition: Double {
        isPlaying ? position + Date().timeIntervalSince(positionDate) : position
    }

    private var mode = "auto"
    private var bridge: Process?
    private var bridgeIn: FileHandle?
    private var buffer = Data()
    private var bridgeReady = false
    private var bridgeFailures = 0
    private var asTimer: Timer?
    private var trackKey = ""
    private var asArtKey = ""
    private let artPath = (NSTemporaryDirectory() as NSString).appendingPathComponent("dynamic-island-art")

    func start(mode: String) {
        self.mode = mode
        bridgeFailures = 0
        stopAll()
        if mode == "applescript" { startAppleScript() } else { startBridge() }
    }

    private func stopAll() {
        asTimer?.invalidate(); asTimer = nil
        if let b = bridge { b.terminationHandler = nil; b.terminate() }
        bridge = nil; bridgeIn = nil; bridgeReady = false; buffer = Data()
    }

    // MARK: Bridge

    private func startBridge() {
        guard let dylib = Bundle.main.path(forResource: "NowPlayingBridge", ofType: "dylib") else {
            startAppleScript(); return
        }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        p.arguments = ["-e", #"use DynaLoader; my $l=DynaLoader::dl_load_file($ARGV[0],0) or die DynaLoader::dl_error(); my $s=DynaLoader::dl_find_symbol($l,"dinp_stream") or die "nosym"; DynaLoader::dl_install_xsub("main::r",$s); r();"#, dylib]
        let out = Pipe(), inp = Pipe()
        p.standardOutput = out
        p.standardInput = inp
        p.standardError = FileHandle.nullDevice
        out.fileHandleForReading.readabilityHandler = { [weak self] h in
            let data = h.availableData
            guard !data.isEmpty else { return }
            DispatchQueue.main.async { self?.consume(data) }
        }
        p.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async { self?.bridgeDied() }
        }
        do { try p.run() } catch { startAppleScript(); return }
        bridge = p
        bridgeIn = inp.fileHandleForWriting
        backend = "Démarrage…"
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard let self = self, self.bridge === p, !self.bridgeReady else { return }
            self.startAppleScript()
        }
    }

    private func bridgeDied() {
        guard bridge != nil, mode != "applescript" else { return }
        bridge = nil; bridgeIn = nil; bridgeReady = false
        bridgeFailures += 1
        if bridgeFailures >= 3 { startAppleScript(); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.startBridge() }
    }

    private func consume(_ data: Data) {
        buffer.append(data)
        while let nl = buffer.firstIndex(of: 0x0A) {
            let line = buffer.subdata(in: buffer.startIndex..<nl)
            buffer.removeSubrange(buffer.startIndex...nl)
            guard let obj = try? JSONSerialization.jsonObject(with: line) as? [String: Any] else { continue }
            handle(obj)
        }
    }

    private func handle(_ o: [String: Any]) {
        switch o["type"] as? String {
        case "ready":
            bridgeReady = true; bridgeFailures = 0
            backend = "Universel (toutes les apps)"
        case "state":
            bridgeReady = true
            backend = "Universel (toutes les apps)"
            let active = (o["active"] as? NSNumber)?.boolValue ?? false
            let t = o["title"] as? String ?? ""
            guard active, !t.isEmpty else { clearTrack(); return }
            let parent = o["parent"] as? String ?? ""
            let bundle = parent.isEmpty ? (o["bundle"] as? String ?? "") : parent
            let ex = (o["explicit"] as? NSNumber)?.boolValue ?? false
            if explicit != ex { explicit = ex }
            apply(title: t, artist: o["artist"] as? String ?? "", album: o["album"] as? String ?? "",
                  playing: (o["playing"] as? NSNumber)?.boolValue ?? false,
                  position: (o["elapsed"] as? NSNumber)?.doubleValue ?? 0,
                  duration: (o["duration"] as? NSNumber)?.doubleValue ?? 0,
                  bundle: bundle)
            if let b64 = o["artwork"] as? String {
                setArtwork(b64.isEmpty ? nil : Data(base64Encoded: b64).flatMap { NSImage(data: $0) })
            }
        default: break
        }
    }

    // MARK: AppleScript fallback (Music + Spotify)

    private func startAppleScript() {
        stopAll()
        backend = "AppleScript (Music et Spotify)"
        asTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in self?.pollAppleScript() }.tolerant(0.2)
        pollAppleScript()
    }

    private func pollAppleScript() {
        let running = Set(NSWorkspace.shared.runningApplications.compactMap { $0.bundleIdentifier })
        var candidates: [String] = []
        if running.contains("com.spotify.client") { candidates.append("Spotify") }
        if running.contains("com.apple.Music") { candidates.append("Music") }
        guard !candidates.isEmpty else { clearTrack(); return }
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }
            for app in candidates {
                let extra = app == "Spotify" ? "((duration of current track) / 1000) & tab & (artwork url of current track)"
                                             : "(duration of current track) & tab & \"\""
                let script = """
                tell application "\(app)"
                    if player state is stopped then return "none"
                    return (player state as text) & tab & (name of current track) & tab & (artist of current track) & tab & (album of current track) & tab & player position & tab & \(extra)
                end tell
                """
                guard let out = Self.osa(script)?.trimmingCharacters(in: .whitespacesAndNewlines), out != "none" else { continue }
                let f = out.components(separatedBy: "\t")
                guard f.count >= 7 else { continue }
                let num = { (s: String) in Double(s.replacingOccurrences(of: ",", with: ".")) ?? 0 }
                let bundle = app == "Spotify" ? "com.spotify.client" : "com.apple.Music"
                DispatchQueue.main.async {
                    self.apply(title: f[1], artist: f[2], album: f[3], playing: f[0] == "playing",
                               position: num(f[4]), duration: num(f[5]), bundle: bundle)
                }
                let key = app + f[1] + f[3]
                if key != self.asArtKey { self.asArtKey = key; self.loadAppleScriptArtwork(app: app, url: f[6]) }
                return
            }
            DispatchQueue.main.async { self.clearTrack() }
        }
    }

    private func loadAppleScriptArtwork(app: String, url: String) {
        var image: NSImage? = nil
        if app == "Spotify", let u = URL(string: url), let d = try? Data(contentsOf: u) {
            image = NSImage(data: d)
        } else if app == "Music" {
            let script = """
            tell application "Music"
                try
                    set rd to raw data of artwork 1 of current track
                on error
                    return "noart"
                end try
            end tell
            set f to POSIX file "\(artPath)"
            try
                set fh to open for access f with write permission
                set eof fh to 0
                write rd to fh
                close access fh
            on error
                try
                    close access f
                end try
                return "noart"
            end try
            return "ok"
            """
            if Self.osa(script)?.trimmingCharacters(in: .whitespacesAndNewlines) == "ok",
               let d = FileManager.default.contents(atPath: artPath) { image = NSImage(data: d) }
        }
        DispatchQueue.main.async { self.setArtwork(image) }
    }

    // MARK: State

    private func apply(title: String, artist: String, album: String, playing: Bool,
                       position: Double, duration: Double, bundle: String) {
        if appFilter == "spotify" && bundle != "com.spotify.client" { clearTrack(now: true); return }
        if appFilter == "music" && bundle != "com.apple.Music" { clearTrack(now: true); return }
        clearWork?.cancel(); clearWork = nil
        let key = title + "|" + artist
        if key != trackKey {
            if !trackKey.isEmpty { trackChanges += 1 }
            trackKey = key
        }
        if !hasTrack { hasTrack = true }
        if self.title != title { self.title = title }
        if self.artist != artist { self.artist = artist }
        if self.album != album { self.album = album }
        if isPlaying != playing { isPlaying = playing }
        self.position = position
        positionDate = Date()
        if self.duration != duration { self.duration = duration }
        if bundle != sourceBundle {
            sourceBundle = bundle
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle) {
                sourceIcon = NSWorkspace.shared.icon(forFile: url.path)
                sourceName = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
            } else { sourceIcon = nil; sourceName = bundle }
        }
    }

    private var clearWork: DispatchWorkItem?

    /// Between two songs the player briefly reports "nothing playing": wait 2 s before hiding,
    /// so the island and lock-screen player don't vanish and come back on every track change.
    private func clearTrack(now: Bool = false) {
        let clear = { [weak self] in
            guard let self = self else { return }
            self.clearWork = nil
            if self.hasTrack { self.hasTrack = false }
            if self.isPlaying { self.isPlaying = false }
        }
        if now {
            DispatchQueue.main.async { self.clearWork?.cancel(); clear() }
            return
        }
        DispatchQueue.main.async {
            guard self.clearWork == nil, self.hasTrack || self.isPlaying else { return }
            let w = DispatchWorkItem(block: clear)
            self.clearWork = w
            DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: w)
        }
    }

    private func setArtwork(_ img: NSImage?) {
        DispatchQueue.global(qos: .utility).async {
            let accent = img?.accentColor
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: 0.35)) { self.artwork = img; self.artAccent = accent }
            }
        }
    }

    // MARK: Commands

    func playPause() { send("toggle", as: "playpause") }
    func next() { send("next", as: "next track") }
    func previous() { send("prev", as: "previous track") }
    func seek(to t: Double) {
        position = t
        positionDate = Date()
        send("seek \(t)", as: "set player position to \(t)")
    }
    /// Apple Music only: reads whether the current song is a favourite.
    func refreshFavorite() {
        guard sourceBundle == "com.apple.Music" else { favorited = nil; return }
        DispatchQueue.global(qos: .utility).async {
            let r = Self.osa("tell application \"Music\" to return favorited of current track")?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            DispatchQueue.main.async { self.favorited = r == "true" ? true : (r == "false" ? false : nil) }
        }
    }

    func toggleFavorite() {
        guard sourceBundle == "com.apple.Music", let f = favorited else { return }
        favorited = !f
        DispatchQueue.global(qos: .userInitiated).async {
            _ = Self.osa("tell application \"Music\" to set favorited of current track to \(!f)")
        }
    }

    func openSourceApp() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: sourceBundle) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }

    private func send(_ bridgeCmd: String, as appleScript: String) {
        if let h = bridgeIn, bridgeReady {
            h.write((bridgeCmd + "\n").data(using: .utf8)!)
            if bridgeCmd == "toggle" { isPlaying.toggle() }
            return
        }
        let app = sourceBundle == "com.spotify.client" ? "Spotify" : "Music"
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            _ = Self.osa("tell application \"\(app)\" to \(appleScript)")
            DispatchQueue.main.async { self?.pollAppleScript() }
        }
    }

    @discardableResult
    static func osa(_ src: String) -> String? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", src]
        let out = Pipe(); p.standardOutput = out; p.standardError = Pipe()
        do { try p.run() } catch { return nil }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return String(data: data, encoding: .utf8)
    }
}

extension NSImage {
    /// Dominant vivid color of the artwork (hue histogram weighted by saturation × brightness).
    /// Mostly grey / black-and-white covers get a neutral white instead of an invented color.
    var accentColor: Color? { accentHSB.map { Color(hue: $0.h, saturation: $0.s, brightness: $0.b) } }

    var accentHSB: (h: Double, s: Double, b: Double)? {
        guard let cg = cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let n = 32
        var px = [UInt8](repeating: 0, count: n * n * 4)
        guard let ctx = CGContext(data: &px, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .medium
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: n, height: n))

        let bins = 24
        var weight = [Double](repeating: 0, count: bins)
        var sSum = [Double](repeating: 0, count: bins)
        var bSum = [Double](repeating: 0, count: bins)
        var total = 0.0
        for i in 0..<(n * n) {
            let r = Double(px[i * 4]) / 255, g = Double(px[i * 4 + 1]) / 255, b = Double(px[i * 4 + 2]) / 255
            let mx = max(r, g, b), mn = min(r, g, b), delta = mx - mn
            let s = mx > 0 ? delta / mx : 0
            guard mx > 0.25, s > 0.28, delta > 0 else { continue }
            var h: Double
            if mx == r { h = (g - b) / delta } else if mx == g { h = 2 + (b - r) / delta } else { h = 4 + (r - g) / delta }
            h = (h / 6).truncatingRemainder(dividingBy: 1); if h < 0 { h += 1 }
            let w = s * s * mx
            let k = min(bins - 1, Int(h * Double(bins)))
            weight[k] += w; sSum[k] += s * w; bSum[k] += mx * w; total += w
        }
        // Too little vivid color in the cover → neutral.
        guard total > Double(n * n) * 0.005 else { return (0, 0, 0.92) }
        // Best hue = strongest bin plus its neighbours.
        var best = 0, bestScore = -1.0
        for k in 0..<bins {
            let sc = weight[k] + 0.5 * (weight[(k + bins - 1) % bins] + weight[(k + 1) % bins])
            if sc > bestScore { bestScore = sc; best = k }
        }
        let w = max(weight[best], 1e-6)
        let hue = (Double(best) + 0.5) / Double(bins)
        let sat = min(0.85, max(0.45, sSum[best] / w))
        let bri = max(0.85, bSum[best] / w)
        return (hue, sat, bri)
    }
}

// MARK: - Island state

final class IslandModel: ObservableObject {
    @Published var expanded = false
    @Published var peeking = false
    @Published var previewing = false
    @Published var tab = "music"            // "music" | "shelf" | "clipboard" | "timer"
    @Published var dropTargeted = false {
        didSet { if dropTargeted && !oldValue { onFileDragEnter?() } }
    }
    var onFileDragEnter: (() -> Void)?
    @Published var fileDragActive = false   // a Finder drag is hovering the notch
    @Published var metrics = NotchMetrics.measure(NotchMetrics.targetScreen(Prefs.shared))

    let np: NowPlaying
    let prefs: Prefs
    private var pending: Bool? = nil
    private var work: DispatchWorkItem?
    private var peekWork: DispatchWorkItem?
    private var previewWork: DispatchWorkItem?

    init(np: NowPlaying, prefs: Prefs) { self.np = np; self.prefs = prefs }

    var presented: Bool { expanded || peeking || previewing }
    var hud: SystemHUD { .shared }
    var battery: BatteryMonitor { .shared }
    var showingShelf: Bool { prefs.shelfEnabled && (tab == "shelf" || fileDragActive || dropTargeted) }
    var showingClipboard: Bool { prefs.clipboardEnabled && tab == "clipboard" && !showingShelf }
    var showingTimer: Bool { tab == "timer" && !showingShelf && !showingClipboard }
    var focusTimer: FocusTimer { .shared }
    var privacy: PrivacyMonitor { .shared }
    var airpods: AirPodsMonitor { .shared }
    var privacyDot: Bool { prefs.privacyEnabled && prefs.privacyDotPersistent && privacy.inUse }
    /// Short-lived system activity shown in the closed island (volume/brightness, charging…).
    var activity: String? {
        if presented { return nil }
        if hud.visible && prefs.hudEnabled { return "hud" }
        if airpods.showing && prefs.airpodsEnabled && airpods.connected != nil { return "airpods" }
        if privacy.flash != nil && prefs.privacyEnabled { return "privacy" }
        if battery.event != nil { return "battery" }
        return nil
    }
    var live: Bool { np.hasTrack && (np.isPlaying || prefs.showWhenPaused) }
    var notchHeight: CGFloat { max(18, metrics.height + prefs.notchHeightOffset) }

    /// Narrowest open island whose top row (tabs on the left, battery on the right) stays clear of
    /// the hardware notch, whatever its size (≈130 pt on a 13" Air with large text, ≈220 pt on a 16" Pro
    /// with "more space").
    var openMinWidth: CGFloat {
        let tabs = CGFloat(2 + (prefs.shelfEnabled ? 1 : 0) + (prefs.clipboardEnabled ? 1 : 0))
        let left = 22 + tabs * 28 + (tabs - 1) * 4 + 10
        let right: CGFloat = 22 + 78
        return notchWidth + 2 * max(left, right)
    }

    var geometry: IslandGeometry {
        let w = max(80, metrics.width + prefs.notchWidthOffset)
        let h = notchHeight
        let openW = max(w + 100, prefs.expandedWidth, openMinWidth)
        if presented && (showingShelf || showingClipboard || showingTimer) {
            return .init(bodyWidth: openW, height: h + 104,
                         ear: 12, bottomRadius: min(prefs.cornerRadius, 30))
        }
        if activity == "airpods" {
            return .init(bodyWidth: max(w + 150, 370), height: h + 60, ear: 10, bottomRadius: 24)
        }
        if let a = activity {
            return .init(bodyWidth: w + 2 * wingWidth(a), height: h, ear: 6, bottomRadius: prefs.closedRadius)
        }
        if presented {
            if np.hasTrack {
                return .init(bodyWidth: openW, height: h + prefs.expandedHeight,
                             ear: 12, bottomRadius: prefs.cornerRadius)
            }
            return .init(bodyWidth: max(w + 100, 340, openMinWidth), height: h + 62, ear: 12, bottomRadius: min(prefs.cornerRadius, 26))
        }
        if live { return .init(bodyWidth: w + prefs.liveExtraWidth + (privacyDot ? 16 : 0), height: h, ear: 6, bottomRadius: prefs.closedRadius) }
        if focusTimer.isActive { return .init(bodyWidth: w + 150 + (privacyDot ? 16 : 0), height: h, ear: 6, bottomRadius: prefs.closedRadius) }
        if privacyDot { return .init(bodyWidth: w + 40, height: h, ear: 6, bottomRadius: prefs.closedRadius) }
        return .init(bodyWidth: w, height: h, ear: 6, bottomRadius: prefs.closedRadius)
    }

    /// Debounced hover: quick to open, slower to close (delays from Settings).
    func setHovering(_ h: Bool) {
        if pending == h { return }
        pending = h
        work?.cancel()
        if h && prefs.openMode != "hover" { return }
        let w = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            if h { self.open() } else if self.expanded && !self.fileDragActive {
                self.expanded = false
                if self.prefs.defaultTab != "last" { self.tab = self.prefs.defaultTab }
            }
        }
        work = w
        DispatchQueue.main.asyncAfter(deadline: .now() + (h ? prefs.openDelay : prefs.closeDelay), execute: w)
    }

    func open() {
        guard !expanded else { return }
        peeking = false
        expanded = true
        if prefs.haptics { NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now) }
    }

    func endFileDrag() {
        fileDragActive = false
        pending = nil
    }

    /// Width of each side "wing" next to the notch for a closed-island activity.
    func wingWidth(_ a: String) -> CGFloat {
        if a == "hud" { return prefs.hudStyle == "barPercent" ? 124 : (prefs.hudStyle == "percent" ? 80 : 96) }
        return 118
    }
    var notchWidth: CGFloat { max(80, metrics.width + prefs.notchWidthOffset) }

    /// Opens straight on the shelf (file dragged onto the notch).
    func openShelf() {
        tab = "shelf"
        if !expanded { open() }
    }

    func peek() {
        guard prefs.peekOnChange, !expanded else { return }
        peekWork?.cancel()
        peeking = true
        let w = DispatchWorkItem { [weak self] in self?.peeking = false }
        peekWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + prefs.peekDuration, execute: w)
    }

    func preview() {
        previewWork?.cancel()
        previewing = true
        let w = DispatchWorkItem { [weak self] in self?.previewing = false }
        previewWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: w)
    }
}

// MARK: - Island views

struct BlurFade: ViewModifier {
    let hidden: Bool
    func body(content: Content) -> some View {
        content
            .blur(radius: hidden ? 10 : 0)
            .opacity(hidden ? 0 : 1)
            .scaleEffect(hidden ? 0.92 : 1, anchor: .top)
    }
}

struct EQBars: View {
    var playing: Bool
    var height: CGFloat
    var color: Color
    var reactive: Bool = true
    var count: Int = 4
    var barWidth: CGFloat = 3
    @ObservedObject private var meter = AudioMeter.shared
    private let freq: [Double] = [2.3, 3.4, 2.8, 3.9, 3.1, 2.6]
    private let phase: [Double] = [0, 1.3, 2.2, 0.6, 1.8, 2.7]
    private var n: Int { min(6, max(2, count)) }
    /// More bars than audio bands: neighbouring bars share a band, slightly damped.
    private func level(_ i: Int) -> CGFloat {
        let band = n <= 4 ? i : [0, 1, 1, 2, 3, 3][i]
        let damp: CGFloat = (n > 4 && [2, 5].contains(i)) ? 0.8 : 1
        return CGFloat(meter.levels[min(3, band)]) * damp
    }

    var body: some View {
        if reactive && playing && meter.active {
            HStack(alignment: .center, spacing: barWidth * 0.75) {
                ForEach(0..<n, id: \.self) { i in
                    Capsule().fill(color)
                        .frame(width: barWidth, height: max(barWidth, height * (0.18 + 0.82 * level(i))))
                }
            }
            .frame(height: height)
            .animation(.linear(duration: 0.06), value: meter.levels)
        } else {
            synthetic
        }
    }

    private var synthetic: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !playing)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: barWidth * 0.75) {
                ForEach(0..<n, id: \.self) { i in
                    let v = playing ? 0.3 + 0.7 * abs(sin(t * freq[i] + phase[i])) : 0.28
                    Capsule().fill(color).frame(width: barWidth, height: max(barWidth, height * CGFloat(v)))
                }
            }
            .frame(height: height)
        }
    }
}

extension Timer {
    /// Lets macOS fire the timer a bit late so it can group wake-ups with others (saves battery).
    @discardableResult func tolerant(_ t: TimeInterval) -> Timer { tolerance = t; return self }
}

struct Artwork: View {
    var image: NSImage?
    var accent: Color
    var body: some View {
        ZStack {
            if let img = image {
                Image(nsImage: img).resizable().scaledToFill()
            } else {
                LinearGradient(colors: [accent, accent.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "music.note").font(.system(size: 13, weight: .semibold)).foregroundColor(.white.opacity(0.9))
            }
        }
    }
}

/// Drop target + right-click menu. Left out when rendering README images (AppKit-backed, can't be drawn).
struct IslandInteractions: ViewModifier {
    @ObservedObject var model: IslandModel
    @ObservedObject var p: Prefs
    var enabled: Bool

    @ViewBuilder func body(content: Content) -> some View {
        if enabled {
            content
                .onDrop(of: [.fileURL], isTargeted: $model.dropTargeted) { providers in
                    guard p.shelfEnabled else { return false }
                    ShelfStore.loadURLs(from: providers) { urls in
                        withAnimation(p.spring) { ShelfStore.shared.add(urls); model.tab = "shelf" }
                    }
                    return true
                }
                .contextMenu {
                    if let rel = Updater.shared.available {
                        Button("Mettre à jour vers \(rel.version) et redémarrer") { Updater.shared.install() }
                        Divider()
                    }
                    Button("Réglages…") { (NSApp.delegate as? AppDelegate)?.openSettings() }
                    Button("Aperçu écran verrouillé") { (NSApp.delegate as? AppDelegate)?.lockScreen?.preview() }
                    Divider()
                    Button("Quitter Dynamic Island") { NSApp.terminate(nil) }
                }
        } else {
            content
        }
    }
}

struct IslandView: View {
    @Environment(\.snapshot) private var snapshot
    @ObservedObject var np: NowPlaying
    @ObservedObject var model: IslandModel
    @ObservedObject var p: Prefs
    @ObservedObject private var hud = SystemHUD.shared
    @ObservedObject private var battery = BatteryMonitor.shared
    @ObservedObject private var discretion = Discretion.shared
    @ObservedObject private var shelf = ShelfStore.shared
    @ObservedObject private var privacy = PrivacyMonitor.shared
    @ObservedObject private var airpods = AirPodsMonitor.shared
    @ObservedObject private var clipboard = ClipboardHistory.shared
    @ObservedObject private var focusTimer = FocusTimer.shared
    @State private var dragFrac: Double? = nil

    private var accent: Color {
        p.accentMode == "custom" ? Color(hex: p.customAccent) : (np.artAccent ?? Color(hex: "#FF4569"))
    }
    private var eqColor: Color {
        switch p.eqColorMode {
        case "white": return .white
        case "custom": return Color(hex: p.eqCustomColor)
        default: return accent
        }
    }
    private func eqBars(_ height: CGFloat) -> some View {
        EQBars(playing: np.isPlaying, height: height, color: eqColor, reactive: p.eqStyle == "audio",
               count: Int(p.eqBarCount), barWidth: p.eqBarWidth)
    }
    private var transition: AnyTransition {
        p.blurTransitions ? .modifier(active: BlurFade(hidden: true), identity: BlurFade(hidden: false)) : .opacity
    }
    private var hidden: Bool {
        if discretion.hidden && !model.presented { return true }
        return p.hideWhenIdle && !model.presented && !model.live && !focusTimer.isActive && model.activity == nil && !model.privacyDot
    }

    var body: some View {
        let g = model.geometry
        ZStack(alignment: .top) {
            NotchShape(ear: g.ear, bottomRadius: g.bottomRadius)
                .fill(Color(hex: p.islandColor))
                .overlay(
                    NotchShape(ear: g.ear, bottomRadius: g.bottomRadius)
                        .stroke(Color(hex: p.outlineColor).opacity(p.outline && model.presented ? p.outlineOpacity : 0),
                                lineWidth: p.outlineWidth)
                )
                .frame(width: g.totalWidth, height: g.height)
                .shadow(color: .black.opacity(p.shadow && model.presented ? p.shadowOpacity : 0), radius: p.shadowRadius, y: 10)
                .onTapGesture {
                    if p.openMode == "click" && !model.presented { model.open() }
                }

            content
                .frame(width: g.bodyWidth, height: g.height, alignment: .top)
                .clipShape(Rectangle())
        }
        .modifier(IslandInteractions(model: model, p: p, enabled: !snapshot))
        .opacity(hidden ? 0 : 1)
        .animation(p.spring, value: g)
        .animation(p.spring, value: model.presented)
        .animation(.easeInOut(duration: 0.25), value: hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }

    @ViewBuilder private var content: some View {
        let notchH = model.notchHeight
        if model.presented {
            if model.showingShelf {
                VStack(spacing: 0) {
                    header(notchH)
                    ShelfView(store: shelf, accent: accent, dropTargeted: model.dropTargeted,
                              dragging: model.fileDragActive || model.dropTargeted)
                }
                .transition(transition)
            } else if model.showingClipboard {
                VStack(spacing: 0) {
                    header(notchH)
                    ClipboardView(history: clipboard)
                }
                .transition(transition)
            } else if model.showingTimer {
                VStack(spacing: 0) {
                    header(notchH)
                    FocusTimerView(timer: focusTimer, accent: accent)
                }
                .transition(transition)
            } else if np.hasTrack { player(notchH).transition(transition) } else { emptyState(notchH).transition(transition) }
        } else if model.activity == "airpods", let d = airpods.connected {
            airpodsView(d, notchH).transition(transition)
        } else if let a = model.activity {
            activityView(a, notchH)
                .frame(height: notchH)
                .transition(transition)
        } else if model.live {
            HStack {
                if p.compactLayout == "artRight" { compactEQ(notchH) } else if p.compactLayout != "eqOnly" { compactArt(notchH) }
                Spacer()
                if p.compactLayout == "artRight" { compactArt(notchH) }
                else if p.compactLayout == "eqOnly" { compactEQ(notchH) }
                else if p.compactLayout == "artOnly" { if !np.isPlaying { pauseGlyph } }
                else { compactEQ(notchH) }
                if model.privacyDot { PrivacyDots(mic: privacy.micInUse, cam: privacy.camInUse) }
            }
            .padding(.horizontal, 12)
            .frame(height: notchH)
            .transition(transition)
        } else if focusTimer.isActive {
            HStack {
                Image(systemName: focusTimer.completedFlash ? "checkmark.circle.fill" : "timer")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(focusTimer.completedFlash ? Color(red: 0.2, green: 0.84, blue: 0.29) : accent)
                Spacer()
                Text(focusTimer.completedFlash ? "Terminé" : focusTimer.formattedRemaining)
                    .font(.system(size: 12, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundColor(focusTimer.completedFlash ? Color(red: 0.2, green: 0.84, blue: 0.29) : .white)
                    .contentTransition(.numericText())
                if model.privacyDot { PrivacyDots(mic: privacy.micInUse, cam: privacy.camInUse) }
            }
            .padding(.horizontal, 12)
            .frame(height: notchH)
            .transition(transition)
        } else if model.privacyDot {
            HStack {
                Spacer()
                PrivacyDots(mic: privacy.micInUse, cam: privacy.camInUse)
            }
            .padding(.horizontal, 10)
            .frame(height: notchH)
            .transition(.opacity)
        }
    }

    private func compactArt(_ notchH: CGFloat) -> some View {
        Artwork(image: np.artwork, accent: accent)
            .frame(width: notchH - 12, height: notchH - 12)
            .clipShape(RoundedRectangle(cornerRadius: p.compactArtworkCorner, style: .continuous))
    }
    @ViewBuilder private func compactEQ(_ notchH: CGFloat) -> some View {
        if p.eqStyle != "none" { eqBars(notchH * 0.42) } else if !np.isPlaying { pauseGlyph }
    }
    private var pauseGlyph: some View {
        Image(systemName: "pause.fill").font(.system(size: 10, weight: .bold)).foregroundColor(accent)
    }

    /// AirPods just connected: name + battery rings under the notch.
    private func airpodsView(_ d: AirPodsMonitor.Device, _ notchH: CGFloat) -> some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: notchH)
            HStack(spacing: 12) {
                Image(systemName: AirPodsMonitor.symbol(for: d.productID))
                    .font(.system(size: 26, weight: .regular))
                    .foregroundColor(.white)
                    .symbolEffect(.bounce, value: airpods.showing)
                VStack(alignment: .leading, spacing: 2) {
                    Text(d.name).font(.system(size: 13, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                    Text("Connectés").font(.system(size: 11)).foregroundColor(.white.opacity(0.5))
                }
                Spacer(minLength: 6)
                if let m = d.main, d.left == nil && d.right == nil {
                    LevelRing(level: m, label: "Batterie")
                } else {
                    LevelRing(level: d.left, label: "G")
                    LevelRing(level: d.right, label: "D")
                    if d.caseLevel != nil { LevelRing(level: d.caseLevel, label: "Boîtier") }
                }
            }
            .padding(.horizontal, 20)
            .frame(maxHeight: .infinity)
        }
    }

    private func player(_ notchH: CGFloat) -> some View {
        VStack(spacing: 0) {
            header(notchH).padding(.horizontal, -22)
            HStack(spacing: 13) {
                ZStack(alignment: .bottomTrailing) {
                    Artwork(image: np.artwork, accent: accent)
                        .frame(width: p.artworkSize, height: p.artworkSize)
                        .clipShape(RoundedRectangle(cornerRadius: p.artworkCorner, style: .continuous))
                        .shadow(color: accent.opacity(0.35), radius: 10, y: 4)
                    if p.showSourceIcon, let icon = np.sourceIcon {
                        Image(nsImage: icon).resizable().frame(width: 22, height: 22).offset(x: 6, y: 6)
                    }
                }
                .onTapGesture { np.openSourceApp() }
                .help("Ouvrir \(np.sourceName)")
                VStack(alignment: .leading, spacing: 3) {
                    Text(np.title.isEmpty ? "—" : np.title)
                        .font(.system(size: p.titleSize, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                    Text(np.artist.isEmpty ? np.sourceName : np.artist)
                        .font(.system(size: p.artistSize)).foregroundColor(.white.opacity(0.55)).lineLimit(1)
                }
                Spacer(minLength: 6)
                if p.eqStyle != "none" { eqBars(20) }
            }
            Spacer(minLength: 8)
            scrubber
            Spacer(minLength: 6)
            HStack(spacing: 34 * p.controlsScale) {
                control("backward.fill", 18 * p.controlsScale) { np.previous() }
                control(np.isPlaying ? "pause.fill" : "play.fill", 24 * p.controlsScale) { np.playPause() }
                control("forward.fill", 18 * p.controlsScale) { np.next() }
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 12)
    }

    private var scrubber: some View {
        let frac = dragFrac ?? (np.duration > 0 ? min(1, np.position / np.duration) : 0)
        return HStack(spacing: 10) {
            if p.showTimes { Text(fmt(frac * np.duration)).modifier(TimeLabel()) }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.16))
                    Capsule().fill(accent).frame(width: max(5, geo.size.width * CGFloat(frac)))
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
            if p.showTimes { Text("-" + fmt(max(0, np.duration - frac * np.duration))).modifier(TimeLabel()) }
        }
    }

    private func emptyState(_ notchH: CGFloat) -> some View {
        VStack(spacing: 6) {
            header(notchH).padding(.horizontal, -20)
            HStack(spacing: 10) {
                Image(systemName: "music.note").foregroundColor(.white.opacity(0.45))
                Text("Aucune lecture en cours").font(.system(size: 13, weight: .medium)).foregroundColor(.white.opacity(0.6))
                Spacer()
                TimelineView(.periodic(from: .now, by: 30)) { ctx in
                    Text(ctx.date, style: .time).font(.system(size: 13, weight: .semibold)).foregroundColor(.white)
                }
            }
        }
        .padding(.horizontal, 20)
    }

    /// Row level with the hardware notch: tabs on the left wing, battery on the right wing.
    private func header(_ notchH: CGFloat) -> some View {
        HStack(spacing: 4) {
            tabButton("music", "music.note")
            if p.shelfEnabled { tabButton("shelf", shelf.items.isEmpty ? "tray" : "tray.full.fill") }
            if p.clipboardEnabled { tabButton("clipboard", "doc.on.clipboard") }
            tabButton("timer", focusTimer.running ? "timer.circle.fill" : "timer")
            Spacer()
            if model.privacyDot { PrivacyDots(mic: privacy.micInUse, cam: privacy.camInUse).padding(.trailing, 6) }
            if model.showingClipboard && !clipboard.entries.isEmpty {
                Button { withAnimation(p.spring) { clipboard.clear() } } label: {
                    Text("Effacer").font(.system(size: 11, weight: .semibold)).foregroundColor(.white.opacity(0.6))
                }.buttonStyle(.plain)
            } else if model.showingShelf && !shelf.items.isEmpty {
                Button { withAnimation(p.spring) { shelf.clear() } } label: {
                    Text("Vider").font(.system(size: 11, weight: .semibold)).foregroundColor(.white.opacity(0.6))
                }.buttonStyle(.plain)
            } else if battery.hasBattery && p.batteryInHeader {
                HStack(spacing: 4) {
                    Text("\(battery.percent) %").font(.system(size: 11, weight: .semibold).monospacedDigit())
                    BatteryGlyph(percent: battery.percent, charging: battery.onAC, width: 22)
                }
                .foregroundColor(.white.opacity(0.75))
            }
        }
        .padding(.horizontal, 22)
        .frame(height: notchH)
    }

    private func tabButton(_ id: String, _ symbol: String) -> some View {
        Button { withAnimation(p.spring) { model.tab = id } } label: {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(model.tab == id ? 1 : 0.45))
                .frame(width: 28, height: 22)
                .background(Capsule().fill(Color.white.opacity(model.tab == id ? 0.16 : 0)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Closed-island wings: icon on the left of the notch, value on the right.
    @ViewBuilder private func activityView(_ a: String, _ notchH: CGFloat) -> some View {
        let wing = model.wingWidth(a)
        HStack(spacing: 0) {
            activityLeft(a).frame(width: wing - 14, alignment: .leading).padding(.leading, 14)
            Spacer(minLength: model.notchWidth)
            activityRight(a).frame(width: wing - 14, alignment: .trailing).padding(.trailing, 14)
        }
    }

    @ViewBuilder private func activityLeft(_ a: String) -> some View {
        if a == "privacy" {
            let cam = privacy.flash?.kind == "cam"
            HStack(spacing: 5) {
                Image(systemName: cam ? "video.fill" : "mic.fill").font(.system(size: 12, weight: .bold))
                Text(cam ? "Caméra" : "Micro").font(.system(size: 12, weight: .semibold))
            }
            .fixedSize()
            .foregroundColor(cam ? PrivacyDots.green : PrivacyDots.orange)
        } else if a == "hud" {
            Image(systemName: hudSymbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
                .contentTransition(.symbolEffect(.replace))
        } else {
            HStack(spacing: 5) {
                Image(systemName: battery.event == .low ? "battery.25percent" : "bolt.fill")
                    .font(.system(size: 12, weight: .bold))
                Text(battery.event == .low ? "Faible" : "Recharge").font(.system(size: 12, weight: .semibold))
            }
            .fixedSize()
            .foregroundColor(batteryTint)
        }
    }

    @ViewBuilder private func activityRight(_ a: String) -> some View {
        if a == "privacy" {
            Text(privacy.flash?.app.isEmpty == false ? privacy.flash!.app : "Actif")
                .font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.85))
                .lineLimit(1).truncationMode(.tail)
        } else if a == "hud" {
            let lvl = hud.muted ? 0 : hud.level
            let barColor: Color = p.hudColorMode == "accent" ? accent : .white
            HStack(spacing: 7) {
                if p.hudStyle != "percent" {
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.2))
                        Capsule().fill(barColor).frame(width: max(lvl == 0 ? 0 : 4, 62 * CGFloat(lvl)))
                    }
                    .frame(width: 62, height: 6)
                    .animation(.spring(response: 0.25, dampingFraction: 0.9), value: hud.level)
                }
                if p.hudStyle != "bar" {
                    Text("\(Int((lvl * 100).rounded()))")
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundColor(.white)
                        .contentTransition(.numericText())
                        .frame(minWidth: 22, alignment: .trailing)
                }
            }
            .fixedSize()
        } else {
            HStack(spacing: 5) {
                Text("\(battery.percent) %").font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundColor(batteryTint)
                BatteryGlyph(percent: battery.percent, charging: battery.event != .low, width: 24, tint: batteryTint)
            }
            .fixedSize()
        }
    }

    private var batteryTint: Color {
        battery.event == .low ? Color(red: 1, green: 0.27, blue: 0.23) : Color(red: 0.2, green: 0.84, blue: 0.29)
    }

    private var hudSymbol: String {
        if hud.kind == .brightness { return hud.level < 0.35 ? "sun.min.fill" : "sun.max.fill" }
        if hud.muted || hud.level == 0 { return "speaker.slash.fill" }
        if hud.level < 0.34 { return "speaker.wave.1.fill" }
        if hud.level < 0.67 { return "speaker.wave.2.fill" }
        return "speaker.wave.3.fill"
    }

    private func control(_ symbol: String, _ size: CGFloat, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 36, height: 30)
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

/// Orange = microphone in use, green = camera in use (same colours as iOS/macOS).
struct PrivacyDots: View {
    static let orange = Color(red: 1, green: 0.62, blue: 0.04)
    static let green = Color(red: 0.2, green: 0.84, blue: 0.29)
    var mic: Bool
    var cam: Bool
    var body: some View {
        HStack(spacing: 4) {
            if cam { Circle().fill(Self.green).frame(width: 7, height: 7) }
            if mic { Circle().fill(Self.orange).frame(width: 7, height: 7) }
        }
        .shadow(color: (cam ? Self.green : Self.orange).opacity(0.6), radius: 3)
    }
}

struct BatteryGlyph: View {
    var percent: Int
    var charging: Bool
    var width: CGFloat
    var tint: Color? = nil

    var body: some View {
        let h = width * 0.48
        let fill: Color = tint ?? (percent <= 20 && !charging ? Color(red: 1, green: 0.27, blue: 0.23)
                                   : charging ? Color(red: 0.2, green: 0.84, blue: 0.29) : .white)
        HStack(spacing: 1) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: h * 0.3, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.4), lineWidth: 1)
                RoundedRectangle(cornerRadius: h * 0.18, style: .continuous)
                    .fill(fill)
                    .frame(width: max(2, (width - 5) * CGFloat(min(100, max(0, percent))) / 100))
                    .padding(2)
            }
            .frame(width: width, height: h)
            RoundedRectangle(cornerRadius: 1).fill(Color.white.opacity(0.4)).frame(width: 1.5, height: h * 0.38)
        }
    }
}

struct TimeLabel: ViewModifier {
    func body(content: Content) -> some View {
        content.font(.system(size: 10.5, weight: .medium).monospacedDigit())
            .foregroundColor(.white.opacity(0.45)).frame(minWidth: 34)
    }
}

struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.82 : 1)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Settings window

struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double = 1
    var format: (Double) -> String = { String(format: "%.0f pt", $0) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(format(value)).monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: $value, in: range, step: step)
        }
    }
}

// MARK: - Panel

final class SafeAreaFreeHostingView<Content: View>: NSHostingView<Content> {
    override var safeAreaInsets: NSEdgeInsets { NSEdgeInsetsZero }

    /// Called as soon as a file/folder drag enters the island, and with the files on drop.
    var onFileDragEnter: (() -> Void)?
    var onFilesDropped: (([URL]) -> Void)?

    func enableFileDrops() { registerForDraggedTypes([.fileURL]) }

    private func fileURLs(_ s: NSDraggingInfo) -> [URL] {
        s.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    }
    override func draggingEntered(_ s: NSDraggingInfo) -> NSDragOperation {
        let op = super.draggingEntered(s)
        if s.draggingPasteboard.types?.contains(.fileURL) == true {
            dlog("island draggingEntered")
            onFileDragEnter?()
            return op.isEmpty ? .copy : op
        }
        return op
    }
    override func draggingUpdated(_ s: NSDraggingInfo) -> NSDragOperation {
        let op = super.draggingUpdated(s)
        return op.isEmpty && s.draggingPasteboard.types?.contains(.fileURL) == true ? .copy : op
    }
    override func performDragOperation(_ s: NSDraggingInfo) -> Bool {
        if super.performDragOperation(s) { return true }
        let urls = fileURLs(s)
        guard !urls.isEmpty else { return false }
        onFilesDropped?(urls)
        return true
    }
}

/// Small debug trace for drag detection: ~/Library/Logs/DynamicIsland.log
func dlog(_ s: String) {
    let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/DynamicIsland.log")
    let line = "\(Date()) \(s)\n"
    if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); try? h.close() }
    else { try? line.write(to: url, atomically: true, encoding: .utf8) }
}

final class IslandPanel: NSPanel {
    static let size = NSSize(width: 760, height: 320)
    static let normalLevel = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()) + 1)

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
        level = Self.normalLevel
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        acceptsMouseMovedEvents = true
        ignoresMouseEvents = true
        contentView = content
    }
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func place(on screen: NSScreen) {
        let f = screen.frame
        setFrame(NSRect(x: f.midX - Self.size.width / 2, y: f.maxY - Self.size.height,
                        width: Self.size.width, height: Self.size.height), display: true)
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    let prefs = Prefs.shared
    let np = NowPlaying()
    lazy var model = IslandModel(np: np, prefs: prefs)
    var panel: IslandPanel!
    var statusItem: NSStatusItem?
    var settingsWindow: NSWindow?
    var lockScreen: LockScreenController?
    var monitors: [Any] = []
    var catcher: DropCatcherPanel?
    var dragEndTimer: Timer?
    var bag = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let host = SafeAreaFreeHostingView(rootView: IslandView(np: np, model: model, p: prefs))
        host.frame = NSRect(origin: .zero, size: IslandPanel.size)
        host.autoresizingMask = [.width, .height]
        host.enableFileDrops()
        host.onFileDragEnter = { [weak self] in self?.beginFileDrag() }
        host.onFilesDropped = { [weak self] urls in
            guard let self = self, self.prefs.shelfEnabled else { return }
            withAnimation(self.prefs.spring) { ShelfStore.shared.add(urls); self.model.tab = "shelf" }
        }
        panel = IslandPanel(content: host)
        relayout()
        panel.orderFrontRegardless()

        np.start(mode: prefs.source)
        lockScreen = LockScreenController(np: np, prefs: prefs)
        installMouseMonitors()
        updateStatusItem()
        startExtras()
        Updater.shared.start()
        Updater.shared.$available.receive(on: RunLoop.main).sink { [weak self] _ in self?.refreshUpdateMenuItem() }.store(in: &bag)
        if Updater.shared.updatedFrom != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.openSettings() }
        }
        model.onFileDragEnter = { [weak self] in self?.beginFileDrag() }
        // Debug hook: applies a theme, or exports/imports settings to/from a path ("export:/x.json", "import:/x.json").
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name("com.edgar.dynamicisland.selftest.prefs"),
                                                            object: nil, queue: .main) { [weak self] n in
            guard let self = self, let arg = n.object as? String else { return }
            if arg.hasPrefix("export:") {
                try? self.prefs.exportData()?.write(to: URL(fileURLWithPath: String(arg.dropFirst(7))))
                dlog("selftest export done")
            } else if arg.hasPrefix("import:") {
                let n = (try? Data(contentsOf: URL(fileURLWithPath: String(arg.dropFirst(7))))).map { self.prefs.importData($0) } ?? -1
                dlog("selftest import \(n)")
            } else {
                self.prefs.applyTheme(arg)
                dlog("selftest theme \(arg) width=\(self.prefs.expandedWidth) outline=\(self.prefs.outline) eq=\(self.prefs.eqBarCount)")
            }
        }
        // Debug hook: renders the README images into the folder given as object.
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name("com.edgar.dynamicisland.selftest.render"),
                                                            object: nil, queue: .main) { [weak self] n in
            guard let self = self, let dir = n.object as? String else { return }
            MainActor.assumeIsolated { Snapshots.render(app: self, to: dir) }
        }
        // Debug hook: writes the state of the monitors to the log.
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name("com.edgar.dynamicisland.selftest.matrix"),
                                                            object: nil, queue: .main) { [weak self] n in
            guard let self, let dir = n.object as? String else { return }
            MainActor.assumeIsolated { Snapshots.renderMatrix(app: self, to: dir) }
        }
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name("com.edgar.dynamicisland.selftest.dump"),
                                                            object: nil, queue: .main) { [weak self] _ in
            guard let self = self else { return }
            let c = ClipboardHistory.shared.entries.map { $0.text.map { "text:\($0.prefix(20))" } ?? ($0.files.isEmpty ? "image" : "files") }
            dlog("dump clip=\(c) mic=\(PrivacyMonitor.shared.micInUse) apps=\(PrivacyMonitor.shared.micApps) cam=\(PrivacyMonitor.shared.camInUse) flash=\(String(describing: PrivacyMonitor.shared.flash)) pods=\(String(describing: AirPodsMonitor.shared.connected)) activity=\(self.model.activity ?? "-") width=\(self.model.geometry.bodyWidth) ax=\(AXIsProcessTrusted()) hudGranted=\(SystemHUD.shared.accessibilityGranted) intercepting=\(SystemHUD.shared.intercepting) hudPrefs=\(self.prefs.hudEnabled)/\(self.prefs.hudReplace)")
        }
        // Debug hook: simulates dropping a file on the island (same code path as a real drop).
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name("com.edgar.dynamicisland.selftest.drop"),
                                                            object: nil, queue: .main) { [weak self] n in
            guard let self = self, let path = n.object as? String else { return }
            self.beginFileDrag()
            (self.panel.contentView as? SafeAreaFreeHostingView<IslandView>)?.onFilesDropped?([URL(fileURLWithPath: path)])
            dlog("selftest drop \(path) -> shelf count=\(ShelfStore.shared.items.count) level=\(self.panel.level.rawValue) ignores=\(self.panel.ignoresMouseEvents) tab=\(self.model.tab) expanded=\(self.model.expanded)")
        }

        prefs.$source.dropFirst().removeDuplicates().sink { [weak self] m in self?.np.start(mode: m) }.store(in: &bag)
        prefs.$screenChoice.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.relayout() } }.store(in: &bag)
        prefs.$showMenuBarIcon.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.updateStatusItem() } }.store(in: &bag)
        np.$trackChanges.dropFirst().sink { [weak self] _ in self?.model.peek() }.store(in: &bag)
        prefs.$appFilter.sink { [weak self] f in self?.np.appFilter = f }.store(in: &bag)
        prefs.$eqSub.combineLatest(prefs.$eqLow, prefs.$eqMid, prefs.$eqPres).combineLatest(prefs.$eqAir)
            .sink { a, air in AudioMeter.shared.setCurve([a.0, a.1, a.2, a.3, air]) }.store(in: &bag)
        LyricsStore.shared.attach(np: np, prefs: prefs)
        // Capture the sound only while music plays and the reactive equalizer is chosen.
        // …and not while the displays sleep: nobody sees the bars.
        let ws = NSWorkspace.shared.notificationCenter
        let screensAwake = ws.publisher(for: NSWorkspace.screensDidSleepNotification).map { _ in false }
            .merge(with: ws.publisher(for: NSWorkspace.screensDidWakeNotification).map { _ in true })
            .prepend(true)
        np.$isPlaying.combineLatest(prefs.$eqStyle, screensAwake)
            .debounce(for: .seconds(0.4), scheduler: RunLoop.main)
            .sink { playing, eq, awake in
                if playing && eq == "audio" && awake { AudioMeter.shared.start() } else { AudioMeter.shared.stop() }
            }.store(in: &bag)

        NotificationCenter.default.addObserver(self, selector: #selector(relayout),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return false
    }

    @objc func relayout() {
        guard let screen = NotchMetrics.targetScreen(prefs) else { return }
        model.metrics = NotchMetrics.measure(screen)
        panel.place(on: screen)
        placeCatcher(on: screen)
    }

    /// Invisible drop zone over the hardware notch (+ a little margin each side).
    func placeCatcher(on screen: NSScreen) {
        if catcher == nil {
            let c = DropCatcherPanel()
            c.catcher.onEnter = { [weak self] in self?.beginFileDrag() }
            c.catcher.onDrop = { [weak self] urls in
                guard let self = self else { return }
                withAnimation(self.prefs.spring) { ShelfStore.shared.add(urls); self.model.tab = "shelf" }
            }
            catcher = c
        }
        let f = screen.frame
        let w = max(120, model.metrics.width) + 30
        let h = max(24, model.notchHeight)
        catcher?.setFrame(NSRect(x: f.midX - w / 2, y: f.maxY - h, width: w, height: h), display: true)
        if prefs.shelfEnabled { catcher?.orderFrontRegardless() } else { catcher?.orderOut(nil) }
    }

    /// A file is being dragged onto the notch: open the island on the shelf and propose the drop.
    func beginFileDrag() {
        guard prefs.shelfEnabled, prefs.shelfOpenOnDrag, !model.fileDragActive else { return }
        dlog("beginFileDrag")
        model.fileDragActive = true
        // Windows above the drag layer (the island normally sits at shielding level) can't be drop
        // targets, so the drop would land in the window underneath. Lower it for the drag.
        panel.level = .popUpMenu
        panel.ignoresMouseEvents = false
        panel.orderFrontRegardless()
        if prefs.haptics { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
        withAnimation(prefs.spring) { model.openShelf() }
        // The drag ends when the mouse button is released (dropped anywhere or cancelled).
        dragEndTimer?.invalidate()
        dragEndTimer = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { [weak self] t in
            guard !CGEventSource.buttonState(.combinedSessionState, button: .left) else { return }
            t.invalidate()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                guard let self = self else { return }
                withAnimation(self.prefs.spring) { self.model.endFileDrag() }
                self.panel.level = IslandPanel.normalLevel
                dlog("endFileDrag")
                self.trackMouse()
            }
        }
    }

    /// Volume/brightness HUD, battery, discretion and shelf — wired to the settings.
    func startExtras() {
        let hud = SystemHUD.shared, bat = BatteryMonitor.shared, disc = Discretion.shared
        disc.np = np
        disc.screen = { [weak self] in self.flatMap { NotchMetrics.targetScreen($0.prefs) } }
        prefs.$hudEnabled.sink { hud.enabled = $0 }.store(in: &bag)
        prefs.$shelfEnabled.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.relayout() } }.store(in: &bag)
        prefs.$hudReplace.sink { hud.replaceSystemHUD = $0 }.store(in: &bag)
        prefs.$batteryOnPlug.sink { bat.showOnPlug = $0 }.store(in: &bag)
        prefs.$batteryLow.sink { bat.lowAlert = $0 }.store(in: &bag)
        prefs.$batteryLowLevel.sink { bat.lowThreshold = Int($0) }.store(in: &bag)
        prefs.$hideFullscreen.sink { disc.hideInFullscreen = $0; disc.check() }.store(in: &bag)
        prefs.$fullscreenOnlyMedia.sink { disc.onlyWhenMedia = $0; disc.check() }.store(in: &bag)
        prefs.$hideFromCapture.sink { [weak self] h in
            self?.panel.sharingType = h ? .none : .readOnly
        }.store(in: &bag)
        hud.start()
        // Ask once for Accessibility, needed to take over the volume/brightness keys.
        if prefs.hudEnabled && prefs.hudReplace && !AXIsProcessTrusted()
            && !UserDefaults.standard.bool(forKey: "axPrompted") {
            UserDefaults.standard.set(true, forKey: "axPrompted")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { hud.requestAccessibility() }
        }
        bat.start()
        let priv = PrivacyMonitor.shared, clip = ClipboardHistory.shared, pods = AirPodsMonitor.shared
        prefs.$privacyEnabled.sink { priv.enabled = $0 }.store(in: &bag)
        prefs.$clipboardEnabled.sink { on in clip.enabled = on; if !on { clip.clear() } }.store(in: &bag)
        prefs.$airpodsEnabled.sink { pods.enabled = $0 }.store(in: &bag)
        prefs.$airpodsDuration.sink { pods.duration = $0 }.store(in: &bag)
        prefs.$clipboardLimit.sink { clip.limit = Int($0) }.store(in: &bag)
        prefs.$hudDuration.sink { hud.hideAfter = $0 }.store(in: &bag)
        prefs.$hudSteps.sink { hud.steps = Float($0) }.store(in: &bag)
        prefs.$chargeDuration.sink { bat.chargeDuration = $0 }.store(in: &bag)
        priv.start()
        clip.start()
        pods.start()
        priv.objectWillChange.merge(with: pods.objectWillChange)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.model.objectWillChange.send() }
            .store(in: &bag)
        disc.start()
        // Re-layout the island when a HUD/battery wing appears or disappears.
        hud.objectWillChange.merge(with: bat.objectWillChange, disc.objectWillChange)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.model.objectWillChange.send() }
            .store(in: &bag)
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification,
                                                          object: nil, queue: .main) { _ in disc.check() }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification,
                                                          object: nil, queue: .main) { _ in disc.check() }
    }

    private var dragPasteCount = NSPasteboard(name: .drag).changeCount

    /// Detects a file being dragged from the Finder towards the notch and opens the shelf for it.
    func trackFileDrag(_ e: NSEvent) {
        switch e.type {
        case .leftMouseDown:
            dragPasteCount = NSPasteboard(name: .drag).changeCount
        case .leftMouseUp:
            break
        case .leftMouseDragged:
            guard prefs.shelfEnabled, prefs.shelfOpenOnDrag, !model.fileDragActive,
                  let screen = NotchMetrics.targetScreen(prefs) else { return }
            guard dragHasFiles else { return }
            // Generous zone: the area the open island will cover, plus a margin, so the shelf is
            // already open when the file reaches the notch.
            let f = screen.frame
            let w = max(CGFloat(prefs.expandedWidth), model.geometry.totalWidth) + 120
            let h = model.notchHeight + 150
            let zone = NSRect(x: f.midX - w / 2, y: f.maxY - h, width: w, height: h)
            let inZone = zone.contains(NSEvent.mouseLocation)
            if inZone { beginFileDrag() }
        default: break
        }
    }

    func installMouseMonitors() {
        // Double-click on the notch opens Calendar.
        if let l = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown, handler: { [weak self] e in
            if e.clickCount == 2 { self?.openCalendarIfOnNotch() }
            return e
        }) {
            monitors.append(l)
        }
        let dragMask: NSEvent.EventTypeMask = [.leftMouseDown, .leftMouseUp, .leftMouseDragged]
        if let g = NSEvent.addGlobalMonitorForEvents(matching: dragMask, handler: { [weak self] e in self?.trackFileDrag(e) }) {
            monitors.append(g)
        }
        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        if let g = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in self?.trackMouse() }) {
            monitors.append(g)
        }
        if let l = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] e in self?.trackMouse(); return e }) {
            monitors.append(l)
        }
    }

    /// Opens Calendar when the pointer is on the notch itself (not the rest of the open island).
    func openCalendarIfOnNotch() {
        guard let screen = NotchMetrics.targetScreen(prefs) else { return }
        let f = screen.frame
        let w = model.notchWidth, h = model.notchHeight
        // One extra point so the very top edge of the screen counts.
        let notch = NSRect(x: f.midX - w / 2, y: f.maxY - h, width: w, height: h + 1)
        guard notch.contains(NSEvent.mouseLocation),
              let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }

    /// True while the left button is held and the drag pasteboard holds files from a new drag.
    var isDraggingFiles: Bool {
        CGEventSource.buttonState(.combinedSessionState, button: .left) && dragHasFiles
    }

    /// A new drag started since the last mouse-down and it carries files/folders.
    /// Only the pasteboard *types* are checked: reading another app's drag content is not allowed.
    var dragHasFiles: Bool {
        let pb = NSPasteboard(name: .drag)
        guard pb.changeCount != dragPasteCount, let types = pb.types else { return false }
        return types.contains(.fileURL) || types.contains(NSPasteboard.PasteboardType("NSFilenamesPboardType"))
    }

    func trackMouse() {
        guard let screen = NotchMetrics.targetScreen(prefs) else { return }
        let g = model.geometry
        let f = screen.frame
        var r = NSRect(x: f.midX - g.totalWidth / 2, y: f.maxY - g.height, width: g.totalWidth, height: g.height)
        if !model.presented { r = r.insetBy(dx: -8, dy: 0); r.origin.y -= 6; r.size.height += 6 }
        var inside = r.contains(NSEvent.mouseLocation)
        if inside && !model.fileDragActive && prefs.shelfEnabled && isDraggingFiles { beginFileDrag() }
        if Discretion.shared.hidden && !model.presented { inside = false }
        if model.fileDragActive { inside = true }
        if panel.ignoresMouseEvents == inside { panel.ignoresMouseEvents = !inside }
        model.setHovering(inside)
    }

    func updateStatusItem() {
        if !prefs.showMenuBarIcon {
            if let s = statusItem { NSStatusBar.system.removeStatusItem(s) }
            statusItem = nil
            return
        }
        guard statusItem == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "capsule.fill", accessibilityDescription: "Dynamic Island")
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Dynamic Island", action: nil, keyEquivalent: ""))
        menu.addItem(.separator())
        let settings = NSMenuItem(title: "Réglages…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quitter", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        item.menu = menu
        statusItem = item
        refreshUpdateMenuItem()
    }

    /// "Mettre à jour vers x.y.z…" at the top of the menu-bar menu while an update is available.
    func refreshUpdateMenuItem() {
        guard let menu = statusItem?.menu else { return }
        while let old = menu.item(withTag: 4242) { menu.removeItem(old) }
        guard let rel = Updater.shared.available else { return }
        let up = NSMenuItem(title: "Mettre à jour vers \(rel.version) et redémarrer", action: #selector(installUpdate), keyEquivalent: "")
        up.target = self
        up.tag = 4242
        up.image = NSImage(systemSymbolName: "arrow.down.circle.fill", accessibilityDescription: nil)
        let sep = NSMenuItem.separator()
        sep.tag = 4242
        menu.insertItem(up, at: 2)
        menu.insertItem(sep, at: 3)
    }

    @objc func installUpdate() { Updater.shared.install() }

    @objc func openSettings() {
        if settingsWindow == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 960, height: 700),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            // An empty unified toolbar makes the title bar taller, so the red/yellow/green buttons sit
            // inside the sidebar panel with some room (like Apple's own settings windows).
            w.toolbar = NSToolbar(identifier: "settings")
            w.toolbarStyle = .unified
            w.titlebarSeparatorStyle = .none
            w.appearance = NSAppearance(named: .darkAqua)
            w.isMovableByWindowBackground = true
            w.isOpaque = false
            w.backgroundColor = .clear   // the SwiftUI backdrop draws the glass (or the blue)
            w.title = "Réglages — Dynamic Island"
            w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: SettingsView(p: prefs, np: np, model: model, lockPreview: { [weak self] in self?.lockScreen?.preview() }))
            w.center()
            settingsWindow = w
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        if let w = settingsWindow, let b = w.standardWindowButton(.closeButton), let sv = b.superview {
            let r = sv.convert(b.frame, to: nil)
            dlog("settings close button: x=\(Int(r.minX)) top=\(Int(w.frame.height - r.maxY)) size=\(Int(r.width))")
        }
    }

    @objc func quit() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
