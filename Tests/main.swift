import ApplicationServices
import Foundation

var count = 0
func check(_ value: @autoclosure () -> Bool, _ context: String) {
  guard value() else { fatalError(context) }
  count += 1
}
let modifiers = [
  "⌘", "⇧⌘", "⌥⌘", "⌥⇧⌘", "⌃⌘", "⌃⇧⌘", "⌃⌥⌘", "⌃⌥⇧⌘", "", "⇧", "⌥", "⌥⇧", "⌃", "⌃⇧", "⌃⌥", "⌃⌥⇧",
]
for n in 0...15 { check(Keys.prefix(n) == modifiers[n], "modifier \(n)") }
check(Keys.key("", glyph: 100) == "←", "Arrow")
check(Keys.key("", code: 36) == "↩", "Return")
check(Keys.key("", code: 122) == "F1", "F1")
check(Keys.key("") == nil, "No key")
check(Keys.key(" ") == "Space", "Space")
check(Keys.key("\u{F70F}") == "F12", "F12")
check(Keys.key("b") == "B", "character")
let suite = "com.simojamal.KeyPeek.Test." + UUID().uuidString
let defaults = UserDefaults(suiteName: suite)!
defer { defaults.removePersistentDomain(forName: suite) }
let model = Model(defaults)
model.select(Target("com.microsoft.VSCode", "Code"))
model.query = "cmd shift p"
check(model.groups.flatMap(\.1).contains { $0.name == "Command palette" }, "text search")
model.query = "⌘/"
check(model.groups.flatMap(\.1).contains { $0.keys == "⌘/" }, "symbol search")
let extra = Shortcut("My shortcuts", "Test action", "⌃G")
model.save(extra)
model.save(extra)
check(model.personal == [extra], "custom dedup")
model.star(extra)
model.filter = .starred
check(model.groups.flatMap(\.1) == [extra], "starred")
model.select(Target("com.apple.finder", "Finder"))
check(model.stars.isEmpty && model.personal.isEmpty, "isolation")
model.select(Target("com.microsoft.VSCode", "Code"))
check(model.stars.contains(extra.identity) && model.personal == [extra], "persistence")
model.remove(extra)
check(model.personal.isEmpty, "delete")
let item = Shortcut("Edit", "Copy", "⌘C")
model.live = [item]
check(model.groups.flatMap(\.1).filter { $0.keys == "⌘C" }.count == 1, "Live/default duplicate")
model.filter = .live
check(model.groups.flatMap(\.1) == [item], "Live filter")
for (bundle, _) in Guides.apps {
  let guide = Guides.load(bundle, url: nil)
  check(!guide.isEmpty && Set(guide.map(\.id)).count == guide.count, bundle)
}
if let path = CommandLine.arguments.dropFirst().first {
  let rows = Guides.finalCut(URL(fileURLWithPath: path))
  print("Final Cut Pro:", rows.count, "bindings")
  print(
    rows.filter { ["⌘B", "B", "J", "K", "L", "⌥⌘K"].contains($0.keys) }.map {
      $0.name + " " + $0.keys
    })
  check(rows.count > 250, "Final Cut guide")
  check(rows.contains { $0.keys == "⌘B" && $0.name.lowercased().contains("blade") }, "Blade")
  check(rows.contains { $0.keys == "K" && $0.name.lowercased().contains("stop") }, "Stop")
}
print("Passed \(count) checks")
