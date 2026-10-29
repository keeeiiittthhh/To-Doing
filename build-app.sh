#!/bin/zsh
# Builds To-Doing.app. Pass "install" to also copy it into /Applications and launch it.
set -euo pipefail
cd "${0:A:h}"

swift build -c release
APP="build/To-Doing.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/ToDoing "$APP/Contents/MacOS/ToDoing"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>To-do(ing)</string>
    <key>CFBundleDisplayName</key><string>To-do(ing)</string>
    <key>CFBundleIdentifier</key><string>life.keithjoseph.todoing</string>
    <key>CFBundleExecutable</key><string>ToDoing</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "install" ]]; then
    pkill -x ToDoing 2>/dev/null || true
    rm -rf "/Applications/To-Doing.app"
    cp -R "$APP" /Applications/
    open "/Applications/To-Doing.app"
    echo "Installed and launched /Applications/To-Doing.app"
fi
