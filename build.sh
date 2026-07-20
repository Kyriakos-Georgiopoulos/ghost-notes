#!/usr/bin/env bash
#
# Builds Ghost Notes into a runnable .app bundle using only the Swift compiler
# from Apple's Command Line Tools. No Xcode and no Apple ID required.
#
#   ./build.sh              build for this Mac's architecture
#   ./build.sh --universal  build a universal (arm64 + x86_64) binary
#   ./build.sh --install    also copy the result into /Applications
#
# Command Line Tools install (once):  xcode-select --install

set -euo pipefail

# ---- Settings ---------------------------------------------------------------

APP_NAME="GhostNotes"
DISPLAY_NAME="Ghost Notes"
BUNDLE_ID="com.ghostnotes.GhostNotes"   # change to a domain you control before distributing
VERSION="1.1.0"
BUILD_NUMBER="2"
MIN_MACOS="13.0"
COPYRIGHT="Copyright (c) 2026 Kyriakos Georgiopoulos. MIT License."

ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC_ROOT="$ROOT/Sources/GhostNotes"
BUILD_DIR="$ROOT/.build"
BUNDLE="$ROOT/$APP_NAME.app"
MACOS_DIR="$BUNDLE/Contents/MacOS"

FRAMEWORKS=(SwiftUI AppKit Combine Carbon ScreenCaptureKit CoreMedia CoreImage)

# ---- Argument parsing -------------------------------------------------------

UNIVERSAL=false
INSTALL=false
for arg in "$@"; do
  case "$arg" in
    --universal) UNIVERSAL=true ;;
    --install)   INSTALL=true ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

# ---- Preflight --------------------------------------------------------------

if ! command -v swiftc >/dev/null 2>&1; then
  cat >&2 <<'MSG'
Swift compiler not found. Install Apple's Command Line Tools, then retry:

    xcode-select --install

MSG
  exit 1
fi

# Collect sources. find keeps the build working no matter how files are nested.
# A read loop is used instead of `mapfile` so this runs on the bash 3.2 that
# ships with macOS.
SOURCES=()
while IFS= read -r f; do
  SOURCES+=("$f")
done < <(find "$SRC_ROOT" -name '*.swift' | sort)
if [ "${#SOURCES[@]}" -eq 0 ]; then
  echo "No Swift sources found under $SRC_ROOT" >&2
  exit 1
fi

# ---- Build ------------------------------------------------------------------

echo "==> Cleaning"
rm -rf "$BUNDLE" "$BUILD_DIR"
mkdir -p "$MACOS_DIR" "$BUNDLE/Contents/Resources" "$BUILD_DIR"

framework_flags() {
  for framework in "${FRAMEWORKS[@]}"; do printf -- '-framework %s ' "$framework"; done
}

compile_arch() {
  local arch="$1"
  local out="$2"
  echo "==> Compiling ($arch)"
  # shellcheck disable=SC2046
  swiftc \
    -O \
    -target "${arch}-apple-macos${MIN_MACOS}" \
    $(framework_flags) \
    -o "$out" \
    "${SOURCES[@]}"
}

if [ "$UNIVERSAL" = true ]; then
  compile_arch "arm64" "$BUILD_DIR/$APP_NAME-arm64"
  compile_arch "x86_64" "$BUILD_DIR/$APP_NAME-x86_64"
  echo "==> Creating universal binary"
  lipo -create -output "$MACOS_DIR/$APP_NAME" \
    "$BUILD_DIR/$APP_NAME-arm64" "$BUILD_DIR/$APP_NAME-x86_64"
else
  HOST_ARCH="$(uname -m)"
  compile_arch "$HOST_ARCH" "$MACOS_DIR/$APP_NAME"
fi

# ---- App icon ---------------------------------------------------------------

# Prefer the prebuilt AppIcon.icns. If it is missing but the .iconset and
# iconutil (macOS only) are present, build it. Either way the icon ends up in
# Contents/Resources and Info.plist points at it.
RESOURCES_DIR="$BUNDLE/Contents/Resources"
HAS_ICON=false
if [ -f "$ROOT/Resources/AppIcon.icns" ]; then
  echo "==> Installing app icon"
  cp "$ROOT/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
  HAS_ICON=true
elif [ -d "$ROOT/Resources/AppIcon.iconset" ] && command -v iconutil >/dev/null 2>&1; then
  echo "==> Building app icon from iconset"
  iconutil -c icns "$ROOT/Resources/AppIcon.iconset" -o "$RESOURCES_DIR/AppIcon.icns"
  HAS_ICON=true
else
  echo "==> No app icon found, skipping"
fi

ICON_KEYS=""
if [ "$HAS_ICON" = true ]; then
  ICON_KEYS="<key>CFBundleIconFile</key><string>AppIcon</string><key>CFBundleIconName</key><string>AppIcon</string>"
fi

# ---- Bundle metadata --------------------------------------------------------

echo "==> Writing Info.plist"
cat > "$BUNDLE/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key><string>${DISPLAY_NAME}</string>
    <key>CFBundleExecutable</key><string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundleVersion</key><string>${BUILD_NUMBER}</string>
    <key>LSMinimumSystemVersion</key><string>${MIN_MACOS}</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
    ${ICON_KEYS}
    <key>NSHumanReadableCopyright</key><string>${COPYRIGHT}</string>
    <key>NSScreenCaptureUsageDescription</key><string>Ghost Notes mirrors your external display so you can see the projector without turning around.</string>
</dict>
</plist>
PLIST

# ---- Sign -------------------------------------------------------------------

# Ad-hoc signing lets the app run locally without a paid Developer ID. See the
# README for the notarization path if you want to distribute it widely.
echo "==> Signing (ad-hoc)"
codesign --force --deep --sign - "$BUNDLE"

# ---- Install ----------------------------------------------------------------

if [ "$INSTALL" = true ]; then
  echo "==> Installing to /Applications"
  rm -rf "/Applications/$APP_NAME.app"
  cp -R "$BUNDLE" /Applications/
fi

echo ""
echo "Done. Built $BUNDLE"
echo "Run it with:  open \"$BUNDLE\""
