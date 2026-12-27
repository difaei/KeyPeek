# KeyPeek

A macOS menu bar app that shows keyboard shortcuts for the app you're using. Press **Control + Option + K** or click the keyboard icon, then search by command name or keys.

<img src="docs/keypeek.png" width="360" alt="KeyPeek showing four Final Cut Pro commands matching Blade, including Command B for Blade and B for the Blade tool">

## Build on your Mac

Requires macOS 13 or later and Xcode with the Swift compiler. KeyPeek uses Apple frameworks and has no third-party dependencies.

```sh
git clone https://github.com/difaei/KeyPeek.git
cd KeyPeek
./Test.command
./Build.command
```

The build script reveals **KeyPeek.app** in Finder. Move it to Applications and open it. The script signs the app locally for your Mac. It does not produce a notarized installer.

## Find a shortcut

1. Open the app you want to use and press **⌃⌥K**. If another app has claimed that shortcut, use the keyboard icon in the menu bar.
2. Type a command such as `blade` or a key combination such as `cmd b`. Look under **Menus** for shortcuts exposed by the active app or **Defaults** for a reference guide.
3. Star commands to keep them handy for that app. Right-click a command to copy its shortcut. The **+** button saves a personal note without changing the app's key bindings.
4. Press **Esc** to clear a search or dismiss the panel. Right-click the menu bar icon to quit.

## How it works

KeyPeek uses AppKit to identify the frontmost app and SwiftUI to display results in a floating panel. With permission, it reads the app’s menu hierarchy through the macOS Accessibility API. Some apps expose only part of their shortcut list, and commands can change with the current selection.

The built-in guides work without Accessibility access. They cover Finder, Terminal, VS Code, Chrome, Brave, Safari and common Mac commands. For Final Cut Pro, KeyPeek reads the default command set from the installed app when available. Custom bindings can differ from these defaults.

## Privacy

For live menu access, choose **Enable** and review KeyPeek in **System Settings → Privacy & Security → Accessibility**. This is a broad macOS permission. You can leave it off and use the reference guides. KeyPeek reads menu items when you open or refresh the panel, registers a single global hotkey and stores stars and personal shortcuts locally. It has no network client or analytics.

## Tests

`./Test.command` checks shortcut decoding, search, favorites, per-app storage, filtering and guide data. If Final Cut Pro is installed in Applications with its English command set, it also checks the installed mappings for Blade and Stop. The test suite does not exercise live menu access in other apps.

Built by [Mohammed Jamal](https://www.simojamal.com).
