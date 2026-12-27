import SwiftUI

private typealias LocalState<T> = SwiftUI.State<T>

private let ocean = Color(red: 0.12, green: 0.52, blue: 0.92)

struct Keycaps: View {
  let keys: String
  var caps: [String] {
    let prefix = keys.prefix { "⌃⌥⇧⌘".contains($0) }
    let tail = String(keys.dropFirst(prefix.count))
    return prefix.map(String.init) + (tail.isEmpty ? [] : [tail])
  }
  var body: some View {
    HStack(spacing: 3) {
      ForEach(Array(caps.enumerated()), id: \.offset) { _, cap in
        Text(cap).font(.system(size: 12, weight: .medium, design: .rounded))
          .lineLimit(1).padding(.horizontal, 4).frame(minWidth: 22, minHeight: 22)
          .background(.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 5))
          .overlay(RoundedRectangle(cornerRadius: 5).stroke(.primary.opacity(0.13), lineWidth: 0.7))
      }
    }.accessibilityElement(children: .ignore).accessibilityLabel(keys)
  }
}

struct CommandRow: View {
  let row: Shortcut
  let model: Model
  let saved: Bool
  @LocalState private var hovered = false
  var body: some View {
    HStack(spacing: 9) {
      Button {
        model.star(row)
      } label: {
        Image(systemName: saved ? "star.fill" : "star")
          .foregroundStyle(saved ? Color.orange : Color.secondary.opacity(hovered ? 1 : 0.45))
          .frame(width: 20, height: 24).contentShape(Rectangle())
      }.buttonStyle(.plain).help(saved ? "Unstar" : "Star this shortcut")
      Text(row.name).lineLimit(1).truncationMode(.middle)
        .foregroundStyle(row.enabled ? Color.primary : Color.secondary)
        .help(row.name + (row.enabled ? "" : " • Currently unavailable"))
      Spacer(minLength: 0)
      if row.group == "My shortcuts" {
        Button {
          model.remove(row)
        } label: {
          Image(systemName: "trash").foregroundStyle(.secondary)
        }
        .buttonStyle(.plain).help("Remove personal shortcut")
      }
      Keycaps(keys: row.keys).layoutPriority(1).opacity(row.enabled ? 1 : 0.6)
    }
    .frame(height: 33).padding(.horizontal, 7)
    .background(hovered ? ocean.opacity(0.09) : Color.clear, in: RoundedRectangle(cornerRadius: 7))
    .onHover { hovered = $0 }
    .contextMenu {
      Button("Copy shortcut") {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(row.keys, forType: .string)
      }
      Button(saved ? "Unstar" : "Star") { model.star(row) }
    }
  }
}

struct SheetView: View {
  @ObservedObject var model: Model
  let close: () -> Void
  @FocusState private var focus: Int?
  @LocalState private var label = ""
  @LocalState private var combo = ""
  private var cleanName: String { label.trimmingCharacters(in: .whitespacesAndNewlines) }
  private var cleanKeys: String { combo.trimmingCharacters(in: .whitespacesAndNewlines) }

  var body: some View {
    VStack(spacing: 0) {
      header
      if model.editing {
        editor
      } else {
        search
        tabs
        Divider()
        if model.target.process != nil { status }
        results
      }
      Divider()
      footer
    }
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(
        .primary.opacity(0.12), lineWidth: 1)
    )
    .tint(ocean)
    .onAppear { focus = 0 }
    .onChange(of: model.focus) { _ in focus = 0 }
    .onExitCommand { escape() }
  }
  func escape() {
    if model.editing {
      model.editing = false
      focus = 0
    } else if !model.query.isEmpty {
      model.query = ""
    } else {
      close()
    }
  }
  var header: some View {
    HStack(spacing: 10) {
      if let icon = model.target.icon {
        Image(nsImage: icon).resizable().frame(width: 34, height: 34)
      } else {
        Image(systemName: "keyboard").font(.title).foregroundStyle(ocean).frame(
          width: 34, height: 34)
      }
      VStack(alignment: .leading, spacing: 2) {
        Text(model.target.process == nil ? "SHORTCUT GUIDE" : "ACTIVE APP")
          .font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(.secondary)
        Menu {
          if let active = model.running {
            Button("Active · " + active.name) { model.select(active) }
            Divider()
          }
          ForEach(Guides.apps, id: \.0) { id, name in
            Button(name) { model.select(Target(id, name)) }
          }
        } label: {
          HStack(spacing: 5) {
            Text(model.target.name).font(.system(size: 15, weight: .semibold)).lineLimit(1)
            Image(systemName: "chevron.down").font(.caption2).foregroundStyle(.secondary)
          }.fixedSize(horizontal: false, vertical: true)
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize(
          horizontal: false, vertical: true
        )
        .disabled(model.editing).help("Switch shortcut guide")
      }
      Spacer(minLength: 0)
      if !model.editing {
        Button {
          label = ""
          combo = ""
          model.editing = true
          focus = 1
        } label: {
          Image(systemName: "plus").frame(width: 22, height: 24)
        }.buttonStyle(.plain).help("Add a personal shortcut")
      }
      Menu {
        Button("Accessibility settings…") { permissions() }
        Button("Refresh menus") { model.refresh() }.disabled(model.target.process == nil)
        Divider()
        Button("Quit KeyPeek") { NSApp.terminate(nil) }
      } label: {
        Image(systemName: "ellipsis.circle").font(.system(size: 16))
      }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("KeyPeek options")
    }.padding(.horizontal, 17).padding(.top, 15).padding(.bottom, 12)
  }
  var search: some View {
    HStack(spacing: 8) {
      Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
      TextField("Search a command or keys…", text: $model.query)
        .textFieldStyle(.plain).focused($focus, equals: 0)
      if !model.query.isEmpty {
        Button {
          model.query = ""
          focus = 0
        } label: {
          Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
        }.buttonStyle(.plain)
      }
    }.padding(.horizontal, 10).frame(height: 34)
      .background(.background.opacity(0.75), in: RoundedRectangle(cornerRadius: 9))
      .overlay(
        RoundedRectangle(cornerRadius: 9).strokeBorder(
          focus == 0 ? ocean.opacity(0.6) : Color.secondary.opacity(0.2))
      )
      .padding(.horizontal, 15)
  }
  var tabs: some View {
    HStack(spacing: 4) {
      ForEach(Filter.allCases, id: \.self) { item in
        let current = model.filter == item
        Button {
          model.filter = item
          focus = 0
        } label: {
          HStack(spacing: 4) {
            if item == .starred { Image(systemName: "star.fill").font(.system(size: 10)) }
            Text(item.rawValue)
          }.font(.system(size: 12, weight: .medium))
            .foregroundStyle(current ? Color.white : Color.secondary)
            .frame(maxWidth: .infinity, minHeight: 25)
            .background(current ? ocean : Color.clear, in: RoundedRectangle(cornerRadius: 7))
            .contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(item == .live && model.target.process == nil)
      }
    }.padding(.horizontal, 15).padding(.vertical, 10)
  }
  func permissions() {
    close()
    let options =
      [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
    _ = AXIsProcessTrustedWithOptions(options)
    if let url = URL(
      string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    {
      NSWorkspace.shared.open(url)
    }
  }
  var status: some View {
    HStack(spacing: 6) {
      if !model.allowed {
        Image(systemName: "lock").foregroundStyle(.secondary)
        Text("Allow Accessibility to read app menus.")
        Spacer()
        Button("Enable…") { permissions() }.buttonStyle(.link)
      } else if model.reading {
        ProgressView().controlSize(.small)
        Text("Reading menus…")
        Spacer()
      } else {
        Circle().fill(model.live.isEmpty || model.partial ? Color.orange : Color.green).frame(
          width: 6, height: 6)
        Text(
          model.live.isEmpty
            ? "No menu shortcuts available"
            : "\(model.live.count) menu shortcuts" + (model.partial ? " · partial" : ""))
        Spacer()
        Button {
          model.refresh()
        } label: {
          Image(systemName: "arrow.clockwise")
        }.buttonStyle(.plain).help("Refresh")
      }
    }.font(.system(size: 11)).foregroundStyle(.secondary).padding(.horizontal, 17).frame(height: 31)
  }
  var results: some View {
    let groups = model.groups
    return Group {
      if groups.isEmpty {
        VStack(spacing: 9) {
          Image(systemName: model.filter == .starred ? "star" : "magnifyingglass").font(.title)
          Text(
            !model.query.isEmpty
              ? "No matching shortcuts"
              : model.filter == .starred
                ? "Star a shortcut to find it here."
                : model.reading ? "Reading menus…" : "Try the Defaults tab.")
        }.foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(groups, id: \.0) { group, rows in
              HStack {
                Text(group).lineLimit(1).truncationMode(.middle)
                Spacer()
                Text("\(rows.count)").monospacedDigit()
              }.font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                .padding(.horizontal, 9).padding(.top, 10).padding(.bottom, 4)
              ForEach(rows) { row in
                CommandRow(row: row, model: model, saved: model.stars.contains(row.identity))
              }
            }
          }.padding(.horizontal, 8).padding(.bottom, 12)
        }.id(model.target.id + model.filter.rawValue + model.query)
      }
    }.frame(maxWidth: .infinity, maxHeight: .infinity)
  }
  var editor: some View {
    VStack(alignment: .leading, spacing: 12) {
      Divider()
      Text("Add a shortcut").font(.headline)
      Text("Save a note for this app. This won’t change the app’s key bindings.").foregroundStyle(
        .secondary)
      TextField("Command name", text: $label).focused($focus, equals: 1)
      TextField("Keys, e.g. ⌘B or Cmd B", text: $combo).focused($focus, equals: 2)
      HStack {
        ForEach(["⌃", "⌥", "⇧", "⌘", "↩", "⌫", "⇥"], id: \.self) { symbol in
          Button(symbol) {
            combo += symbol
            focus = 2
          }
        }
      }
      Spacer()
      HStack {
        Spacer()
        Button("Cancel") {
          model.editing = false
          focus = 0
        }
        Button("Save") { model.save(Shortcut("My shortcuts", cleanName, cleanKeys)) }
          .keyboardShortcut(.defaultAction)
          .disabled(
            cleanName.isEmpty || cleanKeys.isEmpty || cleanKeys.count > 24 || cleanName.count > 120)
      }
    }.padding(18).textFieldStyle(.roundedBorder)
  }
  var footer: some View {
    HStack(spacing: 5) {
      Image(systemName: "keyboard")
      Text("KeyPeek").fontWeight(.medium)
      Spacer()
      Text(model.hasHotkey ? "⌃⌥K   Toggle" : "Hotkey unavailable")
      Text("·").padding(.horizontal, 3)
      Button("Esc   Close") { close() }.buttonStyle(.plain)
    }.font(.system(size: 11)).foregroundStyle(.secondary).padding(.horizontal, 17).frame(height: 35)
  }
}
