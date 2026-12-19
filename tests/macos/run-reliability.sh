#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
sdk="${SDKROOT:-$(xcrun --sdk macosx --show-sdk-path)}"
sparkle="$PWD/Vendor/Sparkle/Sparkle.xcframework/macos-arm64_x86_64"
sources=()
for file in Caelvyr/Sources/*.swift; do
    [[ "$file" == */CaelvyrMain.swift ]] || sources+=("$file")
done
xcrun swiftc -swift-version 5 -sdk "$sdk" -target "$(uname -m)-apple-macosx13.0" -parse-as-library \
    -F "$sparkle" -Xlinker -rpath -Xlinker "$sparkle" "${sources[@]}" tests/macos/Reliability.swift tests/macos/AgentRunTests.swift \
    -o "$work/reliability"
"$work/reliability"
