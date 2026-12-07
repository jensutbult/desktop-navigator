#!/bin/zsh
# Builds build/DesktopNavigator.app (release, ad-hoc signed).
# Usage: scripts/build-app.sh [--install]   (--install copies it to /Applications)
set -euo pipefail

cd "${0:A:h}/.."

swift build -c release
BIN="$(swift build -c release --show-bin-path)/DesktopNavigator"

APP="build/DesktopNavigator.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/DesktopNavigator"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
# A stable signing identity keeps the Accessibility permission across rebuilds
# (ad-hoc signatures change every build, so macOS would forget the grant).
IDENTITY="${CODESIGN_IDENTITY:-$(security find-identity -p codesigning -v | awk -F'"' '/Apple Development/ {print $2; exit}')}"
codesign --force --sign "${IDENTITY:--}" "$APP"
echo "Signed with: ${IDENTITY:-ad-hoc}"

echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
    pkill -x DesktopNavigator 2>/dev/null || true
    rm -rf "/Applications/DesktopNavigator.app"
    cp -R "$APP" /Applications/
    echo "Installed to /Applications/DesktopNavigator.app"
    open /Applications/DesktopNavigator.app
fi
