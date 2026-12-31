---
name: desknest-import-pet
description: Inspect or import a spritesheet-extended.png for DeskNest, including missing poses, frame order and Retina quality.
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

Check headings 0, 4, 8 and 12 against up, right, down and left. Inspect intermediate poses for duplicates and reversals. If neutral differs from idle, review both drawings before selecting the first idle frame. Keep the side runs, wave, jump and both gaze rows. Select three tilt columns from row 8 and map them to the [motion settings](../../../DEVELOPMENT.md#pet-settings). Omit rows 5–7 and the duplicate neutral.

## Vertical returns

The extended sheet has no front stride. Row 7 is a work animation. With only the sheet, omit `motion.verticalRun` and `running-front.png` so vertical returns use one hop. If separate front artwork is available, check its [footwork](../desknest-pet-art/references/pose-review.md#feet-and-takeoff) before enabling it. Verify the chosen [return route](../desknest-motion/SKILL.md#return-to-nest) after registration.

## Sleep poses

The extended sheet has no dozing strip. With only the sheet, omit `motion.dozing` and `dozing.png`. Verify a brief rest using the pet’s closed-eye idle pose. If the artist supplies [sleep poses](../../../DEVELOPMENT.md#sleep-poses), check [both gestures](../desknest-motion/SKILL.md#sleep-and-waking) before enabling them.

## Decide how to render the pet

The checker's percentages include tails and other moving parts. Use them to find suspect poses. Measure torso stability separately in the [pose review](../desknest-pet-art/references/pose-review.md).

Each sheet cell supplies 192 x 208 pixels. The current Large Retina view needs 336 x 364. Splitting or enlarging a sheet cannot recover the missing detail. Prefer the original pose strips when available. With only the sheet, verify the mapping at native resolution and explain the quality limit before choosing a redraw or accepting a softer result.

## Register and verify

Keep each cell's margins and foot position when extracting it. For asymmetric designs, preserve the supplied left and right poses. Reusing a mirrored run can reverse markings.

Continue with [pet registration](../desknest-pet-art/SKILL.md#add-a-pet). On a clean installation with no source sheet available, select the new pet from the built-in picker and switch back to each existing pet. Check the portrait, restored settings and nest placement.
