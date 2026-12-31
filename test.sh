#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
CACHE="${SWIFT_MODULE_CACHE_PATH:-$PWD/build/cache}"
mkdir -p build "$CACHE"
xcrun swiftc -swift-version 5 -O -module-cache-path "$CACHE" Sources/{About,Behavior,Wander,Catalog,Nest,NestGeometry}.swift \
    Sources/Artwork/*.swift Tools/TestRandom.swift Tests/*.swift -o build/checks
build/checks "$PWD/Resources"
