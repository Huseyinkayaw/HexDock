#!/bin/bash
set -e
cd "$(dirname "$0")"
APP=build/HexDock.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
swiftc -O -swift-version 5 main.swift NowPlaying.swift Switcher.swift WindowActions.swift SelfTest.swift -o "$APP/Contents/MacOS/HexDock"
strip -x "$APP/Contents/MacOS/HexDock"   # hata ayıklama sembollerini at (daha küçük dosya)
cp Info.plist "$APP/Contents/Info.plist"
# Kalıcı yerel imza: bu Mac'te "Hex Dev" anahtar zinciri varsa onunla imzala (izinler her derlemede sıfırlanmaz).
# Yoksa (ör. GitHub'dan indiren biri) ad-hoc imzayla devam eder.
HEXKC="$HOME/Library/Application Support/HexSigning/hex-signing.keychain-db"
if [[ -f "$HEXKC" ]]; then
  security unlock-keychain -p "$(cat "$(dirname "$HEXKC")/keychain-password")" "$HEXKC"
  SIGN=(--keychain "$HEXKC" --sign "Hex Dev")
else
  SIGN=(--sign -)
fi
codesign --force "${SIGN[@]}" "$APP"
[[ "${1:-}" == "--no-install" ]] && { echo "Derlendi: $(pwd)/$APP"; exit 0; }
# Uygulamalar klasörüne kur
pkill -x HexDock || true
rm -rf /Applications/HexDock.app /Applications/DockPeek.app
pkill -x DockPeek || true
cp -R "$APP" /Applications/HexDock.app
echo "Installed /Applications/HexDock.app"
