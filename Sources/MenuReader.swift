import ApplicationServices
import Foundation

enum MenuReader {
  struct Result {
    var items: [Shortcut] = []
    var partial = false
  }
  private static let attributes =
    [
      "AXTitle", "AXMenuItemCmdChar", "AXMenuItemCmdModifiers", "AXMenuItemCmdGlyph",
      "AXMenuItemCmdVirtualKey", "AXEnabled", "AXChildren", "AXRole",
    ] as CFArray
  static func read(_ pid: pid_t, cancelled: () -> Bool) -> Result {
    let app = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(app, 0.45)
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(app, kAXMenuBarAttribute as CFString, &value) == .success,
      let value, CFGetTypeID(value) == AXUIElementGetTypeID()
    else { return Result() }
    let bar = value as! AXUIElement
    var children: CFTypeRef?
    guard
      AXUIElementCopyAttributeValue(bar, kAXChildrenAttribute as CFString, &children) == .success,
      let top = children as? [AXUIElement]
    else { return Result() }
    var seen = Set<String>()
    var result = Result()
    var remaining = 2500
    let limit = ProcessInfo.processInfo.systemUptime + 4
    func visit(_ item: AXUIElement, path: [String], depth: Int) {
      if cancelled() || result.partial { return }
      if depth > 10 { return }
      if remaining <= 0 || ProcessInfo.processInfo.systemUptime >= limit {
        result.partial = true
        return
      }
      remaining -= 1
      var response: CFArray?
      guard AXUIElementCopyMultipleAttributeValues(item, attributes, [], &response) == .success,
        let data = response as? [Any], data.count == 8
      else { return }
      let title = (data[0] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      let role = data[7] as? String
      if role == "AXMenuItem", !title.isEmpty,
        let key = Keys.key(
          data[1] as? String ?? "", glyph: data[3] as? Int ?? 0, code: data[4] as? Int ?? -1)
      {
        let keys = Keys.prefix(data[2] as? Int ?? 0) + key
        let row = Shortcut(
          path.joined(separator: " › "), title, keys, enabled: data[5] as? Bool ?? true)
        if seen.insert(row.id).inserted { result.items.append(row) }
      }
      if let children = data[6] as? [AXUIElement] {
        let next = title.isEmpty || role == "AXMenu" ? path : path + [title]
        for child in children { visit(child, path: next, depth: depth + 1) }
      }
    }
    // macOS puts the system Apple menu before the application's own menus.
    for child in top.dropFirst() { visit(child, path: [], depth: 0) }
    return result
  }
}
