# DeskNest pose production

## Start a revision

Run [studio.swift](../scripts/studio.swift) from the DeskNest root. Set `id` to the chosen pet ID. For a new revision, add any applicable flags to the `plan` command before redirecting its output.

- `--both-tilts` adds a second tilt sequence for the opposite side.
- `--mirror-left` derives leftward travel from a symmetric rightward run. Mirror each pose in place and preserve the frame order. Draw both directions when markings or accessories would switch sides.
- `--tail` keeps a moving tail on a separate layer for alignment and measurement.

```sh
studio=.agents/skills/desknest-create-pet/scripts/studio.swift
plan=$(xcrun swift "$studio" plan "$id") || exit 1
mkdir -p "build/CharacterStudio/$id"
run=$(mktemp -d "build/CharacterStudio/$id/run.XXXXXX") || exit 1
mkdir "$run"/{originals,Poses,previews,qa}
printf '%s\n' "$plan" > "$run/character.json"
printf '%s\n' "$run"
```

To resume, set `studio` and `run` to the script and saved revision paths. Read the plan and both approval records before continuing. Preserve prior revisions. Keep approved originals and the plan with the deliverables before cleaning `build/`.

## Prepare the artwork

Inspect the supplied images first. Use the image generation tool with `transparent_background: true`. Save each unmodified PNG, prompt and reference list under `originals/`. After appearance approval, attach `canonical.png` to every request and include the relevant approved pose for a repair. Specify the exact gesture, facing, frame order and features that must stay fixed. Include the [feather shading guide](../../desknest-pet-art/references/pose-review.md#feather-shading) in the first drawing prompt and every pose or repair prompt. Match the approved neutral pose across strips, including any separate tail.

Ask for a single horizontal row of complete, separated poses with clear margins and a consistent viewpoint. Exclude shadows, labels, guides and background art. Check each original with `xcrun swift "$studio" source "$file"`. Inspect the alpha edges against light and dark backgrounds. Redraw only the affected poses if a pose is clipped, too small, fused to a neighbor or off model.

Use a 192 x 208 logical canvas with a top-left origin. Compare the torso and planted feet with the reference pets at the same magnification. The plan's targets are starting values. The current birds stand about 155 to 170 units tall with their feet at y = 195 to 199. Record `eyeLineY` in logical units and `portraitCrop` as `[x, y, width, height]` in original pixels. The app's eye offset is `104 - eyeLineY`.

Keep the original resolution in `Poses/`. Cut at transparent gaps and record each source rectangle, alignment and scale. Anchor the torso and feet at a shared scale. Fitting every outline separately makes the body shrink when a wing extends. Preserve lift during jumps. Leave room for the crest, bill, wings and tail throughout.

Follow [SpriteBook.place](../../../../Sources/Artwork/SpriteBook.swift) for a single resampling step into a 336 x 364 display frame. Each source crop must cover its destination at 1.75 pixels per logical unit without enlargement. Keep check frames separate from display artwork.

Preview at 84 x 91, 120 x 130 and 168 x 182 points. Use [Home.perch](../../../../Sources/Nest.swift) and the [preview layer order](../../../../Tools/Preview.swift) to place the pet between `Home.png` and `HomeFront.png`. Check the feet with the nest hidden and the seat depth with the rim visible.

## Draw the poses

When a new pet shares another pet’s poses, start with the complete original sequence. Preserve the eyes, outlines and motion timing wherever the design matches. Check for inherited features that should disappear, such as Sanko’s short tail on Hoshi. Compare each pair of frames and play both sequences in sync before approval.

Read the counts from `stripFrames`. Keep these poses in left-to-right playback order.

| Strip | Action |
| --- | --- |
| `idle.png` | Rest facing forward, lower the lids, close, reopen, open fully, settle. Use the first pose for neutral. |
| `running-right.png` and `running-left.png` | Alternate foot contacts and passing poses. Close the loop without a pause. Omit the left file only when mirroring. |
| `waving.png` | Start with the wing down, lift it toward the cheek, extend it outward, then lower it. Relax repeats the two middle poses for a second sweep. Keep both feet planted. |
| `jumping.png` | Take off, rise, reach the apex, descend, land on the original floor. |
| `tilt.png` | Lean into the tilt, hold the peak, return. For two sides, put the second sequence after the first. |
| `look-row-9.png` and `look-row-10.png` | Turn clockwise from up in 22.5 degree steps. Split after index 7. Up, right, down and left are indices 0, 4, 8 and 12. Keep the front-facing rest separate. |

Keep the directional runs for Follow. Omit `failed.png`, `waiting.png` and the work animation `running.png`. Keep `character.json`, raw inputs and previews outside `Poses/`. Skip ChatGPT exports, including `pet.json` and `spritesheet-extended.png`.

## Check the frames

Export transparent 192 x 208 copies of the aligned poses under `qa/`. Hide the separate tail for body measurements. Use these zero-based paths relative to `qa/`.

- `frames/idle/00.png`
- `frames/waving/00.png` through `03.png`
- `frames/jumping/00.png` through `04.png`
- `look/00.png` through `15.png`, using only `00`, `04`, `08` and `12` for the prototype

For the motion review, run the prototype check.

```sh
xcrun swift "$studio" measure "$run/qa" --prototype > "$run/prototype.json"
```

For the complete set, check the contents of `Poses/` and all gaze directions.

```sh
xcrun swift "$studio" inventory "$run" > "$run/inventory.json"
xcrun swift "$studio" measure "$run/qa" > "$run/measurements.json"
```

Resolve errors and inspect every `review` entry. The checker counts pixels with alpha at least 128. Relative to rest, the area difference must be below 1% for each gaze and below 4% for takeoff and landing. All three must keep the resting floor. The apex must lift at least 16 logical pixels. For a nonzero wave offset, compare the feet with the neutral pose and correct any sliding.

Compare each strip to the planned count and order on a numbered contact sheet. The inventory checks filenames and PNG data only. Watch a timed loop with all layers restored. Use [Behavior.swift](../../../../Sources/Behavior.swift) for pose order and timing. Check front to profile and back, both gaze seams (7 to 8 and 15 to 0), travel loops, wave entry and exit, tilt recovery and landing. Follow the [visual checks](../../desknest-pet-art/references/pose-review.md#visual-checks) at all three sizes. Record the worst area change, any alignment fixes and outstanding visual issues.

## Integrate on request

Check the current [cell layout](../../../../Sources/Behavior.swift), [bundle check](../../../../Sources/DeskNest.swift) and [tests](../../../../Tests/Checks.swift) before [registering a pet](../../desknest-pet-art/SKILL.md#add-a-pet). Sanko and Yaya have 74 cells each. Hoshi uses 51, including the neutral alias and three tilt frames. List the required keys in `Pet.cells`. Validate the keys each pet actually uses. Keep the existing books intact and avoid padding unused rows with duplicate drawings.

Check the new pet's wave in [manual and automatic Relax](../../desknest-motion/SKILL.md#relax-gestures). Complete [app verification](../../desknest-verify/SKILL.md) for every bundled pet.
