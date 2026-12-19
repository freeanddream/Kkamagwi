#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="1.0.0"
APP_NAME="Kkamagwi"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
SWIFTC="/Library/Developer/CommandLineTools/usr/bin/swiftc"
LIPO="/Library/Developer/CommandLineTools/usr/bin/lipo"
PYTHON3="/Library/Developer/CommandLineTools/usr/bin/python3"
SDK="/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk"

if [ ! -x "$SWIFTC" ]; then
    SWIFTC="$(command -v swiftc)"
    LIPO="$(command -v lipo)"
    PYTHON3="$(command -v python3)"
    SDK="$(xcrun --show-sdk-path)"
fi

rm -rf "$BUILD_DIR" "$DIST_DIR"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources" "$DIST_DIR" /tmp/kkamagwi-cache-x86 /tmp/kkamagwi-cache-arm /tmp/kkamagwi-icon

echo "==> Compiling x86_64 slice..."
"$SWIFTC" -O -target x86_64-apple-macos13.0 \
    -module-cache-path /tmp/kkamagwi-cache-x86 \
    -sdk "$SDK" \
    "$ROOT_DIR/Sources/main.swift" \
    -o "$BUILD_DIR/${APP_NAME}_x86_64" \
    -framework Cocoa -framework Carbon -framework Vision -framework AVFoundation

echo "==> Compiling arm64 slice..."
"$SWIFTC" -O -target arm64-apple-macos13.0 \
    -module-cache-path /tmp/kkamagwi-cache-arm \
    -sdk "$SDK" \
    "$ROOT_DIR/Sources/main.swift" \
    -o "$BUILD_DIR/${APP_NAME}_arm64" \
    -framework Cocoa -framework Carbon -framework Vision -framework AVFoundation

echo "==> Creating Universal Binary (arm64 + x86_64)..."
"$LIPO" -create "$BUILD_DIR/${APP_NAME}_x86_64" "$BUILD_DIR/${APP_NAME}_arm64" \
    -output "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
"$LIPO" -info "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

echo "==> Copying Info.plist..."
cp "$ROOT_DIR/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

echo "==> Generating AppIcon.icns and PopClip icon..."
"$SWIFTC" -module-cache-path /tmp/kkamagwi-cache-x86 -sdk "$SDK" \
    "$ROOT_DIR/Resources/make_icon.swift" -o "$BUILD_DIR/make_icon" -framework Cocoa
"$BUILD_DIR/make_icon" /tmp/kkamagwi-icon/icon_1024.png "$ROOT_DIR/PopClip/Kkamagwi.popclipext/crow.png"

mkdir -p /tmp/kkamagwi-icon/AppIcon.iconset
sips -z 16 16     /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_16x16.png >/dev/null
sips -z 32 32     /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_16x16@2x.png >/dev/null
sips -z 32 32     /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_32x32.png >/dev/null
sips -z 64 64     /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_32x32@2x.png >/dev/null
sips -z 128 128   /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_128x128.png >/dev/null
sips -z 256 256   /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_128x128@2x.png >/dev/null
sips -z 256 256   /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_256x256.png >/dev/null
sips -z 512 512   /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_256x256@2x.png >/dev/null
sips -z 512 512   /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_512x512.png >/dev/null
sips -z 1024 1024 /tmp/kkamagwi-icon/icon_1024.png --out /tmp/kkamagwi-icon/AppIcon.iconset/icon_512x512@2x.png >/dev/null

"$PYTHON3" - <<'PYEOF' "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
import struct, sys
out_path = sys.argv[1]
base = "/tmp/kkamagwi-icon/AppIcon.iconset"
chunks = [
    (b"icp4", f"{base}/icon_16x16.png"),
    (b"ic11", f"{base}/icon_16x16@2x.png"),
    (b"icp5", f"{base}/icon_32x32.png"),
    (b"ic12", f"{base}/icon_32x32@2x.png"),
    (b"ic07", f"{base}/icon_128x128.png"),
    (b"ic13", f"{base}/icon_128x128@2x.png"),
    (b"ic08", f"{base}/icon_256x256.png"),
    (b"ic14", f"{base}/icon_256x256@2x.png"),
    (b"ic09", f"{base}/icon_512x512.png"),
    (b"ic10", f"{base}/icon_512x512@2x.png"),
]
body = b""
for tag, path in chunks:
    with open(path, "rb") as f:
        data = f.read()
    body += tag + struct.pack(">I", len(data) + 8) + data
out = b"icns" + struct.pack(">I", len(body) + 8) + body
with open(out_path, "wb") as f:
    f.write(out)
PYEOF

echo "==> Ad-hoc signing $APP_NAME.app..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Packaging PopClip extension zip..."
(cd "$ROOT_DIR/PopClip" && zip -r -q "$DIST_DIR/Kkamagwi.popclipext.zip" Kkamagwi.popclipext)

echo "==> Packaging Universal DMG..."
DMG_STAGING="$BUILD_DIR/dmg-staging"
mkdir -p "$DMG_STAGING"
cp -R "$APP_BUNDLE" "$DMG_STAGING/"
ln -s /Applications "$DMG_STAGING/Applications"
hdiutil create -volname "$APP_NAME" -srcfolder "$DMG_STAGING" -ov -format UDZO \
    "$DIST_DIR/${APP_NAME}-${VERSION}-universal.dmg"

echo "==> Build complete!"
ls -lh "$DIST_DIR"
