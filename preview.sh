#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
CACHE="${SWIFT_MODULE_CACHE_PATH:-$PWD/build/cache}"
mkdir -p "$CACHE" build/preview-images dist
xcrun swiftc -swift-version 5 -module-cache-path "$CACHE" Sources/{Behavior,Catalog,Nest,NestGeometry}.swift \
  Sources/Artwork/*.swift Tools/{TestRandom,Preview,ReadmeMedia}.swift -o build/preview
root="$PWD/build/DeskNest.app/Contents/Resources"
# The published feature demos use Tsuki. A standalone catalog can use its first pet.
if [[ $# -eq 0 && -d "$root/Pets/Tsuki" ]]; then set -- Tsuki; fi
build/preview "$root" "$PWD/build/preview-images" "$@"
cp build/preview-images/{DeskNest,Observe,Follow,Relax,ClickToJump,ReturnToNest,DragNest,NestUnderBird}.gif \
  dist/
for folder in Resources/Pets/*/; do
    cp "build/preview-images/$(basename "$folder").png" dist/
done
