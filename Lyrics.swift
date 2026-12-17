import Foundation
import SwiftUI
import Combine

// MARK: - Synced lyrics (LRCLIB, free public database: https://lrclib.net)

struct LyricLine: Identifiable, Equatable {
    let id: Int
    let time: Double
    let text: String
}

/// Fetches time-synced lyrics for the current song. Only the title, artist, album and duration are
/// sent to lrclib.net, and only while "Paroles synchronisées" is on.
final class LyricsStore: ObservableObject {
    static let shared = LyricsStore()

    @Published private(set) var lines: [LyricLine] = []
    @Published private(set) var status = "—"

    private var np: NowPlaying?
    private var prefs: Prefs?
    private var bag = Set<AnyCancellable>()
    private var cache: [String: [LyricLine]] = [:]
    private var currentKey = ""
    private var task: URLSessionDataTask?

    func attach(np: NowPlaying, prefs: Prefs) {
        self.np = np; self.prefs = prefs
        np.$title.combineLatest(np.$artist, prefs.$lockLyrics)
            .debounce(for: .seconds(0.6), scheduler: RunLoop.main)
            .sink { [weak self] _, _, _ in self?.refresh() }
            .store(in: &bag)
    }

    /// For demo images only.
    func setLines(_ l: [LyricLine]) { lines = l }

    /// Index of the line being sung at `time` (nil before the first line).
    func index(at time: Double) -> Int? {
        guard !lines.isEmpty else { return nil }
        var lo = 0, hi = lines.count - 1, best: Int? = nil
        while lo <= hi {
            let mid = (lo + hi) / 2
            if lines[mid].time <= time + 0.25 { best = mid; lo = mid + 1 } else { hi = mid - 1 }
        }
        return best
    }

    private func refresh() {
        guard let np = np, let prefs = prefs, prefs.lockLyrics, np.hasTrack, !np.title.isEmpty else {
            task?.cancel(); currentKey = ""
            if !lines.isEmpty { lines = [] }
            status = "—"
            return
        }
        let key = np.title + "\u{1F}" + np.artist
        guard key != currentKey else { return }
        currentKey = key
        task?.cancel()
        if let hit = cache[key] { lines = hit; status = hit.isEmpty ? "Pas de paroles synchronisées" : "Paroles trouvées ✓"; return }
        lines = []
        status = "Recherche…"
        fetch(title: np.title, artist: np.artist, album: np.album, duration: np.duration, key: key, exact: true)
    }

    private func fetch(title: String, artist: String, album: String, duration: Double, key: String, exact: Bool) {
        var c = URLComponents(string: exact ? "https://lrclib.net/api/get" : "https://lrclib.net/api/search")!
        var q = [URLQueryItem(name: "track_name", value: Self.clean(title)),
                 URLQueryItem(name: "artist_name", value: artist)]
        if exact {
            if !album.isEmpty { q.append(URLQueryItem(name: "album_name", value: album)) }
            if duration > 0 { q.append(URLQueryItem(name: "duration", value: String(Int(duration.rounded())))) }
        }
        c.queryItems = q
        guard let url = c.url else { return }
        var req = URLRequest(url: url, timeoutInterval: 8)
        req.setValue("DynamicIsland/1.0", forHTTPHeaderField: "User-Agent")
        task = URLSession.shared.dataTask(with: req) { [weak self] data, resp, _ in
            guard let self = self else { return }
            let json = data.flatMap { try? JSONSerialization.jsonObject(with: $0) }
            var lrc: String? = nil
            if let o = json as? [String: Any] { lrc = o["syncedLyrics"] as? String }
            if let arr = json as? [[String: Any]] {
                lrc = arr.compactMap { $0["syncedLyrics"] as? String }.first { !$0.isEmpty }
            }
            let parsed = lrc.map(Self.parse) ?? []
            let answered = (resp as? HTTPURLResponse).map { $0.statusCode == 200 || $0.statusCode == 404 } ?? false
            DispatchQueue.main.async {
                guard key == self.currentKey else { return }
                if parsed.isEmpty && exact {
                    self.fetch(title: title, artist: artist, album: album, duration: duration, key: key, exact: false)
                    return
                }
                // Network errors are not cached, so the next play of the song tries again.
                if answered || !parsed.isEmpty {
                    if self.cache.count > 300 { self.cache.removeAll() }
                    self.cache[key] = parsed
                }
                withAnimation(.easeInOut(duration: 0.4)) { self.lines = parsed }
                self.status = parsed.isEmpty ? "Pas de paroles synchronisées" : "Paroles trouvées ✓"
            }
        }
        task?.resume()
    }

    /// "Song (feat. X) - Remastered 2011" → "Song", which LRCLIB matches more often.
    private static func clean(_ s: String) -> String {
        var t = s
        for sep in [" (feat", " (with", " - Remaster", " - remaster", " [", " (Remaster"] {
            if let r = t.range(of: sep) { t = String(t[..<r.lowerBound]) }
        }
        return t.trimmingCharacters(in: .whitespaces)
    }

    /// Parses LRC: "[01:23.45] words" (a line may carry several time tags).
    static func parse(_ lrc: String) -> [LyricLine] {
        var out: [(Double, String)] = []
        let tag = try! NSRegularExpression(pattern: #"\[(\d{1,2}):(\d{1,2}(?:[.:]\d{1,3})?)\]"#)
        for raw in lrc.components(separatedBy: .newlines) {
            let ns = raw as NSString
            let matches = tag.matches(in: raw, range: NSRange(location: 0, length: ns.length))
            guard let last = matches.last else { continue }
            let text = ns.substring(from: last.range.location + last.range.length).trimmingCharacters(in: .whitespaces)
            for m in matches {
                let mm = Double(ns.substring(with: m.range(at: 1))) ?? 0
                let ss = Double(ns.substring(with: m.range(at: 2)).replacingOccurrences(of: ":", with: ".")) ?? 0
                out.append((mm * 60 + ss, text.isEmpty ? "♪" : text))
            }
        }
        out.sort { $0.0 < $1.0 }
        // Collapse repeated "♪" gaps.
        var lines: [LyricLine] = []
        for (t, s) in out where !(s == "♪" && lines.last?.text == "♪") {
            lines.append(LyricLine(id: lines.count, time: t, text: s))
        }
        return lines
    }
}

// MARK: - Lyrics view (Apple-Music-like: current line bright, the others dimmed and blurred)

struct LyricsView: View {
    @ObservedObject var np: NowPlaying
    @ObservedObject var store = LyricsStore.shared
    var fontSize: CGFloat = 24

    @State private var current = -1
    private let tick = Timer.publish(every: 0.2, tolerance: 0.05, on: .main, in: .common).autoconnect()

    var body: some View {
        // The body is only rebuilt when the sung line changes (not 5 times a second).
        lyricsBody
            .onReceive(tick) { _ in
                let c = store.index(at: np.livePosition) ?? -1
                if c != current { current = c }
            }
            .onAppear { current = store.index(at: np.livePosition) ?? -1 }
    }

    private var lyricsBody: some View {
        Group {
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: fontSize * 0.75) {
                        Color.clear.frame(height: 120)
                        ForEach(store.lines) { line in
                            let d = abs(line.id - current)
                            Text(line.text)
                                .font(.system(size: fontSize, weight: .bold))
                                .foregroundColor(.white.opacity(line.id == current ? 1 : (d == 1 ? 0.5 : 0.32)))
                                .blur(radius: d == 0 || d > 4 ? 0 : CGFloat(d) * 0.6)
                                .scaleEffect(line.id == current ? 1.0 : 0.96, anchor: .leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .id(line.id)
                        }
                        Color.clear.frame(height: 200)
                    }
                    .animation(.spring(response: 0.5, dampingFraction: 0.9), value: current)
                }
                .scrollDisabled(true)
                .onChange(of: current) { c in
                    withAnimation(.spring(response: 0.6, dampingFraction: 0.9)) {
                        proxy.scrollTo(max(0, c), anchor: UnitPoint(x: 0, y: 0.32))
                    }
                }
                .onAppear { proxy.scrollTo(max(0, current), anchor: UnitPoint(x: 0, y: 0.32)) }
            }
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.18),
                                         .init(color: .black, location: 0.75), .init(color: .clear, location: 1)],
                                 startPoint: .top, endPoint: .bottom))
        }
    }
}
