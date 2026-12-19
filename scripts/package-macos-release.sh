#!/bin/bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 <output-directory> [derived-data-directory]" >&2
  exit 64
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
output_dir="$1"
if [[ $# -eq 2 ]]; then
  derived_data="$2"
else
  derived_data="$(mktemp -d "${TMPDIR:-/tmp}/nova-derived.XXXXXX")"
fi
output_dir="$(mkdir -p "$output_dir" && cd "$output_dir" && pwd)"
derived_data="$(mkdir -p "$derived_data" && cd "$derived_data" && pwd)"
project="$repo_root/Caelvyr.xcodeproj"
scheme="Caelvyr"
app="$derived_data/Build/Products/Release/Caelvyr.app"
entitlements="$repo_root/Caelvyr/Caelvyr.entitlements"
version="$(sed -n 's/.*MARKETING_VERSION = \([^;]*\);.*/\1/p' "$project/project.pbxproj" | tail -1)"
if [[ -z "$version" ]]; then
  echo "Could not read MARKETING_VERSION from $project/project.pbxproj" >&2
  exit 65
fi

xcodebuild \
  -jobs 1 \
  -project "$project" \
  -scheme "$scheme" \
  -configuration Release \
  -destination 'platform=macOS' \
  -derivedDataPath "$derived_data" \
  ARCHS='arm64 x86_64' \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_IDENTITY=- \
  CODE_SIGNING_REQUIRED=YES \
  CODE_SIGNING_ALLOWED=YES \
  ENABLE_HARDENED_RUNTIME=NO \
  build

if [[ ! -d "$app" ]]; then
  echo "Xcode did not produce the expected app bundle: $app" >&2
  exit 66
fi

pointer="$app/Contents/XPCServices/com.novatechnologies.novacopilot.Pointer.xpc"
codesign --verify --strict "$pointer"
pointer_archs="$(lipo -archs "$pointer/Contents/MacOS/Pointer")"
[[ " $pointer_archs " == *" arm64 "* && " $pointer_archs " == *" x86_64 "* ]] || exit 71

# Keep the outer ad-hoc signature consistent with this non-notarized distribution.
# Do not use --deep or --options runtime: Sparkle ships separately signed XPC helpers,
# and library validation cannot validate third-party Team IDs when this app has none.
bundle_identifier="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Contents/Info.plist")"
if [[ ! "$bundle_identifier" =~ ^[A-Za-z0-9.-]+$ ]]; then
  echo "Invalid bundle identifier for Sparkle entitlements: $bundle_identifier" >&2
  exit 70
fi
resolved_entitlements="$(mktemp "$output_dir/.nova-entitlements.XXXXXX.plist")"
trap 'rm -f "$resolved_entitlements"' EXIT
sed "s/\\\$(PRODUCT_BUNDLE_IDENTIFIER)/${bundle_identifier}/g" "$entitlements" > "$resolved_entitlements"
if grep -Fq '$(PRODUCT_BUNDLE_IDENTIFIER)' "$resolved_entitlements"; then
  echo "Could not resolve the Sparkle XPC service names in the entitlements." >&2
  exit 70
fi
codesign --force --sign - --entitlements "$resolved_entitlements" --timestamp=none "$app"
rm -f "$resolved_entitlements"
trap - EXIT
codesign --verify --deep --strict --verbose=2 "$app"

main_signature="$(codesign -dv --verbose=4 "$app" 2>&1)"
if grep -q 'flags=.*runtime' <<<"$main_signature"; then
  echo "Unexpected Hardened Runtime flag on ad-hoc app; Sparkle may fail library validation." >&2
  exit 70
fi

stage="$(mktemp -d "$output_dir/.nova-stage.XXXXXX")"
sparkle_stage="$(mktemp -d "$output_dir/.nova-sparkle-stage.XXXXXX")"
trap 'rm -rf "$stage" "$sparkle_stage"' EXIT
ditto "$app" "$stage/Caelvyr.app"
ln -s /Applications "$stage/Applications"
zip_path="$output_dir/Caelvyr-${version}.zip"
dmg_path="$output_dir/Caelvyr-${version}.dmg"
# Existing Sparkle installs use the legacy bundle path. Keep that archive entry
# for in-place updates; fresh installs from the DMG use Caelvyr.app.
ditto "$app" "$sparkle_stage/NOVA Copilot.app"
ditto -c -k --sequesterRsrc --keepParent "$sparkle_stage/NOVA Copilot.app" "$zip_path"
hdiutil create -volname "Caelvyr ${version}" -srcfolder "$stage" -ov -format UDZO "$dmg_path"

echo "Built ad-hoc signed Caelvyr ${version}."
echo "App: $app"
echo "Sparkle ZIP: $zip_path"
echo "DMG: $dmg_path"
