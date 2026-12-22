#!/bin/bash
# Run on the Mac: bash scripts/package.sh
# Builds and checks a local app, then writes a ZIP and SHA-256. By default the app is
# ad-hoc signed. To opt into Apple notarization explicitly, set both signing variables.
# No GitHub uploads, installation, or macOS permission changes.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="2.0.0-beta4"
IDENTITY="${SAYTHIS_SIGN_IDENTITY:-}"
NOTARY_PROFILE="${SAYTHIS_NOTARY_PROFILE:-}"
if [[ -n "$IDENTITY" || -n "$NOTARY_PROFILE" ]]; then
  [[ "$IDENTITY" == "Developer ID Application:"* && -n "$NOTARY_PROFILE" ]] ||
    { echo "Set a Developer ID Application identity and a notarytool Keychain profile together." >&2; exit 2; }
  NAME="SayThis-${VERSION}"
  SIGNING="Developer ID Application with Hardened Runtime"
  NOTARIZED="YES (stapled to app)"
  FIRST_LAUNCH="Verify a downloaded copy on a clean Mac before publishing"
else
  NAME="SayThis-${VERSION}-unnotarized"
  SIGNING="ad-hoc, NOT Developer ID"
  NOTARIZED="NO"
  FIRST_LAUNCH="macOS can require Privacy & Security > Open Anyway for a downloaded copy"
fi
[ ! -e dist ] || { echo "Refusing to overwrite dist"; exit 1; }
work="$(mktemp -d "./.saythis-package.XXXXXX")"
trap 'rm -rf -- "$work"' EXIT
out="$work/out"
mkdir "$out"
checks="$work/checks.txt"

echo "== checks (must pass before packaging)"
swift build
swift run SayCoreCheck | tee "$checks" | tail -3
grep -qx "ALL PASS" "$checks"

echo "== release build (universal if the toolchain allows)"
ARCHS="arm64 x86_64"
if swift build -c release --product SayThis --arch arm64 --arch x86_64; then
  BIN="$(swift build -c release --product SayThis --arch arm64 --arch x86_64 --show-bin-path)/SayThis"
else
  echo "Universal build failed; falling back to host architecture only"
  swift build -c release --product SayThis
  BIN="$(swift build -c release --product SayThis --show-bin-path)/SayThis"
  ARCHS="$(uname -m) (host only)"
fi
BUILT_ARCHS="$(lipo -archs "$BIN")"

echo "== icon"
ICONSET="$work/AppIcon.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s packaging/icon-1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) packaging/icon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done

echo "== bundle"
APP="$out/Say This.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/SayThis"
cp packaging/Info.plist "$APP/Contents/Info.plist"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
plutil -lint "$APP/Contents/Info.plist"
if [[ -n "$IDENTITY" ]]; then
  codesign --force --sign "$IDENTITY" --timestamp --options runtime "$APP"
  codesign --verify --strict --verbose "$APP"
  echo "== notarize and staple"
  tempZip="$work/notary.zip"
  ditto -c -k --keepParent "$APP" "$tempZip"
  xcrun notarytool submit "$tempZip" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP"
  xcrun stapler validate "$APP"
else
  codesign --force --sign - "$APP"
fi
codesign --verify --strict --verbose "$APP"

echo "== zip + checksum"
ditto -c -k --keepParent "$APP" "$out/${NAME}.zip"
(cd "$out" && shasum -a 256 "${NAME}.zip" > SHA256.txt)

cat > "$out/BUILD-INFO.txt" <<INFO
Say This ${VERSION}
Built:            $(date -u +"%Y-%m-%d %H:%M UTC") on macOS $(sw_vers -productVersion) ($(uname -m))
Swift:            $(swift --version 2>&1 | head -1)
Architectures:    ${BUILT_ARCHS} (requested: ${ARCHS})
Signing:          ${SIGNING}
Notarized:        ${NOTARIZED}
Gatekeeper:       ${FIRST_LAUNCH}
Checks:           $(tail -1 "$checks") (swift run SayCoreCheck, run before this build)
Tested on this Mac (fill in by hand after the validation checklist; leave blank if not done):
  - Intel launch:        NOT TESTED unless noted here
  - Apple silicon launch: NOT TESTED unless noted here
  - Live OpenAI audio:    NOT TESTED unless noted here
  - Skydive + AirPods:    NOT TESTED unless noted here
INFO

[ ! -e dist ] || { echo "Refusing to overwrite dist"; exit 1; }
mv "$out" dist
echo "Built: $(pwd)/dist/${NAME}.zip"
cat dist/SHA256.txt
