import AppKit
import ApplicationServices
import Combine

struct Target {
  let id: String
  let name: String
  let url: URL?
  let process: pid_t?
  var icon: NSImage? {
    if let url { return NSWorkspace.shared.icon(forFile: url.path) }
    return nil
  }
  init(_ app: NSRunningApplication) {
    name = app.localizedName ?? "Application"
    id = app.bundleIdentifier ?? name
    process = app.processIdentifier
    url = app.bundleURL
  }
  init(_ id: String, _ name: String) {
    self.id = id
    self.name = name
    process = nil
    url =
      NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
      ?? (id == "com.apple.FinalCutApp"
        ? NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.FinalCut") : nil)
  }
  var scope: String {
    id.lowercased().hasPrefix("com.apple.finalcut") ? "com.apple.finalcut" : id
  }
}
enum Filter: String, CaseIterable {
  case all = "All"
  case live = "Menus"
  case guide = "Defaults"
  case starred = "Starred"
}
final class Model: ObservableObject {
  @Published var target = Target("macOS", "macOS")
  @Published var running: Target?
  @Published var filter = Filter.all
  @Published var query = ""
  @Published var live = [Shortcut]()
  @Published var guide = [Shortcut]()
  @Published var reading = false
  @Published var partial = false
  @Published var allowed = false
  @Published var hasHotkey = false
  @Published var editing = false
  @Published var focus = 0
  @Published var stars = Set<String>()
  @Published var personal = [Shortcut]()
  private let prefs: UserDefaults
  private var request: BlockOperation?
  private let worker = DispatchQueue(label: "app.keypeek.menus", qos: .userInitiated)
  private var token = UUID()
  init(_ prefs: UserDefaults = .standard) { self.prefs = prefs }
  var groups: [(String, [Shortcut])] {
    let words = Shortcut.normalize(query).split(whereSeparator: { $0.isWhitespace })
    var items: [Shortcut]
    switch filter {
    case .live: items = live
    case .guide: items = guide
    case .all, .starred:
      let ids = Set(live.map(\.identity))
      items = personal + live + guide.filter { !ids.contains($0.identity) }
      if filter == .starred { items = items.filter { stars.contains($0.identity) } }
    }
    var order = [String]()
    var groups = [String: [Shortcut]]()
    for item in items where item.matches(words) {
      if groups[item.group] == nil { order.append(item.group) }
      groups[item.group, default: []].append(item)
    }
    return order.map { ($0, groups[$0]!) }
  }
  func select(_ app: Target) {
    target = app
    query = ""
    filter = .all
    editing = false
    stars = Set(prefs.stringArray(forKey: "stars." + app.scope) ?? [])
    personal =
      (try? JSONDecoder().decode(
        [Shortcut].self, from: prefs.data(forKey: "mine." + app.scope) ?? Data())) ?? []
    guide = Guides.load(app.id, url: app.url)
    refresh()
    focus += 1
  }
  func stop() {
    request?.cancel()
    token = UUID()
    reading = false
    live = []
  }
  func refresh() {
    stop()
    partial = false
    allowed = AXIsProcessTrusted()
    guard let pid = target.process, allowed else { return }
    reading = true
    let key = token
    let work = BlockOperation()
    work.addExecutionBlock { [weak work, weak self] in
      let result = MenuReader.read(pid) { work?.isCancelled != false }
      DispatchQueue.main.async { [weak self] in
        guard let self, self.token == key else { return }
        self.live = result.items
        self.partial = result.partial
        self.reading = false
      }
    }
    request = work
    worker.async { work.start() }
  }
  func star(_ row: Shortcut) {
    if !stars.insert(row.identity).inserted { stars.remove(row.identity) }
    prefs.set(Array(stars), forKey: "stars." + target.scope)
  }
  func save(_ row: Shortcut) {
    if !personal.contains(row) { personal.insert(row, at: 0) }
    store()
    editing = false
    query = ""
    filter = .all
    focus += 1
  }
  func remove(_ row: Shortcut) {
    personal.removeAll { $0 == row }
    store()
  }
  private func store() {
    prefs.set(try? JSONEncoder().encode(personal), forKey: "mine." + target.scope)
  }
}
