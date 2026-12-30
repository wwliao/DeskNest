---
name: desknest-pet-art
description: Use when adding a DeskNest pet, adjusting apparent size, fixing blurry or clipped PNG poses, preserving expressions, or changing a menu bar headshot.
---

# Work on pet artwork

## Fix a pose or change the size

Run the [pose review](references/pose-review.md) before and after the change for every affected pet.

Use `PetSize.dimensions` in [Behavior.swift](../../../Sources/Behavior.swift) for a user-selected size. If only a turn or action looks too large, adjust the strip or pose alignment in the pet's renderer. A window resize changes every frame and its click target.

## Add a pet

For an unchecked `spritesheet-extended.png`, start with the [sheet assessment](../desknest-import-pet/SKILL.md). Follow the [project map](../../../DEVELOPMENT.md) and use a unique, stable `Pet.id` for saved settings and the PNG folder. Derive eye height, pose anchors and portrait crop from the new pet. Sanko and Yaya have different proportions.

Verify every required `Cell` key and the drawing it represents. The bundle check in [DeskNest.swift](../../../Sources/DeskNest.swift) verifies only frame count and portrait size for each loaded pet. A misassigned pose can pass those checks.

Exercise selection, motion, switching away and relaunch. Check the fixed-width picker and tint choices in [Views.swift](../../../Sources/Views.swift). Give the new portrait its own expected crop in [Checks.swift](../../../Tests/Checks.swift). Run the [pose review](references/pose-review.md) on the new pet and compare existing pets against their saved frames.

## Fix a white silhouette or illegible portrait

Crop `menuBarIcon` from the neutral PNG in source pixels. Follow the cheeks above the wings and preserve the crest or bill. Keep the image full color with `isTemplate = false` and the pet ID as the accessibility label.

Inspect the 20 pt portrait on light and dark menu bars. Switch pets, hide and show. The selected face should return after the gray hidden icon. For Finder, use the [app icon checks](../desknest-nest-art/SKILL.md#finder-icons).
