# Desktop Navigator

A macOS 27 menu bar app that names your desktops (Spaces) and lets you switch between them.

<img src="docs/screenshot.png" alt="Desktop Navigator's menu: the menu bar shows &quot;Garmin&quot;, and the open menu lists the named desktops with Garmin checked" width="362">

- The menu bar shows the name of the current desktop, e.g. **Webbing** (or **Desktop 3** if unnamed).
  On a full-screen app space it shows the app's name.
- The menu lists all desktops with a check mark on the current one. Click one — or press **1–9**
  while the menu is open — to switch to it.
- **Rename Desktops…** (⌘,) opens a window to name desktops, show the desktop number in the menu bar
  ("2 · Webbing") and turn on launch at login.

## Build and install

Requires Xcode 27 (Swift 6.2+). No Xcode project; it's a Swift package wrapped into an app bundle.

```sh
scripts/build-app.sh             # builds build/DesktopNavigator.app
scripts/build-app.sh --install   # also copies it to /Applications and (re)starts it
```

The app is signed with the first "Apple Development" identity in your keychain (override with
`CODESIGN_IDENTITY=...`), falling back to ad-hoc signing. A stable identity matters: macOS ties the
Accessibility permission to the signature, and an ad-hoc signature changes on every build, so the
permission would have to be granted again after each rebuild.

If you use **Launch at login**, install to `/Applications` first; the login item remembers the
app's location. After moving the app, toggle the setting off and on again.

## Setting up desktop switching

Switching works by pressing the system's own "Switch to Desktop N" shortcut for you, so it behaves
exactly like the keyboard shortcut (normal animation, windows and focus intact). One-time setup:

1. **System Settings › Keyboard › Keyboard Shortcuts… › Mission Control**: tick
   "Switch to Desktop 1" … "Switch to Desktop N". They are off by default. Any key combination works;
   the app reads whatever is configured.
2. **System Settings › Privacy & Security › Accessibility**: allow Desktop Navigator (macOS asks the
   first time you click a desktop).

Until both are done, clicking a desktop opens the settings window, whose **Switching Desktops**
section shows what's missing. macOS only has shortcuts for desktops 1–16.

## How desktops are numbered

Desktops are numbered in Mission Control order **across all displays**: with 8 desktops on the main
display and 1 on a second display, the second display's desktop is Desktop 9 (macOS numbers its
"Switch to Desktop N" shortcuts the same way). Full-screen app spaces are skipped.

Names belong to a position, not to a particular desktop: reordering desktops in Mission Control
keeps the names on positions 1, 2, 3…

## Naming desktops from the shell

Names are stored in the app's defaults as an array (element 0 is desktop 1):

```sh
defaults write app.desktopnavigator.DesktopNavigator desktopNames -array "Mail & Stuff" "Webbing" "Garmin"
```

Restart the app afterwards (or rename in the app instead).

## Troubleshooting

Two debug flags print what the app sees and exit:

```sh
# Which desktop is active, and how many there are
/Applications/DesktopNavigator.app/Contents/MacOS/DesktopNavigator --print

# Switching prerequisites (permission + shortcuts), checked as the app itself.
# Launch through `open` so permissions are checked for the app, not for your terminal.
open -n -W /Applications/DesktopNavigator.app --stdout ~/diag.txt --args --diagnose; cat ~/diag.txt
```

## Caveat: private API

macOS has no public API for "which desktop is active", so the app uses read-only private
CoreGraphics calls (`CGSGetActiveSpace`, `CGSCopyManagedDisplaySpaces`), like other Space-aware
menu bar utilities. A future macOS update could break detection.

## Project layout

| Path | Purpose |
| --- | --- |
| `Sources/DesktopNavigator/SpaceReader.swift` | Private CGS calls; works out the active desktop number |
| `Sources/DesktopNavigator/SpaceMonitor.swift` | Refreshes on Space/app/display/wake notifications |
| `Sources/DesktopNavigator/DesktopNames.swift` | Number → name mapping in UserDefaults |
| `Sources/DesktopNavigator/DesktopSwitcher.swift` | Reads "Switch to Desktop N" shortcuts and posts them |
| `Sources/DesktopNavigator/MenuContent.swift` | Menu bar menu |
| `Sources/DesktopNavigator/SettingsView.swift` | Rename/settings window |
| `Resources/Info.plist` | Bundle info (`LSUIElement`: no Dock icon) |
| `Resources/AppIconSource.png` | Icon artwork (square, full-bleed) |
| `scripts/build-app.sh` | Build, sign, optionally install |
| `scripts/make-icon.sh` | Regenerates `Resources/AppIcon.icns` from the artwork |

To change the icon, replace `Resources/AppIconSource.png` and run `scripts/make-icon.sh`.

## License

MIT — see [LICENSE](LICENSE).
