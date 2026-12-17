import AppKit
import SwiftUI
import CoreAudio
import CoreMediaIO

// MARK: - Microphone / camera in use

final class PrivacyMonitor: ObservableObject {
    static let shared = PrivacyMonitor()

    @Published private(set) var micInUse = false
    @Published private(set) var camInUse = false
    @Published private(set) var micApps: [String] = []      // display names
    /// Set for a few seconds when the mic or camera starts being used.
    @Published private(set) var flash: (kind: String, app: String)? = nil

    var enabled = true
    private var flashWork: DispatchWorkItem?
    private let ownPID = ProcessInfo.processInfo.processIdentifier

    var inUse: Bool { enabled && (micInUse || camInUse) }

    func start() {
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in self?.poll() }.tolerant(0.3)
        poll(initial: true)
    }

    private func poll(initial: Bool = false) {
        guard enabled else {
            if micInUse || camInUse { micInUse = false; camInUse = false; micApps = [] }
            return
        }
        let apps = Self.appsUsingMic(excluding: ownPID)
        let mic = !apps.isEmpty
        let cam = Self.cameraRunning()
        if !initial {
            if cam && !camInUse { fire("cam", apps.first ?? "") }
            else if mic && !micInUse { fire("mic", apps.first ?? "") }
        }
        if mic != micInUse { micInUse = mic }
        if cam != camInUse { camInUse = cam }
        if apps != micApps { micApps = apps }
    }

    private func fire(_ kind: String, _ app: String) {
        flash = (kind, app)
        flashWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.flash = nil }
        flashWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: w)
    }

    /// Core Audio process objects (macOS 14+) tell which apps are currently recording.
    /// One cheap call: is the default microphone recording for anyone right now?
    static func micRunningSomewhere() -> Bool? {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultInputDevice,
                                              mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var dev = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &dev) == noErr,
              dev != kAudioObjectUnknown else { return nil }
        addr.mSelector = kAudioDevicePropertyDeviceIsRunningSomewhere
        var running: UInt32 = 0
        size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &running) == noErr else { return nil }
        return running != 0
    }

    static func appsUsingMic(excluding pid: pid_t) -> [String] {
        // Walking every audio process is costly: skip it when the microphone is idle.
        if micRunningSomewhere() == false { return [] }
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyProcessObjectList,
                                              mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &ids) == noErr else { return [] }
        var names: [String] = []
        for id in ids {
            var a = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyIsRunningInput,
                                               mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            var running: UInt32 = 0
            var s = UInt32(MemoryLayout<UInt32>.size)
            guard AudioObjectGetPropertyData(id, &a, 0, nil, &s, &running) == noErr, running != 0 else { continue }
            var pa = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyPID,
                                                mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            var p: pid_t = 0
            var ps = UInt32(MemoryLayout<pid_t>.size)
            AudioObjectGetPropertyData(id, &pa, 0, nil, &ps, &p)
            if p == pid { continue }
            var name = NSRunningApplication(processIdentifier: p)?.localizedName
            if name == nil {
                var ba = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyBundleID,
                                                    mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
                var str: Unmanaged<CFString>? = nil
                var bs = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
                if AudioObjectGetPropertyData(id, &ba, 0, nil, &bs, &str) == noErr, let b = str?.takeRetainedValue() as String? {
                    name = Self.appName(forBundle: b)
                }
            }
            if let n = name, !names.contains(n) { names.append(n) }
        }
        return names
    }

    static func appName(forBundle b: String) -> String {
        // Helpers like com.apple.WebKit.GPU belong to a browser: show something readable.
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: b) {
            return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
        }
        return b.split(separator: ".").last.map(String.init) ?? b
    }

    static func cameraRunning() -> Bool {
        var addr = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
                                             mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
                                             mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
        var size: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(CMIOObjectID(kCMIOObjectSystemObject), &addr, 0, nil, &size) == 0, size > 0 else { return false }
        var devs = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(CMIOObjectID(kCMIOObjectSystemObject), &addr, 0, nil, size, &used, &devs) == 0 else { return false }
        for d in devs {
            var r = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
                                              mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeWildcard),
                                              mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementWildcard))
            var v: UInt32 = 0
            var u: UInt32 = 0
            if CMIOObjectGetPropertyData(d, &r, 0, nil, UInt32(MemoryLayout<UInt32>.size), &u, &v) == 0, v != 0 { return true }
        }
        return false
    }
}

// MARK: - Clipboard history (kept in memory only, never written to disk)

final class ClipboardHistory: ObservableObject {
    static let shared = ClipboardHistory()

    struct Entry: Identifiable {
        let id = UUID()
        var text: String?
        var image: NSImage?
        var files: [URL] = []
        var app: String?
        var appIcon: NSImage?
        let date = Date()
    }

    @Published private(set) var entries: [Entry] = []
    var enabled = true
    var limit = 12
    private var lastCount = NSPasteboard.general.changeCount

    // Password managers mark secrets with these types (nspasteboard.org): never record them.
    private let skipTypes: Set<String> = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType",
                                          "org.nspasteboard.AutoGeneratedType", "com.agilebits.onepassword"]

    func start() {
        Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { [weak self] _ in self?.poll() }.tolerant(0.2)
    }

    private func poll() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastCount else { return }
        lastCount = pb.changeCount
        guard enabled, let types = pb.types else { return }
        if types.contains(where: { skipTypes.contains($0.rawValue) }) { return }

        var e = Entry()
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty {
            e.files = urls
        } else if types.contains(.png) || types.contains(.tiff), let img = NSImage(pasteboard: pb) {
            e.image = img
        } else if let s = pb.string(forType: .string), !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            e.text = s
        } else { return }
        let front = NSWorkspace.shared.frontmostApplication
        e.app = front?.localizedName
        e.appIcon = front?.icon
        // Same thing copied again: just move it to the top.
        entries.removeAll { ($0.text != nil && $0.text == e.text) || (!$0.files.isEmpty && $0.files == e.files) }
        entries.insert(e, at: 0)
        if entries.count > limit { entries.removeLast(entries.count - limit) }
    }

    /// Puts an entry back on the clipboard (and at the top of the list).
    func copy(_ e: Entry) {
        let pb = NSPasteboard.general
        pb.clearContents()
        if !e.files.isEmpty { pb.writeObjects(e.files as [NSURL]) }
        else if let img = e.image { pb.writeObjects([img]) }
        else if let t = e.text { pb.setString(t, forType: .string) }
        lastCount = pb.changeCount
        if let i = entries.firstIndex(where: { $0.id == e.id }) {
            let item = entries.remove(at: i)
            entries.insert(item, at: 0)
        }
    }

    func remove(_ e: Entry) { entries.removeAll { $0.id == e.id } }
    func clear() { entries.removeAll() }
}

struct ClipboardView: View {
    @ObservedObject var history: ClipboardHistory
    @State private var copied: UUID? = nil

    var body: some View {
        Group {
            if history.entries.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "doc.on.clipboard").font(.system(size: 18))
                    Text("Copie quelque chose (⌘C), ça apparaîtra ici").font(.system(size: 12, weight: .medium))
                }
                .foregroundColor(.white.opacity(0.5))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(history.entries) { e in card(e) }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
        .padding(.top, 4)
    }

    private func card(_ e: ClipboardHistory.Entry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Group {
                if let img = e.image {
                    Image(nsImage: img).resizable().aspectRatio(contentMode: .fill)
                        .frame(width: 112, height: 50).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                } else if !e.files.isEmpty {
                    HStack(spacing: 6) {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: e.files[0].path)).resizable().frame(width: 30, height: 30)
                        Text(e.files.count > 1 ? "\(e.files.count) fichiers" : e.files[0].lastPathComponent)
                            .font(.system(size: 11, weight: .medium)).lineLimit(2)
                    }
                    .frame(width: 112, height: 50, alignment: .leading)
                } else {
                    Text(e.text ?? "")
                        .font(.system(size: 11))
                        .lineLimit(3)
                        .frame(width: 112, height: 50, alignment: .topLeading)
                }
            }
            HStack(spacing: 4) {
                if let icon = e.appIcon { Image(nsImage: icon).resizable().frame(width: 12, height: 12) }
                Text(copied == e.id ? "Copié ✓" : (e.app ?? ""))
                    .font(.system(size: 9.5, weight: .semibold)).lineLimit(1)
                    .foregroundColor(copied == e.id ? Color(red: 0.2, green: 0.84, blue: 0.29) : .white.opacity(0.45))
            }
        }
        .foregroundColor(.white.opacity(0.9))
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.08)))
        .contentShape(Rectangle())
        .onTapGesture {
            history.copy(e)
            withAnimation(.easeOut(duration: 0.15)) { copied = e.id }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { if copied == e.id { copied = nil } }
        }
        .contextMenu {
            Button("Copier") { history.copy(e) }
            Button("Retirer") { history.remove(e) }
            Divider()
            Button("Effacer l'historique") { history.clear() }
        }
        .help("Clique pour recopier")
    }
}

// MARK: - AirPods / Bluetooth headphones

final class AirPodsMonitor: ObservableObject {
    static let shared = AirPodsMonitor()

    struct Device: Equatable {
        var name: String
        var productID: String
        var left: Int?
        var right: Int?
        var caseLevel: Int?
        var main: Int?
    }

    @Published private(set) var connected: Device? = nil
    @Published private(set) var showing = false
    var enabled = true
    var duration: Double = 4.5
    private var known: Set<String> = []
    private var hideWork: DispatchWorkItem?

    func start() {
        // A Bluetooth headset appearing/disappearing changes the Core Audio device list.
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices,
                                              mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &addr, DispatchQueue.main) { [weak self] _, _ in
            self?.refresh(announce: true)
            // Battery levels arrive a moment after the connection.
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { self?.refresh(announce: false) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) { self?.refresh(announce: false) }
        }
        refresh(announce: false, initial: true)
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.refresh(announce: false) }.tolerant(10)
    }

    func refresh(announce: Bool, initial: Bool = false) {
        DispatchQueue.global(qos: .utility).async {
            let devs = Self.readHeadphones()
            DispatchQueue.main.async {
                let names = Set(devs.map { $0.name })
                let newOnes = devs.filter { !self.known.contains($0.name) }
                self.known = names
                if let d = devs.first(where: { $0.name == self.connected?.name }) ?? devs.first {
                    if d != self.connected { self.connected = d }
                } else if self.connected != nil { self.connected = nil }
                if !initial, announce || !newOnes.isEmpty, let n = newOnes.first, self.enabled {
                    self.connected = n
                    self.announce()
                }
            }
        }
    }

    func announce() {
        showing = true
        hideWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.showing = false }
        hideWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: w)
    }

    /// Connected Bluetooth headphones with their battery levels, from `system_profiler` (fast, no permission).
    static func readHeadphones() -> [Device] {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        p.arguments = ["SPBluetoothDataType", "-json", "-detailLevel", "basic"]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return [] }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let blocks = root["SPBluetoothDataType"] as? [[String: Any]] else { return [] }
        func level(_ v: Any?) -> Int? {
            guard let s = v as? String else { return nil }
            return Int(s.replacingOccurrences(of: "%", with: "").trimmingCharacters(in: .whitespaces))
        }
        var result: [Device] = []
        for b in blocks {
            for entry in (b["device_connected"] as? [[String: Any]]) ?? [] {
                for (name, v) in entry {
                    guard let info = v as? [String: Any] else { continue }
                    let minor = (info["device_minorType"] as? String ?? "").lowercased()
                    guard minor.contains("headphones") || minor.contains("headset") || minor.contains("casque") else { continue }
                    result.append(Device(name: name, productID: info["device_productID"] as? String ?? "",
                                         left: level(info["device_batteryLevelLeft"]),
                                         right: level(info["device_batteryLevelRight"]),
                                         caseLevel: level(info["device_batteryLevelCase"]),
                                         main: level(info["device_batteryLevelMain"])))
                }
            }
        }
        return result
    }

    /// SF Symbol matching the model (Apple product IDs).
    static func symbol(for productID: String) -> String {
        switch productID.lowercased() {
        case "0x200e", "0x2014", "0x2024", "0x2027": return "airpods.pro"
        case "0x200a", "0x201f": return "airpods.max"
        case "0x2013", "0x2019", "0x201b": return "airpods.gen3"
        case "0x200f", "0x2002": return "airpods"
        default: return productID.lowercased().hasPrefix("0x20") ? "airpods" : "headphones"
        }
    }
}

/// Little battery ring with the level in the middle (AirPods pop-up style).
struct LevelRing: View {
    var level: Int?
    var label: String

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.15), lineWidth: 3)
                Circle().trim(from: 0, to: CGFloat(level ?? 0) / 100)
                    .stroke(ringColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(level.map { "\($0)" } ?? "–").font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundColor(.white)
            }
            .frame(width: 28, height: 28)
            Text(label).font(.system(size: 9, weight: .medium)).foregroundColor(.white.opacity(0.5))
        }
    }

    private var ringColor: Color {
        guard let l = level else { return .clear }
        return l <= 20 ? Color(red: 1, green: 0.27, blue: 0.23) : Color(red: 0.2, green: 0.84, blue: 0.29)
    }
}
