#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
DEST="$PWD/build"
CACHE="${SWIFT_MODULE_CACHE_PATH:-$DEST/cache}"
mkdir -p "$DEST" "$CACHE" "$DEST/DeskNest.iconset"
export CLANG_MODULE_CACHE_PATH="$CACHE"
COMMON=(-swift-version 5 -module-cache-path "$CACHE")
WORK="$(mktemp -d "$DEST/assemble.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
APP="$WORK/DeskNest.app"
CONTENTS="$APP/Contents"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
plutil -lint Info.plist
cp Info.plist "$CONTENTS/"
ditto --norsrc --noextattr Resources/Pets "$CONTENTS/Resources/Pets"
xcrun swiftc "${COMMON[@]}" Tools/main.swift Tools/NestDrawing.swift Sources/NestGeometry.swift -o "$DEST/make-icon"
"$DEST/make-icon" "$CONTENTS/Resources" "$DEST/DeskNest.iconset"
for arch in arm64 x86_64; do
    echo "Building DeskNest for $arch"
    xcrun swiftc "${COMMON[@]}" -O -whole-module-optimization -target "$arch-apple-macos13.0" \
        -module-name DeskNest Sources/*.swift Sources/Artwork/*.swift -o "$WORK/DeskNest-$arch"
done
xcrun lipo -create "$WORK/DeskNest-arm64" "$WORK/DeskNest-x86_64" -output "$CONTENTS/MacOS/DeskNest"
chmod 755 "$CONTENTS/MacOS/DeskNest"
codesign --force --sign - --options runtime --timestamp=none "$APP"
codesign --verify --deep --strict --all-architectures --verbose=2 "$APP"
"$CONTENTS/MacOS/DeskNest" --check-bundle
if [[ -e "$DEST/DeskNest.app" ]]; then mv "$DEST/DeskNest.app" "$WORK/prior.app"; fi
if ! mv "$APP" "$DEST/DeskNest.app"; then
    if [[ -d "$WORK/prior.app" ]]; then mv "$WORK/prior.app" "$DEST/DeskNest.app"; fi
    exit 1
fi
echo "Built $DEST/DeskNest.app"
