---
name: desknest-verify
description: DeskNest tests, app builds, artwork and README previews, packaging and release verification.
---

# Verify DeskNest

For changes confined to developer docs, skills or their helpers, follow the [documentation checks](../../../AGENTS.md#finish-the-change) and stop there. For app changes, use the [build commands](../../../DEVELOPMENT.md).

## Code and assets

1. For a regression test, show that it catches the original defect and passes with the fix. Match the same view and zoom for visual comparisons.
2. Run `./test.sh`. It compiles a subset of the app. If a shared Swift file moved or was added, check the explicit source lists in [test.sh](../../../test.sh) and [preview.sh](../../../preview.sh).
3. For pet changes, check [catalog isolation](../../../Tests/CatalogChecks.swift). Each folder must load alone. Verify a renamed fixture still loads and a malformed manifest fails before playback.
4. Run `./build.sh`. It compiles the complete app for both architectures, signs it and runs `--check-bundle`. If the linker warns about a missing architecture, inspect the executable with `xcrun lipo -archs` and run the bundle check under each architecture available on the host.
5. For UI changes, run `--smoke-test` in a graphical session. Then exercise the changed interaction. The smoke test pauses the animation clock, so it cannot establish pointer tracking or timing.

## Visual changes

Run `./preview.sh` with the current build. Inspect each affected pet at every size in `build/preview-images/`. These stills show neutral poses. `dist/DeskNest.gif` samples Relax.

For a specific action, replay the affected transition with the actual sprite book and motion engine. Check the [pose sequence](../desknest-pet-art/references/pose-review.md#visual-checks) and label the pet and travel direction in previews. For palette edits, include the [color comparison](../desknest-pet-art/references/pose-review.md#color-and-contour-changes).

For published images, follow the [README preview workflow](../../../DEVELOPMENT.md#readme-previews) or the [social preview checks](../desknest-nest-art/SKILL.md#github-social-preview).

## Distribution

For build or packaging changes and archive delivery, run `./package.sh` against the verified build. Confirm the license comparisons and integrity checks pass for both versioned ZIPs in `dist/`. The [source archive list](../../../package.sh) is explicit. Confirm that new dependencies are included by building and testing a fresh extraction.

## Report

Report what passed, what failed and what remains unverified. Distinguish automated results from visual checks.
