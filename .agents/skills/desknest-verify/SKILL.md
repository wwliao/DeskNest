---
name: desknest-verify
description: Use after DeskNest code or artwork changes and when testing, reviewing previews, building the macOS app or packaging a release.
---

# Verify DeskNest

Run commands from the project root using [DEVELOPMENT.md](../../../DEVELOPMENT.md). Keep edits in the source tree. Builds replace generated files.

## Code and assets

1. For a regression test, show that it catches the original defect and passes with the fix. Match the same view and zoom for visual comparisons.
2. Run `./test.sh`. It compiles a subset of the app. If a shared Swift file moved or was added, check the explicit source lists in [test.sh](../../../test.sh) and [preview.sh](../../../preview.sh).
3. For pet changes, check [catalog isolation](../../../Tests/CatalogChecks.swift). Each folder must load alone. Verify a renamed fixture still loads and a malformed manifest fails before playback.
4. Run `./build.sh`. It compiles the complete app for both architectures, signs it and runs `--check-bundle`. If the linker warns about a missing architecture, inspect the executable with `xcrun lipo -archs` and run the bundle check under each architecture available on the host.
5. For UI changes, run `--smoke-test` in a graphical session. Then exercise the changed interaction. The smoke test pauses the animation clock, so it cannot establish pointer tracking or timing.

## Visual changes

Rebuild before `./preview.sh`. The preview pairs current Swift code with resources from the built app. Inspect the size variants in `build/preview-images` and the animation in `dist/DeskNest.gif`. The stills show neutral poses. The GIF samples Relax and switches pets for demonstration. Use the [pose review](../desknest-pet-art/references/pose-review.md) for other actions.

## Distribution

When delivering archives, run `./package.sh` against the verified build. It packages the existing app. Check both versioned ZIPs in `dist`. The [source archive list](../../../package.sh) is explicit. Confirm that new dependencies are included by building and testing a fresh extraction.

Report what passed, what failed and what remains unverified. Distinguish automated results from visual checks.
