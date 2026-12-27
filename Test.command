#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p build/cache
swiftc -swift-version 5 -module-cache-path "$PWD/build/cache" -target "$(uname -m)-apple-macos13.0" Sources/{Shortcuts,MenuReader,Model}.swift Tests/main.swift -o build/tests
for f in "/Applications/Final Cut Pro Creator Studio.app" "/Applications/Final Cut Pro.app"; do
    if [[ -f "$f/Contents/Resources/en.lproj/Default.commandset" ]]; then
        exec build/tests "$f"
    fi
done
exec build/tests
