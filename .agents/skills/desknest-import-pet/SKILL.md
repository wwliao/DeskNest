---
name: desknest-import-pet
description: Use during DeskNest development to add a bundled character from spritesheet-extended.png or check a sheet for missing cells, pose order, scale and Retina quality.
---

# Assess an extended sprite sheet

Prepare the artwork before building. Export the reviewed poses using the [bundled pet format](../../../DEVELOPMENT.md#bundled-pets). Keep the original sheet and this checker outside the app bundle.

## Check the input

Keep the original intact. Run the [read-only checker](scripts/check-sheet.swift) from the DeskNest root with the supplied file path.

```sh
xcrun swift .agents/skills/desknest-import-pet/scripts/check-sheet.swift "/path/to/spritesheet-extended.png"
```

The checker covers the layout used by the Tsuki and Yaya exports. It reads a single 1536 x 2288 PNG with eight columns and eleven rows. A valid layout has 74 occupied cells and 14 transparent cells. If the dimensions or occupancy differ, inspect the artwork and any supplied layout metadata before mapping it. A standard nine-row sheet lacks the two gaze rows. Resizing the whole sheet can hide missing poses.

## Verify the poses

Count from zero at the upper left. Compare with [Cell](../../../Sources/Behavior.swift) and check the visible drawings in this order.

| Row | Expected drawings |
| --- | --- |
| 0 | Six idle frames, then a neutral look in column 6 |
| 1 and 2 | Rightward and leftward travel |
| 3 through 8 | Wave, jump, failed, waiting, running and review, in order |
| 9 and 10 | Sixteen gaze directions clockwise from up in 22.5 degree steps |

Check headings 0, 4, 8 and 12 against up, right, down and left. Inspect intermediate poses for duplicates and reversals. If neutral differs from idle, review both drawings before reusing either. Select the six idle poses, three tilt columns and the two gaze rows. Use the DeskNest motion fields to map tilt and glance transitions. Omit rows 5 through 7 and the duplicate neutral frame from the final strips. DeskNest supplies pointer tracking and timing through `Behavior.tick`.

## Decide how to render the pet

The checker's percentages include tails and other moving parts. Use them to find suspect poses. For example, Tsuki's right-facing pose at 90 degrees originally lost 17.54% of the visible area relative to idle. The corrected sheet lost only 0.15%. Yaya's corrected right-facing pose gains 7.83% with the tail visible. Measure torso stability separately in the [pose review](../desknest-pet-art/references/pose-review.md).

Each sheet cell supplies 192 x 208 pixels. The current Large Retina view needs 336 x 364. Splitting or enlarging a sheet cannot recover the missing detail. Prefer the original pose strips when available. With only the sheet, verify the mapping at native resolution and explain the quality limit before choosing a redraw or accepting a softer result.

## Register and verify

Keep each cell's margins and foot position when extracting it. For asymmetric designs, preserve the supplied left and right poses. Reusing a mirrored run can reverse markings.

Continue with [pet registration](../desknest-pet-art/SKILL.md#add-a-pet) and [verification](../desknest-verify/SKILL.md). On a clean installation with no source sheet available, select the new pet from the built-in picker and switch back to each existing pet. Check the portrait, restored settings and nest placement.
