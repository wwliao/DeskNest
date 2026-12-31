# DeskNest pose production

## Start a revision

Run [studio.swift](../scripts/studio.swift) from the DeskNest root. Set `id` to the chosen pet ID. Match the flags to the planned artwork. The command lists required files in `character.json`. Supply the drawings separately.

- `--vertical-run` adds `running-front.png` for front strides.
- `--dozing` adds `dozing.png` for nodding and nest naps.
- `--both-tilts` adds a second tilt sequence for the opposite side.
- `--mirror-left` omits the left strip from the plan for a symmetric run. Mirror each pose in place and preserve the frame order. Draw both directions when markings or accessories would switch sides.
- `--tail` requires `Poses/tail.png` in the work folder. Plan [sway placements](../../../../DEVELOPMENT.md#relax-sway) if the tail moves while the bird faces forward.

```sh
studio=.agents/skills/desknest-create-pet/scripts/studio.swift
plan=$(xcrun swift "$studio" plan "$id" --vertical-run --dozing) || exit 1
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

Use a 192 x 208 logical canvas with a top-left origin. Compare the torso and planted feet with the reference pets at the same magnification. The plan's targets are starting values. The current birds stand about 155 to 170 units tall with their feet at y = 195 to 199. Record `eyeLineY` in logical units and `portraitCrop` as `[x, y, width, height]` in original pixels. Convert the eye line using [Pet settings](../../../../DEVELOPMENT.md#pet-settings).

Keep the original resolution in `Poses/`. Cut at transparent gaps and record each source rectangle, alignment and scale. Anchor the torso and feet at a shared scale. Fitting every outline separately makes the body shrink when a wing extends. Preserve lift during jumps. Leave room for the crest, bill, wings and tail throughout.

During export, resample each original once in premultiplied RGBA with a high-quality filter into a 336 × 364 display frame. Each source crop must cover its destination at 1.75 pixels per logical unit without enlargement. Keep check frames separate from display artwork.

Preview at all three [PetSize.dimensions](../../../../Sources/Behavior.swift). Use [Home.perch](../../../../Sources/Nest.swift) and the [preview layer order](../../../../Tools/Preview.swift) to place the pet between `Home.png` and `HomeFront.png`. Check the feet with the nest hidden and the seat depth with the rim visible.

## Draw the poses

When using another bird as a reference, work on a copy of the complete sequence. Follow the [color and contour checks](../../desknest-pet-art/references/pose-review.md#color-and-contour-changes). Compare each pair of frames and play both sequences in sync before approval.

Read the counts from `stripFrames`. Keep these poses in left-to-right playback order.

| Strip | Action |
| --- | --- |
| `idle.png` | Rest facing forward, lower the lids, close, reopen, open fully, settle. Use the first pose for neutral. |
| `running-right.png` and `running-left.png` | Alternate foot contacts and passing poses. Close the loop without a pause. Omit the left file only when mirroring. |
| `running-front.png` (optional) | Keep the body facing forward. Alternate foot contacts half a cycle apart. Check [ankles and takeoff](../../desknest-pet-art/references/pose-review.md#feet-and-takeoff) at the loop seam and before the jump. |
| `dozing.png` (optional) | Use the [sleep pose order](../../../../DEVELOPMENT.md#sleep-poses). Review the nod and nap separately. |
| `waving.png` | Start with the wing down, lift it toward the cheek, extend it outward, then lower it. Relax repeats the two middle poses for a second sweep. Keep both feet planted. |
| `jumping.png` | Take off, rise, reach the apex, descend, land on the original floor. |
| `tilt.png` | Lean into the tilt, hold the peak, return. For two sides, put the second sequence after the first. |
| `look-row-9.png` and `look-row-10.png` | Turn clockwise from up in 22.5 degree steps. Split after index 7. Up, right, down and left are indices 0, 4, 8 and 12. Keep the front-facing rest separate. |

Keep the directional runs for Follow, Wander and returns. Omit `failed.png`, `waiting.png` and the work animation `running.png`. Keep `character.json`, raw inputs and previews outside `Poses/`. Keep ChatGPT metadata and sprite sheets out of the bundle.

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

Inventory checks the plan, filenames and PNG data. Count the actual drawings on a numbered contact sheet and match their order to the plan, including optional strips. The measurement report covers gaze, jumps and waves. For sleep poses, follow the [visual checks for sleep](../../desknest-motion/SKILL.md#sleep-and-waking).

Watch a timed loop with all layers restored. Use [Behavior.swift](../../../../Sources/Behavior.swift) for pose order and timing. Check front to profile and back, both gaze seams (7 to 8 and 15 to 0), travel loops, wave entry and exit, tilt recovery and landing. Follow the [visual checks](../../desknest-pet-art/references/pose-review.md#visual-checks) at all three sizes. Record the worst area change, any alignment fixes and outstanding visual issues.

## Integrate on request

Convert the approved work folder to the [bundled pet format](../../../../DEVELOPMENT.md#bundled-pets). Write `pet.json` for every pet.

- Copy enabled `verticalRun` and `dozing` flags from `character.json` into `motion`. Omit each unused flag and its strip.
- Export both running directions even when the source was mirrored.
- For a two-sided tilt, map the shared transition and both peaks to the three runtime columns.
- Export a separate tail beside the portrait and map its placements in `tail.strips`.

Follow the [registration checks](../../desknest-pet-art/SKILL.md#add-a-pet). Check the new pet’s wave in [manual and automatic Relax](../../desknest-motion/SKILL.md#relax-gestures). Replay the [return routes](../../desknest-motion/SKILL.md#return-to-nest) with the exported pet.
