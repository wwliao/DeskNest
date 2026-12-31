---
name: desknest-pet-art
description: DeskNest pet registration, palette and contour edits, feet and ankles, sleep poses, separate tails, size changes, blurry or clipped poses and menu portraits.
---

# Work on pet artwork

## Fix a pose or change the size

Start with a [reference](references/pose-review.md#establish-a-reference) for each affected pet. Compare the same frames before and after the change.

- [Colors and contours](references/pose-review.md#color-and-contour-changes) for fills, ink and alpha.
- [Feet and takeoff](references/pose-review.md#feet-and-takeoff) for broken ankles, toe placement or sliding. For a bird floating in the nest, check [perch alignment](../desknest-nest-art/SKILL.md#nest-and-perch).
- [Sleep poses](../desknest-motion/SKILL.md#sleep-and-waking) for nods, crouching, toe coverage and breathing.
- [Separate tails](references/pose-review.md#separate-tails) for layer alignment and clipping. Check [tail motion](../desknest-motion/SKILL.md#tail-motion) for timing and direction.

Finish with the [visual checks](references/pose-review.md#visual-checks) and [verification](../desknest-verify/SKILL.md).

Use `PetSize.dimensions` in [Behavior.swift](../../../Sources/Behavior.swift) for a user-selected size. If only a turn or action looks too large, correct its alignment in the PNG strip before export. A window resize changes every frame and its click target.

## Add a pet

For an unchecked `spritesheet-extended.png`, start with the [sheet assessment](../desknest-import-pet/SKILL.md). Prepare the [pet folder](../../../DEVELOPMENT.md#bundled-pets) from the approved artwork. Measure the eye line, pose anchors and portrait crop on the new pet. Check each drawing against its expected gesture and order. A valid strip can contain a reversed sequence.

Run [verification](../desknest-verify/SKILL.md) and the [pose review](references/pose-review.md). Confirm the picker discovers the folder and the pet keeps its settings across switches and relaunch. Compare the other pets against their saved frames. If a required action cannot be represented, extend the shared format and test it with multiple pets.

## Fix a white silhouette or illegible portrait

Export `portrait.png` from the neutral PNG in source pixels. Follow the cheeks above the wings and preserve the crest or bill. Keep the image full color with `isTemplate = false` and the display name as the accessibility label.

Inspect the 20 pt portrait on light and dark menu bars. Switch pets, hide and show. The selected face should return after the gray hidden icon. For Finder, use the [app icon checks](../desknest-nest-art/SKILL.md#finder-icons).
