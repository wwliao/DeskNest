---
name: desknest-pet-art
description: Use when adding a DeskNest pet, changing color, contours, tails or size, fixing blurry or clipped PNG poses, preserving expressions, or changing a menu bar headshot.
---

# Work on pet artwork

## Fix a pose or change the size

Run the [pose review](references/pose-review.md) before and after the change for every affected pet.

Use `PetSize.dimensions` in [Behavior.swift](../../../Sources/Behavior.swift) for a user-selected size. If only a turn or action looks too large, correct its alignment in the PNG strip before export. A window resize changes every frame and its click target.

## Add a pet

For an unchecked `spritesheet-extended.png`, start with the [sheet assessment](../desknest-import-pet/SKILL.md). Prepare the [pet folder](../../../DEVELOPMENT.md#bundled-pets) from the approved artwork. Measure the eye line, pose anchors and portrait crop on the new pet. Check each drawing against its expected gesture and order. A valid strip can contain a reversed sequence.

Run [verification](../desknest-verify/SKILL.md) and the [pose review](references/pose-review.md). Confirm the picker discovers the folder and the pet keeps its settings across switches and relaunch. Compare the other pets against their saved frames. If a required action cannot be represented, extend the shared format and test it with multiple pets.

## Fix a white silhouette or illegible portrait

Export `portrait.png` from the neutral PNG in source pixels. Follow the cheeks above the wings and preserve the crest or bill. Keep the image full color with `isTemplate = false` and the display name as the accessibility label.

Inspect the 20 pt portrait on light and dark menu bars. Switch pets, hide and show. The selected face should return after the gray hidden icon. For Finder, use the [app icon checks](../desknest-nest-art/SKILL.md#finder-icons).
