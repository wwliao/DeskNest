#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
CACHE="${SWIFT_MODULE_CACHE_PATH:-$PWD/build/cache}"
mkdir -p "$CACHE" build/preview-images dist
xcrun swiftc -swift-version 5 -module-cache-path "$CACHE" Sources/{Behavior,Wander,Catalog,Nest,NestGeometry}.swift \
  Sources/Artwork/*.swift Tools/{TestRandom,Preview,ReadmeMedia}.swift -o build/preview
root="$PWD/build/DeskNest.app/Contents/Resources"
build/preview "$root" "$PWD/build/preview-images" "$@"
cp build/preview-images/{DeskNest,Observe,Follow,Relax,Wander,Sleep,ClickToJump,ReturnToNest,DragNest,NestUnderBird}.gif \
  dist/
for folder in Resources/Pets/*/; do
    cp "build/preview-images/$(basename "$folder").png" dist/
done
