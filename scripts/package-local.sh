#!/bin/bash
# Builds the app, packs it with the engines of an existing build, signs it and installs it.
#   scripts/package-local.sh [--install]
# The engines (OmniRuntime, FastLLM) are copied from dist/Voxt Fast.app (scripts/build-app.sh output),
# so only the app itself is rebuilt. Signing uses the "Voxt Fast Local Signing" certificate when it is
# in the keychain: macOS then keeps the microphone and accessibility permissions across rebuilds,
# which it does not for ad hoc signatures. Output: dist-ui/Voxt Fast.app and dist-ui/Voxt-Fast-ui.zip.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
packages="${APP_SOURCE_PACKAGES:-$root/build/app-packages}"
engines="${ENGINES_APP:-$root/dist/Voxt Fast.app}"
identity="$(security find-identity -p codesigning | awk '/"Voxt Fast Local Signing"/ {print $2; exit}')"
identity="${identity:--}"

if ! nice -n 10 xcodebuild build -project Voxt/Voxt.xcodeproj -scheme Voxt -configuration Release \
    -destination 'platform=macOS,arch=arm64' -xcconfig Voxt/Config/Fast.xcconfig \
    -derivedDataPath build/app -skipPackagePluginValidation -skipMacroValidation \
    -clonedSourcePackagesDirPath "$packages" -disableAutomaticPackageResolution > build/package-local.log 2>&1; then
    grep -E 'error:' build/package-local.log | sort -u | head -40
    echo "build failed; log: build/package-local.log" >&2
    exit 1
fi

out=dist-ui
app="$out/Voxt Fast.app"
rm -rf "$out"
mkdir -p "$out"
ditto "build/app/Build/Products/Release/Voxt Fast.app" "$app"
res="$app/Contents/Resources"
ditto "$engines/Contents/Resources/OmniRuntime" "$res/OmniRuntime"
ditto "$engines/Contents/Resources/FastLLM" "$res/FastLLM"

sign() { codesign --force --sign "$identity" --timestamp=none "$@" 2>&1 | grep -v 'replacing existing signature' || true; }
for exe in "$res/OmniRuntime/bin"/* "$res/FastLLM/voxt-llm-engine"; do
    if [ -f "$exe" ] && file "$exe" | grep -q 'Mach-O'; then sign "$exe"; fi
done
for framework in "$app/Contents/Frameworks"/*.framework; do
    [ -d "$framework" ] && sign --deep "$framework"
done
sign --preserve-metadata=entitlements "$app"
codesign --verify --deep --strict "$app"
(cd "$out" && ditto -c -k --keepParent "Voxt Fast.app" Voxt-Fast-ui.zip)
echo "signed with: $identity"

if [ "${1:-}" = "--install" ]; then
    osascript -e 'tell application id "com.voxt.Voxt.fast" to quit' >/dev/null 2>&1 || true
    for _ in $(seq 1 30); do pgrep -f "Voxt Fast.app/Contents/MacOS/Voxt Fast" >/dev/null || break; sleep 0.5; done
    rm -rf "/Applications/Voxt Fast.app"
    ditto "$app" "/Applications/Voxt Fast.app"
    open "/Applications/Voxt Fast.app"
    echo "installed /Applications/Voxt Fast.app"
fi
