#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
service="$1/Contents/XPCServices/com.novatechnologies.novacopilot.Pointer.xpc"
sdk="${SDKROOT:-$(xcrun --sdk macosx --show-sdk-path)}"
temp="$(mktemp -d "${TEMP_DIR:-${TMPDIR:-/tmp}}/pointer.XXXXXX")"
trap 'rm -rf "$temp"' EXIT
mkdir -p "$service/Contents/MacOS"
cp "$root/ComputerService/Info.plist" "$service/Contents/Info.plist"
inputs=()
for arch in ${ARCHS:-arm64 x86_64}; do
    xcrun swiftc -swift-version 5 -O -sdk "$sdk" -target "$arch-apple-macosx13.0" \
        "$root/Caelvyr/Sources/PointerProtocol.swift" "$root/ComputerService/main.swift" -o "$temp/$arch"
    inputs+=("$temp/$arch")
done
xcrun lipo -create "${inputs[@]}" -output "$service/Contents/MacOS/Pointer"
codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" --timestamp=none "$service"
codesign --verify --strict "$service"
