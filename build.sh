#!/bin/zsh
# Compile BetterTrackPad.app dans build/ ; avec --install, la déplace dans /Applications ;
# avec --dmg, crée build/BetterTrackPad.dmg (Intel + Apple Silicon).
# Nécessite Xcode ou les Command Line Tools.
set -e
cd "${0:A:h}"
A=build/BetterTrackPad.app/Contents
rm -rf build/BetterTrackPad.app; mkdir -p $A/MacOS $A/Resources/{en,fr}.lproj build/tmp/BetterTrackPad.iconset
T=$(uname -m)-apple-macos14.0

swiftc -swift-version 5 -target $T Sources/GestureEngine.swift Tests/main.swift -o build/tmp/tests &
P1=$!
( swiftc Tools/icon.swift -o build/tmp/icon && build/tmp/icon build/tmp/icon.png
  for s in 16 32 128 256 512; do
    sips -z $s $s build/tmp/icon.png --out build/tmp/BetterTrackPad.iconset/icon_${s}x$s.png >/dev/null
    sips -z $((s*2)) $((s*2)) build/tmp/icon.png --out build/tmp/BetterTrackPad.iconset/icon_${s}x$s@2x.png >/dev/null
  done
  iconutil -c icns build/tmp/BetterTrackPad.iconset -o $A/Resources/BetterTrackPad.icns ) &
P2=$!
# Le .dmg contient une app universelle ; sinon on compile seulement pour ce Mac.
if [[ $1 == --dmg ]]; then ARCHS=(arm64 x86_64); else ARCHS=($(uname -m)); fi
PIDS=()
for a in $ARCHS; do
  swiftc -O -swift-version 5 -target $a-apple-macos14.0 -import-objc-header Sources/Multitouch.h \
    -F /System/Library/PrivateFrameworks -framework MultitouchSupport Sources/*.swift -o build/tmp/app-$a &
  PIDS+=($!)
done
for p in $PIDS; do wait $p; done
lipo -create ${ARCHS/#/build/tmp/app-} -output $A/MacOS/BetterTrackPad
wait $P1; wait $P2
build/tmp/tests

cat > $A/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>BetterTrackPad</string>
<key>CFBundleExecutable</key><string>BetterTrackPad</string>
<key>CFBundleIdentifier</key><string>local.bettertrackpad.app</string>
<key>CFBundleIconFile</key><string>BetterTrackPad</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.1</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>fr</string></array>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
P
# Exigence fondée sur l'identifiant : l'autorisation Accessibilité survit aux recompilations.
if [[ $1 == --dmg ]]; then
  # Signature ad hoc stricte : l'exigence souple ci-dessous ne convient pas à une app distribuée.
  codesign --force --sign - build/BetterTrackPad.app
  rm -rf build/tmp/dmg; mkdir -p build/tmp/dmg
  mv build/BetterTrackPad.app build/tmp/dmg/
  ln -s /Applications build/tmp/dmg/Applications
  hdiutil create -quiet -ov -volname BetterTrackPad -srcfolder build/tmp/dmg -format UDZO build/BetterTrackPad.dmg
  rm -rf build/tmp/dmg
  echo "→ $PWD/build/BetterTrackPad.dmg"
  exit
fi
codesign --force --sign - -r='designated => identifier "local.bettertrackpad.app"' build/BetterTrackPad.app
if [[ $1 == --install ]]; then
  pkill -x BetterTrackPad || true
  rm -rf /Applications/BetterTrackPad.app
  mv build/BetterTrackPad.app /Applications/BetterTrackPad.app      # une seule copie, sinon macOS les confond
  echo "→ /Applications/BetterTrackPad.app"
else
  echo "→ $PWD/build/BetterTrackPad.app"
fi
