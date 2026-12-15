import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Shelf store (files kept as bookmarks, so they follow moves/renames)

final class ShelfStore: ObservableObject {
    static let shared = ShelfStore()

    struct Item: Identifiable, Equatable {
        let id: UUID
        var url: URL
        var bookmark: Data
    }

    @Published private(set) var items: [Item] = []
    private let key = "shelfItems"

    init() { load() }

    func add(_ urls: [URL]) {
        var changed = false
        for u in urls where u.isFileURL {
            let std = u.standardizedFileURL
            if items.contains(where: { $0.url.standardizedFileURL == std }) { continue }
            // A bookmark lets the item follow the file if it's moved/renamed; if macOS refuses to
            // create one (protected folder), the path alone is kept so the drop never gets lost.
            let bm = (try? std.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)) ?? Data()
            items.append(Item(id: UUID(), url: std, bookmark: bm))
            dlog("shelf add \(std.lastPathComponent) bookmark=\(!bm.isEmpty)")
            changed = true
        }
        if changed { save() }
    }

    func remove(_ item: Item) { items.removeAll { $0.id == item.id }; save() }
    func clear() { items.removeAll(); save() }

    private func save() {
        UserDefaults.standard.set(items.map { ["path": $0.url.path, "bm": $0.bookmark] as [String: Any] }, forKey: key)
    }

    private func load() {
        let raw = UserDefaults.standard.array(forKey: key) ?? []
        items = raw.compactMap { entry in
            var bm = Data(), path: String? = nil
            if let d = entry as? Data { bm = d }                                   // old format
            else if let e = entry as? [String: Any] { bm = e["bm"] as? Data ?? Data(); path = e["path"] as? String }
            var url: URL? = nil
            if !bm.isEmpty {
                var stale = false
                url = try? URL(resolvingBookmarkData: bm, options: [.withoutUI], relativeTo: nil, bookmarkDataIsStale: &stale)
                if stale, let u = url, let fresh = try? u.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) { bm = fresh }
            }
            if url == nil, let p = path, FileManager.default.fileExists(atPath: p) { url = URL(fileURLWithPath: p) }
            guard let u = url else { return nil }
            return Item(id: UUID(), url: u, bookmark: bm)
        }
        save()
    }

    /// Drops files that were deleted or emptied from the Trash meanwhile.
    func prune() {
        let before = items.count
        items.removeAll { !FileManager.default.fileExists(atPath: $0.url.path) }
        if items.count != before { save() }
    }

    static func loadURLs(from providers: [NSItemProvider], completion: @escaping ([URL]) -> Void) {
        let group = DispatchGroup()
        var urls: [URL] = []
        let lock = NSLock()
        for p in providers where p.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            group.enter()
            p.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { data, _ in
                defer { group.leave() }
                var url: URL?
                if let d = data as? Data { url = URL(dataRepresentation: d, relativeTo: nil) }
                else if let u = data as? URL { url = u }
                if let u = url { lock.lock(); urls.append(u); lock.unlock() }
            }
        }
        group.notify(queue: .main) { completion(urls) }
    }

    // MARK: Actions

    static func airDrop(_ urls: [URL]) {
        guard !urls.isEmpty, let s = NSSharingService(named: .sendViaAirDrop) else { return }
        NSApp.activate(ignoringOtherApps: true)
        s.perform(withItems: urls)
    }

    static func open(_ url: URL) { NSWorkspace.shared.open(url) }
    static func reveal(_ urls: [URL]) { NSWorkspace.shared.activateFileViewerSelecting(urls) }
}

// MARK: - Views

struct ShelfView: View {
    @ObservedObject var store: ShelfStore
    var accent: Color
    var dropTargeted: Bool
    var dragging: Bool = false

    var body: some View {
        HStack(spacing: 10) {
            if dragging {
                DropProposalTile(store: store)
            } else if store.items.isEmpty {
                emptyZone
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(store.items) { item in ShelfItemView(item: item, store: store) }
                    }
                    .padding(.vertical, 2)
                }
            }
            AirDropTile(enabled: !store.items.isEmpty) { ShelfStore.airDrop(store.items.map { $0.url }) }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
        .padding(.top, 4)
    }

    private var emptyZone: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
            .foregroundColor(.white.opacity(dropTargeted ? 0.7 : 0.22))
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(dropTargeted ? 0.1 : 0.03)))
            .overlay(VStack(spacing: 5) {
                Image(systemName: "tray.and.arrow.down.fill").font(.system(size: 20))
                Text("Glisse des fichiers ici").font(.system(size: 12, weight: .medium))
            }.foregroundColor(.white.opacity(0.55)))
            .animation(.easeOut(duration: 0.15), value: dropTargeted)
    }
}

/// Shown while a file is dragged over the island: "drop here to keep it".
struct DropProposalTile: View {
    @ObservedObject var store: ShelfStore
    @State private var targeted = false

    var body: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
            .foregroundColor(.white.opacity(targeted ? 0.85 : 0.45))
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(targeted ? 0.16 : 0.07)))
            .overlay(HStack(spacing: 10) {
                Image(systemName: targeted ? "tray.and.arrow.down.fill" : "tray.and.arrow.down")
                    .font(.system(size: 22, weight: .medium))
                    .symbolEffect(.bounce, value: targeted)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Déposer sur l'étagère").font(.system(size: 13, weight: .semibold))
                    Text(store.items.isEmpty ? "Garde-le sous la main" : "\(store.items.count) déjà dessus")
                        .font(.system(size: 11)).opacity(0.6)
                }
            }.foregroundColor(.white))
            .scaleEffect(targeted ? 1.03 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: targeted)
            .onDrop(of: [.fileURL], isTargeted: $targeted) { providers in
                ShelfStore.loadURLs(from: providers) { urls in
                    withAnimation(.spring(response: 0.35)) { store.add(urls) }
                }
                return true
            }
    }
}

struct ShelfItemView: View {
    let item: ShelfStore.Item
    @ObservedObject var store: ShelfStore
    @State private var hover = false

    var body: some View {
        VStack(spacing: 4) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: item.url.path))
                .resizable().interpolation(.high).frame(width: 44, height: 44)
            Text(item.url.lastPathComponent)
                .font(.system(size: 10, weight: .medium)).foregroundColor(.white.opacity(0.85))
                .lineLimit(1).truncationMode(.middle).frame(width: 68)
        }
        .padding(.vertical, 6).padding(.horizontal, 4)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(hover ? 0.12 : 0)))
        .overlay(alignment: .topTrailing) {
            if hover {
                Button { withAnimation(.spring(response: 0.3)) { store.remove(item) } } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 14))
                        .symbolRenderingMode(.palette).foregroundStyle(.white, Color(white: 0.3))
                }
                .buttonStyle(.plain).offset(x: 2, y: -2)
            }
        }
        .onHover { hover = $0 }
        .onTapGesture(count: 2) { ShelfStore.open(item.url) }
        .onDrag { NSItemProvider(contentsOf: item.url) ?? NSItemProvider() }
        .contextMenu {
            Button("Ouvrir") { ShelfStore.open(item.url) }
            Button("Afficher dans le Finder") { ShelfStore.reveal([item.url]) }
            Button("Envoyer par AirDrop") { ShelfStore.airDrop([item.url]) }
            Menu("Partager") {
                ForEach(NSSharingService.sharingServices(forItems: [item.url]), id: \.title) { s in
                    Button(s.title) { NSApp.activate(ignoringOtherApps: true); s.perform(withItems: [item.url]) }
                }
            }
            Button("Copier") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.writeObjects([item.url as NSURL])
            }
            Divider()
            Button("Retirer de l'étagère") { store.remove(item) }
            Button("Vider l'étagère") { store.clear() }
        }
        .help(item.url.path)
    }
}

/// Click to AirDrop everything on the shelf, or drop files straight onto it.
struct AirDropTile: View {
    var enabled: Bool
    var action: () -> Void
    @State private var targeted = false
    @State private var hover = false

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: "airplayaudio").opacity(0)
                .overlay(Image(systemName: "dot.radiowaves.up.forward").font(.system(size: 22, weight: .medium)))
            Text("AirDrop").font(.system(size: 11, weight: .semibold))
        }
        .foregroundColor(.white.opacity(enabled || targeted ? 0.95 : 0.45))
        .frame(width: 78)
        .frame(maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(red: 0.1, green: 0.5, blue: 1).opacity(targeted ? 0.55 : (hover && enabled ? 0.35 : 0.2))))
        .contentShape(Rectangle())
        .onHover { hover = $0 }
        .onTapGesture { if enabled { action() } }
        .onDrop(of: [.fileURL], isTargeted: $targeted) { providers in
            ShelfStore.loadURLs(from: providers) { ShelfStore.airDrop($0) }
            return true
        }
        .help("Envoyer par AirDrop")
    }
}

// MARK: - Drop catcher
// The island window ignores the mouse while closed (so the menu bar stays clickable), which also
// makes it blind to drags. This small always-receptive window sits over the hardware notch, where
// nothing is clickable, and wakes the island up as soon as a file is dragged onto it.

final class DropCatcherView: NSView {
    var onEnter: () -> Void = {}
    var onDrop: ([URL]) -> Void = { _ in }

    override init(frame: NSRect) {
        super.init(frame: frame)
        registerForDraggedTypes([.fileURL])
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(white: 0, alpha: 0.004).setFill()   // not fully transparent, so it receives drags
        dirtyRect.fill()
    }

    private func urls(_ s: NSDraggingInfo) -> [URL] {
        s.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    }
    override func draggingEntered(_ s: NSDraggingInfo) -> NSDragOperation {
        guard !urls(s).isEmpty else { return [] }
        dlog("catcher draggingEntered")
        onEnter()
        return .copy
    }
    override func draggingUpdated(_ s: NSDraggingInfo) -> NSDragOperation { urls(s).isEmpty ? [] : .copy }
    override func performDragOperation(_ s: NSDraggingInfo) -> Bool {
        let u = urls(s)
        guard !u.isEmpty else { return false }
        onDrop(u)
        return true
    }
}

final class DropCatcherPanel: NSPanel {
    let catcher = DropCatcherView(frame: .zero)

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        hasShadow = false
        backgroundColor = .clear
        isOpaque = false
        isMovable = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        level = .popUpMenu   // above the menu bar, but below the drag layer so it can receive drops
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        ignoresMouseEvents = false
        contentView = catcher
    }
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
