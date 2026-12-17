import AppKit
import Combine
import SwiftUI

/// In-app updates from GitHub releases.
///
/// • Checks https://api.github.com/repos/Kryzentop/DynamicIsland/releases/latest at launch and every 6 h
///   (only the request itself: nothing about the user or the Mac is sent). Can be turned off.
/// • "Mettre à jour" downloads the release's DynamicIsland.zip, checks it (same bundle id, valid
///   signature, newer version), then a tiny shell helper waits for the app to quit, swaps the bundle
///   in place and opens the new version.
final class Updater: ObservableObject {
    static let shared = Updater()

    struct Release: Equatable { let version: String; let zipURL: URL; let notes: String; let page: URL? }

    enum Phase: Equatable {
        case idle, checking, upToDate, downloading(Double), installing
        case failed(String)
    }

    static let repo = "Kryzentop/DynamicIsland"
    /// For testing only: DI_UPDATE_FEED=file:///path/release.json replaces the GitHub API URL.
    private var feedURL: URL {
        if let s = ProcessInfo.processInfo.environment["DI_UPDATE_FEED"], let u = URL(string: s) { return u }
        return URL(string: "https://api.github.com/repos/\(Updater.repo)/releases/latest")!
    }

    @Published private(set) var available: Release?
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var lastCheck: Date?
    /// Set on the first launch after an update ("2.1.0" → shown as "Mis à jour depuis 2.1.0").
    @Published private(set) var updatedFrom: String?
    @Published var autoCheck: Bool { didSet { UserDefaults.standard.set(autoCheck, forKey: "autoCheckUpdates") } }

    let current: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"

    private var timer: Timer?
    private var task: URLSessionDownloadTask?
    private var progressObs: NSKeyValueObservation?

    private init() {
        UserDefaults.standard.register(defaults: ["autoCheckUpdates": true])
        autoCheck = UserDefaults.standard.bool(forKey: "autoCheckUpdates")
        if let from = UserDefaults.standard.string(forKey: "updatedFrom") {
            updatedFrom = from
            UserDefaults.standard.removeObject(forKey: "updatedFrom")
        }
    }

    /// Called once at launch.
    func start() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            guard let self, self.autoCheck else { return }
            self.check()
        }
        timer = Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { [weak self] _ in
            guard let self, self.autoCheck else { return }
            self.check()
        }.tolerant(600)
        // Debug hook: object "check" or "install".
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name("com.edgar.dynamicisland.selftest.update"),
                                                            object: nil, queue: .main) { [weak self] n in
            switch n.object as? String {
            case "check": self?.check(userInitiated: true)
            case "install": self?.install()
            default: break
            }
        }
    }

    var busy: Bool {
        switch phase { case .checking, .downloading, .installing: return true; default: return false }
    }

    // MARK: Check

    func check(userInitiated: Bool = false) {
        guard !busy else { return }
        phase = .checking
        var req = URLRequest(url: feedURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("DynamicIsland-Updater", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: req) { [weak self] data, resp, err in
            DispatchQueue.main.async { self?.handleCheck(data: data, resp: resp, err: err, userInitiated: userInitiated) }
        }.resume()
    }

    private func handleCheck(data: Data?, resp: URLResponse?, err: Error?, userInitiated: Bool) {
        lastCheck = Date()
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 200
        guard err == nil, status == 200, let data,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String else {
            dlog("update check failed: \(err?.localizedDescription ?? "HTTP \(status)")")
            phase = userInitiated ? .failed("Impossible de joindre GitHub. Vérifie ta connexion.") : .idle
            return
        }
        let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        let assets = json["assets"] as? [[String: Any]] ?? []
        let zip = assets.first { ($0["name"] as? String) == "DynamicIsland.zip" }
            .flatMap { $0["browser_download_url"] as? String }.flatMap(URL.init(string:))
        dlog("update check: latest=\(version) current=\(current) zip=\(zip != nil)")
        if Updater.isNewer(version, than: current), let zip {
            available = Release(version: version, zipURL: zip, notes: json["body"] as? String ?? "",
                                page: (json["html_url"] as? String).flatMap(URL.init(string:)))
            phase = .idle
        } else {
            available = nil
            phase = .upToDate
        }
    }

    static func isNewer(_ a: String, than b: String) -> Bool {
        func parts(_ s: String) -> [Int] { s.split(separator: ".").map { Int($0.prefix { $0.isNumber }) ?? 0 } }
        let x = parts(a), y = parts(b)
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }

    // MARK: Install

    /// Folder that will receive the new version; nil if the app can't replace itself there.
    var installProblem: String? {
        let app = Bundle.main.bundleURL
        guard app.pathExtension == "app" else { return "L'app ne tourne pas depuis un dossier .app." }
        let parent = app.deletingLastPathComponent().path
        if !FileManager.default.isWritableFile(atPath: parent) {
            return "Pas le droit d'écrire dans \(parent). Utilise la commande d'installation du README."
        }
        return nil
    }

    func install() {
        guard let rel = available, !busy else { return }
        if let problem = installProblem { phase = .failed(problem); return }
        phase = .downloading(0)
        let t = URLSession.shared.downloadTask(with: rel.zipURL) { [weak self] tmp, resp, err in
            // `tmp` is deleted when this block returns: move it first.
            var zip: URL?
            if let tmp, err == nil, ((resp as? HTTPURLResponse)?.statusCode ?? 200) == 200 {
                let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DynamicIslandUpdate-\(UUID().uuidString)")
                try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                let dest = dir.appendingPathComponent("DynamicIsland.zip")
                if (try? FileManager.default.moveItem(at: tmp, to: dest)) != nil { zip = dest }
            }
            DispatchQueue.main.async {
                guard let self else { return }
                self.progressObs = nil
                guard let zip else {
                    self.phase = .failed("Le téléchargement a échoué. Réessaie plus tard.")
                    return
                }
                self.phase = .installing
                DispatchQueue.global(qos: .userInitiated).async { self.unpackAndSwap(zip: zip, release: rel) }
            }
        }
        progressObs = t.progress.observe(\.fractionCompleted) { [weak self] p, _ in
            DispatchQueue.main.async {
                if case .downloading = self?.phase { self?.phase = .downloading(p.fractionCompleted) }
            }
        }
        task = t
        t.resume()
    }

    private func fail(_ msg: String) {
        DispatchQueue.main.async { self.phase = .failed(msg) }
    }

    @discardableResult
    private static func run(_ path: String, _ args: [String]) -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return -1 }
        p.waitUntilExit()
        return p.terminationStatus
    }

    private func unpackAndSwap(zip: URL, release: Release) {
        let work = zip.deletingLastPathComponent()
        let out = work.appendingPathComponent("unzipped")
        guard Updater.run("/usr/bin/ditto", ["-x", "-k", zip.path, out.path]) == 0 else {
            return fail("L'archive téléchargée est illisible.")
        }
        let fm = FileManager.default
        let candidates = [out.appendingPathComponent("Dynamic Island.app")]
            + ((try? fm.contentsOfDirectory(at: out, includingPropertiesForKeys: nil)) ?? [])
                .flatMap { [$0, $0.appendingPathComponent("Dynamic Island.app")] }
        guard let newApp = candidates.first(where: { $0.pathExtension == "app" && fm.fileExists(atPath: $0.path) }),
              let bundle = Bundle(url: newApp) else {
            return fail("L'archive ne contient pas l'app.")
        }
        // Safety checks before replacing anything.
        guard bundle.bundleIdentifier == Bundle.main.bundleIdentifier else { return fail("L'app téléchargée n'est pas Dynamic Island.") }
        let newVersion = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        guard Updater.isNewer(newVersion, than: current) else { return fail("La version téléchargée (\(newVersion)) n'est pas plus récente.") }
        guard Updater.run("/usr/bin/codesign", ["--verify", "--deep", "--strict", newApp.path]) == 0 else {
            return fail("La signature de l'app téléchargée est invalide.")
        }
        Updater.run("/usr/bin/xattr", ["-dr", "com.apple.quarantine", newApp.path])

        // The helper waits for us to quit, swaps the bundles (keeping the old one until the new one
        // is in place), then opens the new version.
        let script = """
        pid="$1"; new="$2"; dest="$3"; work="$4"
        i=0; while kill -0 "$pid" 2>/dev/null && [ $i -lt 100 ]; do sleep 0.1; i=$((i+1)); done
        rm -rf "$dest.new" "$dest.old"
        if /usr/bin/ditto "$new" "$dest.new" && mv "$dest" "$dest.old" && mv "$dest.new" "$dest"; then
          rm -rf "$dest.old"
        else
          [ -d "$dest" ] || mv "$dest.old" "$dest"
          rm -rf "$dest.new"
        fi
        /usr/bin/xattr -dr com.apple.quarantine "$dest" 2>/dev/null
        /usr/bin/open "$dest"
        rm -rf "$work"
        """
        let helper = Process()
        helper.executableURL = URL(fileURLWithPath: "/bin/sh")
        helper.arguments = ["-c", script, "sh", String(getpid()), newApp.path, Bundle.main.bundleURL.path, work.path]
        helper.standardOutput = FileHandle.nullDevice
        helper.standardError = FileHandle.nullDevice
        do { try helper.run() } catch { return fail("Impossible de lancer l'installation.") }

        DispatchQueue.main.async {
            dlog("update: installing \(newVersion) over \(self.current), relaunching")
            UserDefaults.standard.set(self.current, forKey: "updatedFrom")
            UserDefaults.standard.synchronize()
            NSApp.terminate(nil)
        }
    }

    // MARK: Text for the UI

    var statusText: String {
        switch phase {
        case .checking: return "Recherche de mises à jour…"
        case .downloading(let f): return "Téléchargement… \(Int(f * 100)) %"
        case .installing: return "Installation… l'app va redémarrer"
        case .failed(let m): return m
        case .upToDate: return "Tu as la dernière version."
        case .idle:
            if let a = available { return "La version \(a.version) est disponible." }
            if let u = updatedFrom { return "Mis à jour depuis la version \(u) ✓" }
            return ""
        }
    }
}

// MARK: - UI

/// Card at the bottom of the settings sidebar, only while an update is available / installing.
struct UpdateBanner: View {
    @ObservedObject private var u = Updater.shared

    var body: some View {
        if let rel = u.available {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 18)).foregroundStyle(Color(red: 0.4, green: 0.6, blue: 1))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Mise à jour disponible").font(.system(size: 12.5, weight: .semibold))
                        Text("Version \(rel.version)").font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }
                UpdateButton(compact: true)
                if case .failed(let m) = u.phase {
                    Text(m).font(.system(size: 10.5)).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color(red: 0.3, green: 0.45, blue: 1).opacity(0.18)))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Color(red: 0.45, green: 0.6, blue: 1).opacity(0.45)))
            .padding(.horizontal, 10).padding(.bottom, 10)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}

/// "Mettre à jour et redémarrer", or the download progress.
struct UpdateButton: View {
    @ObservedObject private var u = Updater.shared
    var compact = false

    var body: some View {
        switch u.phase {
        case .downloading(let f):
            ProgressView(value: f) { Text("Téléchargement…").font(.system(size: 11)) }
        case .installing:
            HStack(spacing: 6) { ProgressView().controlSize(.small); Text("Redémarrage…").font(.system(size: 11)) }
        default:
            Button { u.install() } label: {
                Text(compact ? "Mettre à jour" : "Mettre à jour et redémarrer")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(maxWidth: compact ? .infinity : nil)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(compact ? .regular : .large)
        }
    }
}

/// "Mises à jour" section of the Général page.
struct UpdateSection: View {
    @ObservedObject private var u = Updater.shared

    var body: some View {
        Section("Mises à jour") {
            LabeledContent("Version installée", value: u.current)
            if let rel = u.available {
                HStack {
                    Text("Nouvelle version : \(rel.version)").font(.system(size: 13, weight: .semibold))
                    Spacer()
                    UpdateButton()
                }
                if !rel.notes.isEmpty {
                    Text(Updater.plainNotes(rel.notes))
                        .font(.system(size: 11.5)).foregroundStyle(.secondary)
                        .lineLimit(8).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack {
                Text(u.statusText).font(.system(size: 12))
                    .foregroundStyle({ if case .failed = u.phase { return Color.orange } else { return Color.secondary } }())
                Spacer()
                Button(u.phase == .checking ? "Recherche…" : "Rechercher maintenant") { u.check(userInitiated: true) }
                    .disabled(u.busy)
            }
            Toggle("Rechercher automatiquement", isOn: $u.autoCheck)
        }
    }
}

extension Updater {
    /// Release notes without the Markdown symbols, short enough for the settings.
    static func plainNotes(_ md: String) -> String {
        md.split(separator: "\n", omittingEmptySubsequences: true)
            .map { $0.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "") }
            .filter { !$0.hasPrefix("```") && !$0.hasPrefix("curl ") }
            .map { $0.hasPrefix("## ") ? String($0.dropFirst(3)).uppercased() : $0 }
            .joined(separator: "\n")
    }
}
