# Stickers

A native macOS menu bar app, written in Swift and AppKit. Requires macOS 13 or later and Xcode with Swift 6 to build. No third-party dependencies.

## Build and run

```sh
bash scripts/build-app.sh
open dist/Stickers.app
```

You can also open `Package.swift` in Xcode. The build script produces a locally ad-hoc-signed app; distribution to other Macs requires Developer ID signing and notarization.

## DMG installer and icon

```sh
bash scripts/build-dmg.sh
```

Creates `dist/Stickers-0.1.1-universal.dmg`, containing the app, an Applications shortcut, and installation instructions. Open the DMG and drag Stickers into Applications. The executable supports both Apple Silicon and Intel Macs. This is a development distribution with ad-hoc signing, not a Developer ID signed or notarized release.

The app icon source is `Assets/AppIcon.png`. The build converts it to all required icon sizes and embeds `AppIcon.icns` in the bundle. The menu bar uses a monochrome system symbol. Artwork provenance and the generation prompt are in `Assets/README.md`.

## Use

- Click the note icon in the menu bar and choose **New Sticker**.
- Choose **Hide All Stickers** to temporarily hide every sticker across desktops. **Show All Stickers** restores them with their window settings intact. Hidden stickers remain saved; creating a new sticker or bringing one here shows that sticker individually. Relaunching the app shows all stickers again.
- Type directly into a sticker. Standard copy, paste, select-all, and undo shortcuts work.
- Drag the header to reposition a sticker. Drag an edge or corner to resize it.
- Click **…** for six colors, text sizes, **On Top**, **Show on All Desktops**, **Move to**, and deletion.
- **Bring Sticker Here** in the menu bar retrieves an individual sticker onto the current desktop. It turns off that sticker’s all-desktops setting.
- Quitting hides the stickers. Relaunching restores their content, size, screen coordinates, color, text size, and window settings.

Notes are saved automatically to `~/Library/Application Support/MacOSStickers/stickers.json`. Deletion asks for confirmation and is permanent. There is no network access or sync.

## Desktop behavior

**On Top** floats above ordinary windows. **Show on All Desktops** is independent, so it can be combined with On Top. Full-screen and Stage Manager behavior is subject to macOS window management; a sticker is not guaranteed to appear above system UI or every full-screen application.

**Move to → Desktop 1 / Desktop 2 / …** sends the sticker directly to an existing desktop without opening Mission Control or intentionally switching your desktop. This turns off Show on All Desktops for that sticker and keeps its On Top preference. A checkmark identifies the sticker’s current desktop. Desktop entries are refreshed whenever the menu opens; full-screen app Spaces are excluded. With multiple displays, entries include the display name. Numbers follow WindowServer’s display/desktop order and can change when desktops are rearranged.

Numbered desktop moves use undocumented SkyLight APIs, dynamically loaded in `DesktopSpaces.swift`. This is experimental, may break after macOS updates, and is unsuitable for Mac App Store submission. It acts only on this app’s own windows, without Accessibility permissions, injection, or changes to SIP. Each move is checked against WindowServer membership; unconfirmed moves show an error. See [Hammerspoon’s API declarations](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/spaces/private.h) for reference. Specific Space assignments are not restored across app launches.

**Move to → Current Desktop** brings the sticker to the active Space using AppKit. Display entries center it on the selected display. Create additional desktops in macOS first if only Desktop 1 is listed.

The app uses an accessory activation policy: it has a menu bar icon and no Dock icon. It needs no Accessibility or Screen Recording permissions.

## Development verification

Build the release executable and bundle with the command above. Run `bash scripts/check-spaces.sh` to inspect desktop enumeration, or `bash scripts/check-spaces.sh --move` to check normal and floating window moves between two existing desktops and back. The check creates only an invisible temporary window and does not access saved stickers. Exit code 2 means the move check was skipped because the session lacks two desktops or window membership access. The command must run in a graphical login session with WindowServer access.

For manual acceptance, create two stickers, edit both, change their colors and sizes, drag and resize them, toggle On Top and All Desktops separately, test numbered Move to with two desktops/displays, then quit and reopen to check persistence. Also test copy/paste/undo, deletion, and disconnecting an external display. Space transitions and full-screen behavior require an interactive macOS session.
