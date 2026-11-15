#!/bin/bash
# Builds the app (Release, fast profile, offline) and renders main-window pages to PNG.
#   scripts/ui-snapshot.sh OUT_DIR [tabs] [light|dark]
# Builds are serialized with a lock so parallel worktrees do not compete for the CPU.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="$(mkdir -p "$1" && cd "$1" && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
packages="${APP_SOURCE_PACKAGES:-$HOME/Downloads/projects/voxt-fast/build/app-packages}"
lock=/tmp/voxt-ui-build.lock
until mkdir "$lock" 2>/dev/null; do sleep 3; done
trap 'rmdir "$lock"' EXIT
if ! nice -n 10 xcodebuild build -project "$root/Voxt/Voxt.xcodeproj" -scheme Voxt -configuration Release \
    -destination 'platform=macOS,arch=arm64' -xcconfig "$root/Voxt/Config/Fast.xcconfig" \
    -derivedDataPath "$root/build/app" -skipPackagePluginValidation -skipMacroValidation \
    -clonedSourcePackagesDirPath "$packages" -disableAutomaticPackageResolution > "$root/build/ui-build.log" 2>&1; then
    grep -E 'error:' "$root/build/ui-build.log" | sort -u | head -40
    echo "build failed; log: $root/build/ui-build.log" >&2
    exit 1
fi
app="$root/build/ui-snapshot/Voxt Fast.app"
rm -rf "$app"; mkdir -p "$(dirname "$app")"
ditto "$root/build/app/Build/Products/Release/Voxt Fast.app" "$app"
find "$app/Contents/Frameworks" -maxdepth 1 -name "*.framework" -exec codesign --force --deep --sign - --timestamp=none {} \; 2>/dev/null || true
codesign --force --sign - --timestamp=none --preserve-metadata=entitlements "$app"
rm -f "$out"/*.png
VOXT_UI_SNAPSHOT_DIR="$out" VOXT_UI_SNAPSHOT_TABS="${2:-}" VOXT_UI_SNAPSHOT_APPEARANCE="${3:-light}" \
    "$app/Contents/MacOS/Voxt Fast" > "$root/build/ui-snapshot.log" 2>&1 || true
ls "$out"
