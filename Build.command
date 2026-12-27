#!/bin/zsh
set -eu
cd "${0:A:h}"
dest="$PWD/build/KeyPeek.app"
mkdir -p "$dest/Contents/MacOS" "$PWD/build/cache"
cp Info.plist "$dest/Contents/"
mkdir -p build/KeyPeek.iconset "$dest/Contents/Resources"
swiftc -module-cache-path "$PWD/build/cache" Icon.swift -o build/Icon
build/Icon
cp build/KeyPeek.icns "$dest/Contents/Resources/KeyPeek.icns"
swiftc -swift-version 5 -target "$(uname -m)-apple-macos13.0" -module-cache-path "$PWD/build/cache" -O Sources/*.swift -o "$dest/Contents/MacOS/KeyPeek"
codesign --force --sign - "$dest"
codesign --verify --strict "$dest"
echo "Built $dest"
if [[ "${1:-}" != "--build-only" ]]; then open -R "$dest"; fi
