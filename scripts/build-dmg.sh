#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/build-app.sh
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' dist/Stickers.app/Contents/Info.plist)
STAGE=$(mktemp -d "$PWD/.build/dmg-stage.XXXXXX")
trap 'rm -rf "$STAGE"' EXIT
ditto dist/Stickers.app "$STAGE/Stickers.app"
ln -s /Applications "$STAGE/Applications"
cat > "$STAGE/Read Me.txt" <<'EOF'
Stickers

Drag Stickers into Applications, then open it from Applications.
Look for the note icon in your menu bar and choose New Sticker.
The app does not appear in the Dock.

Requires macOS 13 or later. Supports Apple Silicon and Intel Macs.
This development build is ad-hoc signed and is not notarized by Apple.

Notes are saved locally in:
~/Library/Application Support/MacOSStickers/stickers.json

Quit the running version through its menu bar menu before replacing it.
EOF
OUTPUT="$PWD/dist/Stickers-${VERSION}-universal.dmg"
hdiutil create -volname Stickers -srcfolder "$STAGE" -format UDZO -ov "$OUTPUT"
hdiutil verify "$OUTPUT"
echo "Built $OUTPUT"
