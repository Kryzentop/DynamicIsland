import AppKit
import CoreAudio
import AudioToolbox
import IOKit.ps
import Combine

// MARK: - System volume (Core Audio, default output device)

enum SystemVolume {
    static func defaultDevice() -> AudioObjectID? {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        var dev = AudioObjectID(0)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &dev) == noErr,
              dev != 0 else { return nil }
        return dev
    }

    private static func volumeAddr() -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                                   mScope: kAudioDevicePropertyScopeOutput,
                                   mElement: kAudioObjectPropertyElementMain)
    }
    private static func muteAddr() -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyMute,
                                   mScope: kAudioDevicePropertyScopeOutput,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    static func get() -> Float? {
        guard let dev = defaultDevice() else { return nil }
        var addr = volumeAddr()
        guard AudioObjectHasProperty(dev, &addr) else { return nil }
        var v = Float32(0)
        var size = UInt32(MemoryLayout<Float32>.size)
        guard AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &v) == noErr else { return nil }
        return v
    }

    static func set(_ value: Float) {
        guard let dev = defaultDevice() else { return }
        var addr = volumeAddr()
        var v = Float32(max(0, min(1, value)))
        AudioObjectSetPropertyData(dev, &addr, 0, nil, UInt32(MemoryLayout<Float32>.size), &v)
    }

    static func isMuted() -> Bool {
        guard let dev = defaultDevice() else { return false }
        var addr = muteAddr()
        guard AudioObjectHasProperty(dev, &addr) else { return false }
        var m = UInt32(0)
        var size = UInt32(MemoryLayout<UInt32>.size)
        AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &m)
        return m != 0
    }

    static func setMuted(_ on: Bool) {
        guard let dev = defaultDevice() else { return }
        var addr = muteAddr()
        guard AudioObjectHasProperty(dev, &addr) else { return }
        var m = UInt32(on ? 1 : 0)
        AudioObjectSetPropertyData(dev, &addr, 0, nil, UInt32(MemoryLayout<UInt32>.size), &m)
    }
}

// MARK: - Built-in display brightness (private DisplayServices, also linked by Alcove)

enum DisplayBrightness {
    private typealias GetFn = @convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetFn = @convention(c) (UInt32, Float) -> Int32
    private static let lib = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
    private static let getFn: GetFn? = lib.flatMap { dlsym($0, "DisplayServicesGetBrightness") }.map { unsafeBitCast($0, to: GetFn.self) }
    private static let setFn: SetFn? = lib.flatMap { dlsym($0, "DisplayServicesSetBrightness") }.map { unsafeBitCast($0, to: SetFn.self) }

    static var builtinDisplay: CGDirectDisplayID? {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(16, &ids, &count) == .success else { return nil }
        return ids.prefix(Int(count)).first(where: { CGDisplayIsBuiltin($0) != 0 })
    }

    static func get() -> Float? {
        guard let f = getFn, let d = builtinDisplay else { return nil }
        var v: Float = 0
        return f(d, &v) == 0 ? v : nil
    }

    static func set(_ value: Float) {
        guard let f = setFn, let d = builtinDisplay else { return }
        _ = f(d, max(0, min(1, value)))
    }
}

// MARK: - HUD state + media-key interception

final class SystemHUD: ObservableObject {
    static let shared = SystemHUD()

    enum Kind { case volume, brightness }
    @Published private(set) var kind: Kind = .volume
    @Published private(set) var level: Double = 0
    @Published private(set) var muted = false
    @Published var visible = false
    @Published private(set) var intercepting = false
    @Published private(set) var accessibilityGranted = AXIsProcessTrusted()

    var enabled = true
    var replaceSystemHUD = true
    var hideAfter: Double = 1.6
    var steps: Float = 16

    private var hideWork: DispatchWorkItem?
    private var tap: CFMachPort?
    private var pollTimer: Timer?
    private var lastVolume: Float = -1
    private var lastMuted = false
    private var ownChangeUntil = Date.distantPast

    func start() {
        lastVolume = SystemVolume.get() ?? -1
        lastMuted = SystemVolume.isMuted()
        // Shows the HUD when the volume changes from elsewhere (Control Center, keyboard without tap…).
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.pollVolume() }.tolerant(0.05)
        Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.ensureTap() }.tolerant(1)
        ensureTap()
    }

    /// Opens the Accessibility prompt / pane (needed to swallow the media keys).
    func requestAccessibility() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
    }

    private func ensureTap() {
        accessibilityGranted = AXIsProcessTrusted()
        let want = enabled && replaceSystemHUD && accessibilityGranted
        if want && tap == nil { createTap() }
        if !want, let t = tap {
            CGEvent.tapEnable(tap: t, enable: false)
            tap = nil
        }
        intercepting = tap != nil
    }

    private func createTap() {
        let mask: CGEventMask = (1 << 14) | (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        let me = Unmanaged.passUnretained(self).toOpaque()
        dlog("hud createTap")
        guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                        eventsOfInterest: mask, callback: { _, type, event, refcon in
            guard let refcon = refcon else { return Unmanaged.passUnretained(event) }
            let hud = Unmanaged<SystemHUD>.fromOpaque(refcon).takeUnretainedValue()
            return hud.handle(type: type, event: event)
        }, userInfo: me) else { dlog("hud tapCreate FAILED"); return }
        let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
        CGEvent.tapEnable(tap: t, enable: true)
        tap = t
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let t = tap { CGEvent.tapEnable(tap: t, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        guard enabled && replaceSystemHUD else { return Unmanaged.passUnretained(event) }

        if type.rawValue == 14, let ns = NSEvent(cgEvent: event), ns.subtype.rawValue == 8 {
            let code = (ns.data1 & 0xFFFF0000) >> 16
            let flags = ns.data1 & 0xFFFF
            let down = ((flags & 0xFF00) >> 8) == 0xA
            let fine = ns.modifierFlags.contains(.option) && ns.modifierFlags.contains(.shift)
            if down { DispatchQueue.main.async { dlog("tap media key code=\(code)") } }
            switch code {
            case 0, 1, 7:   // sound up / down / mute
                guard SystemVolume.get() != nil else { break }
                if down { DispatchQueue.main.async { self.volumeKey(code, fine: fine) } }
                return nil
            case 2, 3:      // brightness up / down
                guard DisplayBrightness.get() != nil else { break }
                if down { DispatchQueue.main.async { self.brightnessKey(up: code == 2, fine: fine) } }
                return nil
            default: break
            }
        }
        if type == .keyDown || type == .keyUp {
            let kc = event.getIntegerValueField(.keyboardEventKeycode)
            if kc == 144 || kc == 145, DisplayBrightness.get() != nil {   // brightness keys on some keyboards
                if type == .keyDown { DispatchQueue.main.async { self.brightnessKey(up: kc == 144, fine: false) } }
                return nil
            }
        }
        return Unmanaged.passUnretained(event)
    }

    private func volumeKey(_ code: Int, fine: Bool) {
        let step: Float = fine ? 1 / (steps * 4) : 1 / steps
        var v = SystemVolume.get() ?? 0
        var m = SystemVolume.isMuted()
        switch code {
        case 7: m.toggle(); SystemVolume.setMuted(m)
        case 0:
            if m { m = false; SystemVolume.setMuted(false) }
            v = min(1, (v / step).rounded() * step + step); SystemVolume.set(v)
        default:
            v = max(0, (v / step).rounded() * step - step); SystemVolume.set(v)
            if v == 0 { m = true; SystemVolume.setMuted(true) } else if m { m = false; SystemVolume.setMuted(false) }
        }
        ownChangeUntil = Date().addingTimeInterval(0.4)
        lastVolume = v; lastMuted = m
        show(.volume, level: Double(v), muted: m)
    }

    private func brightnessKey(up: Bool, fine: Bool) {
        let step: Float = fine ? 1 / (steps * 4) : 1 / steps
        var b = DisplayBrightness.get() ?? 0.5
        b = up ? min(1, (b / step).rounded() * step + step) : max(0, (b / step).rounded() * step - step)
        DisplayBrightness.set(b)
        show(.brightness, level: Double(b), muted: false)
    }

    private func pollVolume() {
        guard enabled, Date() > ownChangeUntil, let v = SystemVolume.get() else { return }
        let m = SystemVolume.isMuted()
        if lastVolume >= 0, abs(v - lastVolume) > 0.004 || m != lastMuted {
            show(.volume, level: Double(v), muted: m)
        }
        lastVolume = v; lastMuted = m
    }

    func show(_ k: Kind, level l: Double, muted m: Bool) {
        guard enabled else { return }
        kind = k; level = l; muted = m
        if !visible { visible = true }
        hideWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.visible = false }
        hideWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + hideAfter, execute: w)
    }
}

// MARK: - Battery

final class BatteryMonitor: ObservableObject {
    static let shared = BatteryMonitor()

    enum Event { case charging, low, full }
    @Published private(set) var percent = 100
    @Published private(set) var charging = false
    @Published private(set) var onAC = true
    @Published private(set) var hasBattery = false
    @Published private(set) var event: Event? = nil

    var showOnPlug = true
    var lowAlert = true
    var lowThreshold = 20
    var chargeDuration: Double = 3.2

    private var started = false
    private var eventWork: DispatchWorkItem?
    private var lowAlerted = false

    func start() {
        refresh(initial: true)
        if let src = IOPSNotificationCreateRunLoopSource({ _ in
            DispatchQueue.main.async { BatteryMonitor.shared.refresh(initial: false) }
        }, nil)?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), src, .defaultMode)
        }
        Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in BatteryMonitor.shared.refresh(initial: false) }.tolerant(5)
    }

    func refresh(initial: Bool) {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return }
        var found = false
        for ps in list {
            guard let d = IOPSGetPowerSourceDescription(info, ps)?.takeUnretainedValue() as? [String: Any],
                  (d[kIOPSTypeKey] as? String) == kIOPSInternalBatteryType else { continue }
            found = true
            let cur = d[kIOPSCurrentCapacityKey] as? Int ?? 0
            let max = d[kIOPSMaxCapacityKey] as? Int ?? 100
            let pct = max > 0 ? Int((Double(cur) / Double(max) * 100).rounded()) : cur
            let ac = (d[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
            let chg = d[kIOPSIsChargingKey] as? Bool ?? false
            let wasAC = onAC
            percent = pct; onAC = ac; charging = chg
            if !initial {
                if ac && !wasAC && showOnPlug { fire(.charging, duration: chargeDuration) }
                if !ac && pct <= lowThreshold && !lowAlerted && lowAlert { lowAlerted = true; fire(.low, duration: 4) }
            }
            if ac || pct > lowThreshold + 2 { lowAlerted = false }
        }
        hasBattery = found
    }

    func fire(_ e: Event, duration: Double) {
        event = e
        eventWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.event = nil }
        eventWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: w)
    }
}

// MARK: - Discretion (hide in full-screen)

final class Discretion: ObservableObject {
    static let shared = Discretion()
    @Published private(set) var hidden = false

    var hideInFullscreen = true
    var onlyWhenMedia = true
    weak var np: NowPlaying?
    var screen: () -> NSScreen? = { NSScreen.main }

    func start() {
        // App switches and Space changes call check() right away; the timer only catches the rest.
        Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.check() }.tolerant(0.5)
    }

    func check() {
        var h = false
        if hideInFullscreen, let screen = screen(), let front = NSWorkspace.shared.frontmostApplication,
           front.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            // Cheap tests first: the window list (an expensive WindowServer call) is only read
            // when the answer could actually hide the island.
            var candidate = !onlyWhenMedia
            if onlyWhenMedia, let np = np, np.isPlaying {
                let src = np.sourceBundle
                let fb = front.bundleIdentifier ?? ""
                candidate = !fb.isEmpty && (src == fb || src.hasPrefix(fb) || fb.hasPrefix(src))
            }
            h = candidate && isFullscreen(pid: front.processIdentifier, on: screen)
        }
        if h != hidden { hidden = h }
    }

    private func isFullscreen(pid: pid_t, on screen: NSScreen) -> Bool {
        guard let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else { return false }
        let b = CGDisplayBounds(num)
        let notch = screen.safeAreaInsets.top
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return false }
        for w in list {
            guard (w[kCGWindowOwnerPID as String] as? pid_t) == pid,
                  (w[kCGWindowLayer as String] as? Int) == 0,
                  let bd = w[kCGWindowBounds as String] as? [String: CGFloat],
                  let x = bd["X"], let y = bd["Y"], let ww = bd["Width"], let hh = bd["Height"] else { continue }
            if abs(x - b.minX) < 2, abs(ww - b.width) < 2,
               y - b.minY <= notch + 2, hh >= b.height - notch - 2 { return true }
        }
        return false
    }
}
