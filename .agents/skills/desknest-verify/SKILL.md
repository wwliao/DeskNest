---
name: desknest-verify
description: DeskNest tests, app builds, artwork and README previews, packaging and release verification.
---

# Verify DeskNest

## Developer docs and helpers

Follow the [documentation checks](../../../AGENTS.md#finish-the-change).
For [studio.swift](../desknest-create-pet/scripts/studio.swift) plan or inventory changes,
copy [Tsuki’s poses](../../../Resources/Pets/Tsuki/Poses) into a temporary revision
and test both [plans](../desknest-create-pet/references/production.md#start-a-revision).

1. With `--vertical-run --dozing`, inventory must accept the complete set and reject it when `dozing.png` is missing.
2. Regenerate the plan with only `--vertical-run`. Inventory must accept the remaining set and reject the restored strip.

Stop here if only developer docs, skills or helpers changed.

## Code and assets

Use the [build commands](../../../DEVELOPMENT.md) from the project root.

1. For a regression test, show that it catches the original defect and passes with the fix. Match the same view and zoom for visual comparisons.
2. Run `./test.sh`. It compiles a subset of the app. If a shared Swift file moved or was added, check the explicit source lists in [test.sh](../../../test.sh) and [preview.sh](../../../preview.sh).
3. For pet changes, check [catalog isolation](../../../Tests/CatalogChecks.swift). Each folder must load alone. Verify a renamed fixture still loads and a malformed manifest fails before playback.
4. Run `./build.sh`. It compiles the complete app for both architectures, signs it and runs `--check-bundle`. If the linker warns about a missing architecture, inspect the executable with `xcrun lipo -archs` and run the bundle check under each architecture available on the host.
5. For UI changes, run `--smoke-test` in a graphical session. Then exercise the changed interaction. The smoke test pauses the animation clock, so it cannot establish pointer tracking or timing.

## Visual changes

Follow [README previews](../../../DEVELOPMENT.md#readme-previews) to render the current build. Inspect the neutral pose and any sleep sheet at every affected size. For [Wander](../desknest-motion/SKILL.md#wander) or [sleep](../desknest-motion/SKILL.md#sleep-and-waking) timing, replay the full sequence. The GIFs show excerpts.

For a specific action, replay the affected transition with the actual sprite book and motion engine. Check the [pose sequence](../desknest-pet-art/references/pose-review.md#visual-checks) and label the pet and travel direction in previews. For palette edits, include the [color comparison](../desknest-pet-art/references/pose-review.md#color-and-contour-changes).

For the GitHub banner, follow the separate [social preview checks](../desknest-nest-art/SKILL.md#github-social-preview).

## Distribution

For build or packaging changes and archive delivery, run `./package.sh` against the verified build. Confirm the license comparisons and integrity checks pass for both versioned ZIPs in `dist/`. The [source archive list](../../../package.sh) is explicit. Confirm that new dependencies are included by building and testing a fresh extraction.

## Report

Report what passed, what failed and what remains unverified. Distinguish automated results from visual checks.
