#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

INSTALL=0
PACKAGE=0
case "${1:-}" in
  --install) INSTALL=1 ;;
  --package) PACKAGE=1 ;;
esac

swift build -c release --product MacHub

BIN="$(swift build -c release --show-bin-path)/MacHub"
APP="$ROOT/dist/MacHub.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/MacHub"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
[[ -f "$ROOT/Resources/AppIcon.icns" ]] && cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"

chmod +x "$APP/Contents/MacOS/MacHub"
codesign --force --sign - --identifier com.bilalgoksui.MacHub "$APP"

echo "Built $APP"

if [[ "$PACKAGE" -eq 1 ]]; then
  ZIP="$ROOT/dist/MacHub-macos.zip"
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  echo "Packaged $ZIP"
fi

if [[ "$INSTALL" -eq 1 ]]; then
  DEST="/Applications/MacHub.app"
  rm -rf "$DEST"
  cp -R "$APP" "$DEST"
  echo "Installed $DEST"
fi
