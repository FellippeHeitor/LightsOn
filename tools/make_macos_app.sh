#!/bin/sh
# Builds lightson.app (macOS) from lightson.bas.
# Usage: tools/make_macos_app.sh [path/to/qb64pe]
#
# assets/ goes in Contents/Resources (the game looks for it there), because
# codesign rejects data files next to the binary in Contents/MacOS.
# Progress is saved in ~/Library/Application Support/LightsOn.
#
# To support macOS 11, QB64-PE itself must also be set up with
# MACOSX_DEPLOYMENT_TARGET=11.0, since it prebuilds some of its libraries.
set -e
export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-11.0}"
cd "$(dirname "$0")/.."
QB64="${1:-qb64pe}"
APP="lightson.app"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

"$QB64" -x "$PWD/lightson.bas" -o "$WORK/lightson" > "$WORK/build.log" 2>&1 || { cat "$WORK/build.log"; exit 1; }

# Icon: lightson.ico -> PNG sizes -> .icns
mkdir -p "$WORK/lightson.iconset"
sips -s format png assets/lightson.ico --out "$WORK/icon.png" > /dev/null
for size in 16 32 128 256 512; do
    sips -z $size $size "$WORK/icon.png" --out "$WORK/lightson.iconset/icon_${size}x${size}.png" > /dev/null
    double=$((size * 2))
    sips -z $double $double "$WORK/icon.png" --out "$WORK/lightson.iconset/icon_${size}x${size}@2x.png" > /dev/null
done
iconutil -c icns "$WORK/lightson.iconset" -o "$WORK/lightson.icns"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$WORK/lightson" "$APP/Contents/MacOS/lightson"
cp -R assets "$APP/Contents/Resources/assets"
cp "$WORK/lightson.icns" "$APP/Contents/Resources/lightson.icns"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Lights On</string>
    <key>CFBundleDisplayName</key><string>Lights On</string>
    <key>CFBundleIdentifier</key><string>org.qb64.lightson</string>
    <key>CFBundleExecutable</key><string>lightson</string>
    <key>CFBundleIconFile</key><string>lightson</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.1</string>
    <key>CFBundleVersion</key><string>1.1</string>
    <key>LSMinimumSystemVersion</key><string>$MACOSX_DEPLOYMENT_TARGET</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

# Ad-hoc signature: Apple Silicon needs one, and it must cover the whole bundle.
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"
echo "Built $APP"
