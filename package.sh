#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="$PWD/build/DeskNest.app"
version="$(plutil -extract CFBundleShortVersionString raw Info.plist)"
cmp Info.plist "$app/Contents/Info.plist"
codesign --verify --strict --deep --all-architectures "$app"
for arch in x86_64 arm64; do
    xcrun lipo -verify_arch "$arch" "$app/Contents/MacOS/DeskNest"
done
mkdir -p dist
stage="$(mktemp -d "$PWD/build/package.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/DeskNest for Mac" "$stage/DeskNest"
ditto --noextattr --norsrc "$app" "$stage/DeskNest for Mac/DeskNest.app"
cp docs/Installation.txt "$stage/DeskNest for Mac/Read Me.txt"
cp -R "$app/Contents/Resources/Licenses" "$stage/DeskNest for Mac/"
cp -R .gitignore AGENTS.md LICENSE LICENSE-ARTWORK.txt README.md DEVELOPMENT.md docs Info.plist \
    build.sh test.sh preview.sh package.sh Sources Tests Tools Resources "$stage/DeskNest/"
mkdir -p "$stage/DeskNest/.agents"
cp -R .agents/skills "$stage/DeskNest/.agents/"
find "$stage/DeskNest" -name .DS_Store -type f -delete
for kind in Mac Swift-source; do
    folder=DeskNest
    if [[ "$kind" = Mac ]]; then folder="DeskNest for Mac"; fi
    name="DeskNest-$kind-$version.zip"
    ditto -c -k --norsrc --noextattr --keepParent "$stage/$folder" "$stage/$name"
    unzip -tq "$stage/$name"
    ditto -x -k "$stage/$name" "$stage/unpacked"
    diff -qr "$stage/$folder" "$stage/unpacked/$folder"
done
copy="$stage/unpacked/DeskNest for Mac/DeskNest.app"
codesign --verify --strict --deep --all-architectures "$copy"
"$copy/Contents/MacOS/DeskNest" --check-bundle
test -x "$stage/unpacked/DeskNest/build.sh"
for licenses in "$copy/Contents/Resources/Licenses" "$stage/unpacked/DeskNest for Mac/Licenses"; do
    cmp LICENSE "$licenses/MIT.txt"
    cmp LICENSE-ARTWORK.txt "$licenses/CC-BY-NC-SA-4.0.txt"
done
cmp LICENSE "$stage/unpacked/DeskNest/LICENSE"
cmp LICENSE-ARTWORK.txt "$stage/unpacked/DeskNest/LICENSE-ARTWORK.txt"
cmp docs/Installation.txt "$stage/unpacked/DeskNest for Mac/Read Me.txt"
cmp docs/Installation.txt "$stage/unpacked/DeskNest/docs/Installation.txt"
cmp README.md "$stage/unpacked/DeskNest/README.md"
cmp AGENTS.md "$stage/unpacked/DeskNest/AGENTS.md"
diff -qr -x .DS_Store .agents/skills "$stage/unpacked/DeskNest/.agents/skills"
diff -qr -x .DS_Store Resources/Pets "$copy/Contents/Resources/Pets"
cmp docs/images/DeskNest.gif "$stage/unpacked/DeskNest/docs/images/DeskNest.gif"
cp "$stage"/DeskNest-*-"$version".zip dist/
cp "$app/Contents/Resources/Home.png" dist/DeskNest-Nest.png
