import Foundation

struct Shortcut: Identifiable, Codable, Hashable {
  let group: String
  let name: String
  let keys: String
  var enabled = true
  var id: String { group + "\u{1f}" + name + "\u{1f}" + keys }
  init(_ group: String, _ name: String, _ keys: String, enabled: Bool = true) {
    self.group = group
    self.name = name
    self.keys = keys
    self.enabled = enabled
  }
  var identity: String { name.lowercased().replacingOccurrences(of: "…", with: "") + "\t" + keys }

  static func normalize(_ text: String) -> String {
    var result = text.lowercased()
    for (symbol, word) in [
      ("⌘", "cmd"), ("⇧", "shift"), ("⌥", "opt"), ("⌃", "ctrl"), ("↩", "return"), ("⌫", "delete"),
      ("⇥", "tab"), ("←", "left"), ("→", "right"), ("↑", "up"), ("↓", "down"),
    ] {
      result = result.replacingOccurrences(of: symbol, with: " " + word + " ")
    }
    return result
  }
  func matches(_ words: [Substring]) -> Bool {
    if words.isEmpty { return true }
    let aliases: [Substring: Substring] = [
      "command": "cmd", "control": "ctrl", "option": "opt", "alt": "opt", "enter": "return",
    ]
    let action = (name + " " + group).lowercased()
    let keys = Self.normalize(keys).split(whereSeparator: { $0.isWhitespace })
    let shortcutSearch = words.contains { ["cmd", "ctrl", "opt", "shift", "alt"].contains($0) }
    return words.allSatisfy { word in
      if keys.contains(aliases[word] ?? word) { return true }
      if shortcutSearch && word.count == 1 { return false }
      return action.contains(word)
    }
  }

}

enum Keys {
  static func prefix(_ bits: Int) -> String {
    (bits & 4 != 0 ? "⌃" : "") + (bits & 2 != 0 ? "⌥" : "") + (bits & 1 != 0 ? "⇧" : "")
      + (bits & 8 == 0 ? "⌘" : "")
  }
  static let glyphs = [
    2: "⇥", 3: "⇤", 4: "⌤", 9: "Space", 10: "⌦", 11: "↩", 12: "↩", 13: "↩", 23: "⌫", 27: "Esc",
    28: "Clear", 98: "⇞", 100: "←", 101: "→", 102: "↖", 104: "↑", 105: "↘", 106: "↓", 107: "⇟",
  ]
  static let virtual = [
    36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 53: "Esc", 76: "⌤", 115: "↖", 116: "⇞", 117: "⌦",
    119: "↘", 121: "⇟", 123: "←", 124: "→", 125: "↓", 126: "↑",
  ]
  static let functions = [
    122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, 105, 107, 113, 106, 64, 79, 80, 90,
  ]
  static let specials = [
    " ": "Space", "\t": "⇥", "\r": "↩", "\u{8}": "⌫", "\u{7f}": "⌫", "\u{1b}": "Esc", "\u{1c}": "←",
    "\u{1d}": "→", "\u{1e}": "↑", "\u{1f}": "↓", "\u{f700}": "↑", "\u{f701}": "↓", "\u{f702}": "←",
    "\u{f703}": "→", "\u{f728}": "⌦", "\u{f729}": "↖", "\u{f72b}": "↘", "\u{f72c}": "⇞",
    "\u{f72d}": "⇟",
  ]
  static func key(_ raw: String, glyph: Int = 0, code: Int = -1) -> String? {
    if let symbol = glyphs[glyph] { return symbol }
    if (111...122).contains(glyph) { return "F\(glyph-110)" }
    if (135...137).contains(glyph) { return "F\(glyph-122)" }
    if (143...146).contains(glyph) { return "F\(glyph-127)" }
    if let symbol = specials[raw] { return symbol }
    if let n = raw.unicodeScalars.first?.value, (0xf704...0xf726).contains(n) {
      return "F\(n-0xf703)"
    }
    if !raw.isEmpty && raw != "\0" { return raw.uppercased() }
    if let i = functions.firstIndex(of: code) { return "F\(i+1)" }
    return virtual[code]
  }
}

enum Guides {
  static let apps = [
    ("com.apple.FinalCutApp", "Final Cut Pro"),
    ("com.microsoft.VSCode", "Visual Studio Code"),
    ("com.google.Chrome", "Google Chrome"),
    ("com.brave.Browser", "Brave Browser"),
    ("com.apple.Safari", "Safari"),
    ("com.apple.finder", "Finder"),
    ("com.apple.Terminal", "Terminal"),
    ("macOS", "macOS"),
  ]
  static func rows(_ group: String, _ items: [(String, String)]) -> [Shortcut] {
    items.map { Shortcut(group, $0.0, $0.1) }
  }
  static let common = rows(
    "Common Mac shortcuts",
    [
      ("Copy", "⌘C"), ("Paste", "⌘V"), ("Cut", "⌘X"), ("Undo", "⌘Z"), ("Redo", "⇧⌘Z"),
      ("Select all", "⌘A"), ("Find", "⌘F"), ("Save", "⌘S"), ("Print", "⌘P"),
      ("Close window or tab", "⌘W"), ("Settings", "⌘,"), ("Hide app", "⌘H"), ("Minimize", "⌘M"),
      ("Quit app", "⌘Q"),
    ])
  static let system = rows(
    "macOS",
    [
      ("Switch apps", "⌘⇥"), ("Cycle windows of the same app", "⌘`"), ("Spotlight", "⌘Space"),
      ("Screenshot a selection", "⇧⌘4"), ("Capture screen", "⇧⌘3"),
      ("Screen recording controls", "⇧⌘5"), ("Lock screen", "⌃⌘Q"), ("Force Quit window", "⌥⌘Esc"),
      ("Emoji & symbols", "⌃⌘Space"),
    ])
  static let browser =
    rows(
      "Tabs & windows",
      [
        ("New tab", "⌘T"), ("Reopen closed tab", "⇧⌘T"), ("New window", "⌘N"),
        ("New private window", "⇧⌘N"), ("Next tab", "⌃⇥"), ("Previous tab", "⌃⇧⇥"),
        ("Go to last tab", "⌘9"),
      ])
    + rows(
      "Browsing",
      [
        ("Address bar", "⌘L"), ("Back", "⌘["), ("Forward", "⌘]"), ("Reload page", "⌘R"),
        ("Bookmark page", "⌘D"), ("Zoom in", "⌘+"), ("Zoom out", "⌘−"), ("Find next", "⌘G"),
      ])
  static let editor =
    rows(
      "Workspace",
      [
        ("Command palette", "⇧⌘P"), ("Open file by name", "⌘P"), ("Keyboard shortcuts", "⌘K ⌘S"),
        ("Show or hide sidebar", "⌘B"), ("Integrated terminal", "⌃`"), ("Search files", "⇧⌘F"),
        ("Go to line", "⌃G"), ("Go to symbol", "⇧⌘O"), ("Split editor", "⌘\\"),
        ("Format document", "⌥⇧F"),
      ])
    + rows(
      "Editing",
      [
        ("Toggle line comment", "⌘/"), ("Toggle block comment", "⌥⇧A"), ("Move line up", "⌥↑"),
        ("Move line down", "⌥↓"), ("Copy line down", "⌥⇧↓"), ("Delete line", "⇧⌘K"),
        ("Select next match", "⌘D"), ("Select all matches", "⇧⌘L"), ("Rename symbol", "F2"),
        ("Go to definition", "F12"), ("Toggle word wrap", "⌥Z"),
      ])
  static let finder = rows(
    "Folders & files",
    [
      ("New folder", "⇧⌘N"), ("New Finder window", "⌘N"), ("Go to folder", "⇧⌘G"),
      ("Go to parent folder", "⌘↑"), ("Open selection", "⌘↓"), ("Quick Look", "Space"),
      ("Rename", "↩"), ("Move to Trash", "⌘⌫"), ("Move copied items here", "⌥⌘V"),
      ("Get info", "⌘I"), ("Duplicate", "⌘D"), ("Show hidden files", "⇧⌘."),
      ("Applications", "⇧⌘A"), ("Downloads", "⌥⌘L"), ("Home folder", "⇧⌘H"),
    ])
  static let terminal =
    rows(
      "Terminal",
      [
        ("New tab", "⌘T"), ("New window", "⌘N"), ("Clear screen and scrollback", "⌘K"),
        ("Next tab", "⇧⌘]"), ("Previous tab", "⇧⌘["),
      ])
    + rows(
      "Shell defaults",
      [
        ("Interrupt process", "⌃C"), ("End of input", "⌃D"), ("Suspend process", "⌃Z"),
        ("Search history", "⌃R"), ("Clear screen", "⌃L"), ("Start of line", "⌃A"),
        ("End of line", "⌃E"), ("Delete to end of line", "⌃K"), ("Delete previous word", "⌃W"),
      ])
  static let cut = rows(
    "Timeline",
    [
      ("Blade", "⌘B"), ("Blade All", "⇧⌘B"), ("Select tool", "A"), ("Blade tool", "B"),
      ("Trim tool", "T"), ("Range Selection tool", "R"), ("Mark In", "I"), ("Mark Out", "O"),
      ("Append", "E"), ("Connect", "Q"), ("Insert", "W"), ("Overwrite", "D"), ("Add marker", "M"),
      ("Play or pause", "Space"), ("Play backward", "J"), ("Stop", "K"), ("Play forward", "L"),
      ("Command editor", "⌥⌘K"),
    ])
  static func load(_ bundle: String, url: URL?) -> [Shortcut] {
    switch bundle.lowercased() {
    case "com.apple.finalcutapp", "com.apple.finalcut", "com.apple.finalcuttrial":
      let commands = finalCut(url)
      return commands.isEmpty ? cut : commands
    case "com.microsoft.vscode", "com.microsoft.vscodeinsiders", "com.google.antigravity-ide":
      return editor + common
    case "com.google.chrome", "com.brave.browser", "com.apple.safari", "com.microsoft.edgemac":
      return browser + common
    case "com.apple.finder": return finder + common
    case "com.apple.terminal", "com.googlecode.iterm2": return terminal
    default: return common + system
    }
  }
  static func finalCut(_ app: URL?) -> [Shortcut] {
    guard let app else { return [] }
    let root = app.appendingPathComponent("Contents/Resources/en.lproj")
    func read(_ filename: String) -> [String: Any] {
      guard let data = try? Data(contentsOf: root.appendingPathComponent(filename)),
        let map = try? PropertyListSerialization.propertyList(from: data, format: nil)
          as? [String: Any]
      else { return [:] }
      return map
    }
    let names = read("NSProCommandNames.strings").merging(
      read("NSProCommandNamesAdditional.strings")
    ) { _, new in new }
    let special = [
      "NSLeftArrowFunctionKey": "←", "NSRightArrowFunctionKey": "→", "NSUpArrowFunctionKey": "↑",
      "NSDownArrowFunctionKey": "↓", "NSHomeFunctionKey": "↖", "NSEndFunctionKey": "↘",
      "NSTabCharacter": "⇥", "NSDeleteFunctionKey": "⌦", "NSDeleteCharacter": "⌫",
    ]
    var result = [Shortcut]()
    for (identifier, entry) in read("Default.commandset") {
      let name = names[identifier] as? String ?? identifier
      for item in (entry as? [Any] ?? [entry]) {
        guard let props = item as? [String: Any], let raw = props["characterString"] as? String,
          !raw.isEmpty
        else { continue }
        let mods = (props["modifiers"] as? String ?? "").split(separator: " ")
        let flags =
          (mods.contains("control") ? 4 : 0) | (mods.contains("option") ? 2 : 0)
          | (mods.contains("shift") ? 1 : 0) | (mods.contains("command") ? 0 : 8)
        let key = special[raw] ?? Keys.key(raw) ?? raw
        let pad = mods.contains("keypad") && !raw.hasPrefix("NS") ? "Num " : ""
        result.append(Shortcut("Final Cut Pro defaults", name, Keys.prefix(flags) + pad + key))
      }
    }
    return Array(Set(result)).sorted { ($0.name, $0.keys) < ($1.name, $1.keys) }
  }
}
