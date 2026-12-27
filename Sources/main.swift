import AppKit
import Carbon.HIToolbox
import SwiftUI

final class ShortcutPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }
  override func cancelOperation(_ sender: Any?) { orderOut(sender) }
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    // Accessory apps do not inherit the usual Edit menu.
    if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
      let editor = firstResponder as? NSTextView
    {
      switch event.charactersIgnoringModifiers {
      case "a": editor.selectAll(nil)
      case "v": editor.paste(nil)
      case "c": editor.copy(nil)
      case "x": editor.cut(nil)
      case "z": editor.undoManager?.undo()
      default: return super.performKeyEquivalent(with: event)
      }
      return true
    }
    return super.performKeyEquivalent(with: event)
  }
}
final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  private let model = Model()
  private var item: NSStatusItem!
  private var panel: ShortcutPanel!
  private var key: EventHotKeyRef?
  private var previous: NSRunningApplication?
  private var listener: NSObjectProtocol?
  private var lastHide: TimeInterval = -1
  func applicationDidFinishLaunching(_ notification: Notification) {
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    if let button = item.button {
      button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "KeyPeek")
      if button.image == nil { button.title = "⌘?" }
      button.target = self
      button.action = #selector(clicked)
      button.sendAction(on: [.leftMouseDown, .rightMouseDown])
    }
    panel = ShortcutPanel(
      contentRect: NSRect(x: 0, y: 0, width: 410, height: 540),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    panel.isReleasedWhenClosed = false
    panel.backgroundColor = .clear
    panel.isOpaque = false
    panel.hasShadow = true
    panel.level = .popUpMenu
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    panel.hidesOnDeactivate = false
    panel.delegate = self
    panel.contentView = NSHostingView(
      rootView: SheetView(model: model, close: { [weak self] in self?.hide() }))
    remember(NSWorkspace.shared.frontmostApplication)
    listener = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
    ) { [weak self] note in
      guard let self,
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
        app.processIdentifier != ProcessInfo.processInfo.processIdentifier
      else { return }
      self.remember(app)
      if self.panel.isVisible && app.processIdentifier != self.model.running?.process {
        self.hide()
      }
    }
    register()
    item.button?.toolTip = model.hasHotkey ? "KeyPeek  ⌃⌥K" : "KeyPeek"
  }
  private func remember(_ app: NSRunningApplication?) {
    if let app, app.activationPolicy == .regular,
      app.processIdentifier != ProcessInfo.processInfo.processIdentifier
    {
      previous = app
    }
  }
  private func register() {
    var spec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let ok = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, ctx in
        guard let ctx, let event else { return OSStatus(eventNotHandledErr) }
        var identifier = EventHotKeyID()
        guard
          GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
            MemoryLayout<EventHotKeyID>.size, nil, &identifier) == noErr,
          identifier.signature == 0x4B50_656B, identifier.id == 1
        else { return OSStatus(eventNotHandledErr) }
        let delegate = Unmanaged<Delegate>.fromOpaque(ctx).takeUnretainedValue()
        delegate.toggle(center: true)
        return noErr
      }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
    guard ok == noErr else { return }
    model.hasHotkey =
      RegisterEventHotKey(
        UInt32(kVK_ANSI_K), UInt32(controlKey | optionKey),
        EventHotKeyID(signature: 0x4B50_656B, id: 1), GetApplicationEventTarget(), 0, &key) == noErr
  }
  @objc func clicked() {
    if NSApp.currentEvent?.type == .rightMouseDown {
      hide()
      let menu = NSMenu()
      let quit = menu.addItem(
        withTitle: "Quit KeyPeek", action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""
      )
      quit.target = NSApp
      if let button = item.button {
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height), in: button)
      }
    } else if ProcessInfo.processInfo.systemUptime - lastHide > 0.15 {
      toggle(center: false)
    }
  }
  func toggle(center: Bool) {
    if panel.isVisible {
      hide()
      return
    }
    remember(NSWorkspace.shared.frontmostApplication)
    let active = previous.flatMap { $0.isTerminated ? nil : Target($0) }
    model.running = active
    model.select(active ?? Target("macOS", "macOS"))
    let button = item.button?.window
    let pointer = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) }
    guard let screen = (center ? pointer : button?.screen) ?? NSScreen.main else { return }
    let area = screen.visibleFrame.insetBy(dx: 8, dy: 8)
    let w = min(410, area.width)
    let h = min(550, area.height)
    let anchor = center ? area.midX : button?.frame.midX ?? area.maxX
    let x = min(max(anchor - w / 2, area.minX), area.maxX - w)
    let y = center ? area.midY - h / 2 : area.maxY - h
    panel.setFrame(NSRect(x: x, y: y, width: w, height: h), display: false)
    panel.makeKeyAndOrderFront(nil)
    DispatchQueue.main.async { [weak self] in self?.model.focus += 1 }
  }
  func hide() {
    guard panel.isVisible else { return }
    lastHide = ProcessInfo.processInfo.systemUptime
    panel.orderOut(nil)
    model.stop()
  }
  func windowDidResignKey(_ notification: Notification) {
    DispatchQueue.main.async { [weak self] in
      guard let self, !self.panel.isKeyWindow else { return }
      self.hide()
    }
  }
  func applicationWillTerminate(_ notification: Notification) {
    if let key { UnregisterEventHotKey(key) }
    if let listener { NSWorkspace.shared.notificationCenter.removeObserver(listener) }
  }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = Delegate()
app.delegate = delegate
app.run()
