#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
sdk="${SDKROOT:-$(xcrun --sdk macosx --show-sdk-path)}"
# Some standalone Command Line Tools ship SDK 27 without SwiftUIMacros.
# Honor explicit SDK choices and use the installed 26.x SDK in that case.
if [[ -z "${SDKROOT:-}" && "$(xcode-select -p)" == /Library/Developer/CommandLineTools &&
      -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk &&
      ! -e /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/libSwiftUIMacros.dylib &&
      "$(xcrun --sdk macosx --show-sdk-version)" == 27.* ]]; then
    sdk=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk
fi
sparkle="$PWD/Vendor/Sparkle/Sparkle.xcframework/macos-arm64_x86_64"
sources=()
for file in Caelvyr/Sources/*.swift; do
    [[ "$file" == */CaelvyrMain.swift ]] || sources+=("$file")
done
xcrun swiftc -D CAELVYR_TESTING -j 4 -swift-version 5 -sdk "$sdk" -target "$(uname -m)-apple-macosx13.0" -parse-as-library \
    -F "$sparkle" -Xlinker -rpath -Xlinker "$sparkle" "${sources[@]}" tests/macos/Reliability.swift tests/macos/AgentRunTests.swift tests/macos/MediaTests.swift tests/macos/ClipboardTests.swift tests/macos/CaptureTests.swift tests/macos/OrbitTests.swift tests/macos/PerkTests.swift \
    -o "$work/reliability"
"$work/reliability"
