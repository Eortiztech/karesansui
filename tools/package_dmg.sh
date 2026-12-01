#!/usr/bin/env bash
set -euo pipefail

APP_NAME="Karesansui"
CLI_NAME="karesansui-cli"
BUNDLE_ID="tech.eortiz.karesansui"
ASSETCATALOG_COMPILER_APPICON_NAME="AppIcon"
VERSION="${1:-2.0.0}"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
XCASSETS_DIR="$REPO_ROOT/Sources/KaresansuiApp/Resources/Assets.xcassets"
DIST_DIR="$REPO_ROOT/dist"
STAGE_DIR="$DIST_DIR/dmg_stage"
APP_BUNDLE="$STAGE_DIR/${APP_NAME}.app"
DMG_PATH="$DIST_DIR/${APP_NAME}-macOS-arm64.dmg"

rm -rf "$DIST_DIR"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources/include"

echo "[1/6] Building release binaries ($APP_NAME & $CLI_NAME for Apple Silicon M1+ macOS 14.0+)..."
swift build --package-path "$REPO_ROOT" -c release

BIN_DIR="$(swift build --package-path "$REPO_ROOT" -c release --show-bin-path)"
cp "$BIN_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$BIN_DIR/$CLI_NAME" "$APP_BUNDLE/Contents/MacOS/$CLI_NAME"
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$CLI_NAME"

echo "[2/6] Precompiling offline default.metallib & copying fallback shader sources..."
xcrun --kill-cache || true
AIR_TMP="$(mktemp -d)/kernels.air"
xcrun -sdk macosx metal -c -Wall -Werror -std=metal3.1 "$REPO_ROOT/Sources/ComputeMetal/kernels.metal" -o "$AIR_TMP"
xcrun -sdk macosx metallib "$AIR_TMP" -o "$APP_BUNDLE/Contents/Resources/default.metallib"
cp "$REPO_ROOT/Sources/ComputeMetal/kernels.metal" "$APP_BUNDLE/Contents/Resources/kernels.metal"
cp "$REPO_ROOT/Sources/ComputeMetal/include/shader_types.h" "$APP_BUNDLE/Contents/Resources/include/shader_types.h"

echo "[3/6] Compiling Assets.xcassets (ASSETCATALOG_COMPILER_APPICON_NAME=$ASSETCATALOG_COMPILER_APPICON_NAME)..."
if [[ ! -f "$XCASSETS_DIR/AppIcon.appiconset/AppIcon-1024.png" ]]; then
    swift "$REPO_ROOT/tools/generate_icon.swift" "$XCASSETS_DIR/AppIcon.appiconset"
fi

ACTOOL_PLIST="$(mktemp -d)/assetcatalog_generated_info.plist"
xcrun actool "$XCASSETS_DIR" \
    --compile "$APP_BUNDLE/Contents/Resources" \
    --platform macosx \
    --minimum-deployment-target 14.0 \
    --app-icon "$ASSETCATALOG_COMPILER_APPICON_NAME" \
    --output-partial-info-plist "$ACTOOL_PLIST" >/dev/null

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>${ASSETCATALOG_COMPILER_APPICON_NAME}</string>
    <key>CFBundleIconName</key>
    <string>${ASSETCATALOG_COMPILER_APPICON_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${VERSION}</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.graphics-design</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

echo "[4/6] Signing ${APP_NAME}.app bundle with entitlements..."
codesign --force --sign - "$APP_BUNDLE/Contents/MacOS/$CLI_NAME"
codesign --force --entitlements "$REPO_ROOT/tools/Karesansui.entitlements" --sign - "$APP_BUNDLE"
codesign --verify --deep --strict "$APP_BUNDLE"

echo "[5/6] Creating drag-and-drop Applications link and Quick Start guide..."
ln -s /Applications "$STAGE_DIR/Applications"
cat > "$STAGE_DIR/Quick Start.txt" <<EOF
Karesansui v${VERSION} — Open-License Freeware Optical Glass & Geological Wallpaper Studio
Author: Eric Luis Ortiz (https://www.linkedin.com/in/eortiztech/)
Compatibility: Apple Silicon M1 and later (macOS 14.0+, optimized for 8 GB - 16 GB unified memory)
Companion Ambient Synth App: https://github.com/Eortiztech/rubberoom

INSTALLATION:
  1. Drag Karesansui.app onto the Applications folder icon in this window.
  2. Launch Karesansui from /Applications or Spotlight.
     - Shift+Cmd+M / Shift+Cmd+N: Switch Modern Original vs. Nature Landscapes
     - Cmd+G: Randomize surface or landscape (keeps pigment harmony locked)
     - Shift+Cmd+R: Random Series I & Series II pigment harmony
     - Cmd+R: Randomize optical glass pattern
     - Cmd+0: Reset modular inspector & dock floating utility panels
     - Cmd+1 / Cmd+2 / Cmd+3 / Cmd+4: Switch Desktop 5K, Laptop 16:10 (2560x1600), Mobile, 6K
     - Cmd+E: Export 16-bit PNG
     - Shift+Cmd+D: Export 24-Hour macOS Solar Dynamic .heic Wallpaper
EOF

echo "[6/6] Packaging compressed UDZO disk image..."
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGE_DIR" -ov -format UDZO "$DMG_PATH"
(cd "$DIST_DIR" && shasum -a 256 "$(basename "$DMG_PATH")" > "$(basename "$DMG_PATH").sha256")
rm -rf "$STAGE_DIR"

echo "✓ Created $DMG_PATH"
cat "${DMG_PATH}.sha256"
