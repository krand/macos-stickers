#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' dist/Stickers.app/Contents/Info.plist)
MOUNT=$(mktemp -d "$PWD/.build/dmg-mount.XXXXXX")
cleanup() {
  hdiutil detach "$MOUNT" >/dev/null || true
  rmdir "$MOUNT"
}
trap cleanup EXIT
hdiutil attach "dist/Stickers-${VERSION}-universal.dmg" -readonly -nobrowse -mountpoint "$MOUNT" >/dev/null
codesign --verify --deep --strict "$MOUNT/Stickers.app"
lipo "$MOUNT/Stickers.app/Contents/MacOS/Stickers" -verify_arch arm64 x86_64
plutil -lint "$MOUNT/Stickers.app/Contents/Info.plist"
test -s "$MOUNT/Stickers.app/Contents/Resources/AppIcon.icns"
test "$(readlink "$MOUNT/Applications")" = /Applications
test -s "$MOUNT/Read Me.txt"
echo "PASS: DMG contains a valid universal app, app icon, Applications shortcut and installation instructions"
