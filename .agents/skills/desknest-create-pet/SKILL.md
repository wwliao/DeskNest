---
name: desknest-create-pet
description: Use to design a new DeskNest pet from a brief or reference image, review its appearance and motion, or finish its original PNG pose strips.
---

# Create a DeskNest pet

Start with the character brief. Route an existing `spritesheet-extended.png` to [sheet import](../desknest-import-pet/SKILL.md) and corrections to a bundled pet to [pet artwork](../desknest-pet-art/SKILL.md). Work locally in DeskNest. Leave ChatGPT pets and account settings untouched.

## Plan the character

1. Choose a stable ID distinct from the pets in [Catalog.swift](../../../Sources/Catalog.swift). Use a leading ASCII letter followed by letters, digits, underscores or hyphens. Keep the display name separate.
2. [Create a work folder and plan](references/production.md#start-a-revision) or resume the requested revision. Record the species, personality, reference images, colors, markings, expression and left-right differences. Identify details that must stay visible at Small.
3. Show the target size, [pose sequence](references/production.md#draw-the-poses) and file list. Resolve any missing design choices that would change the drawing. For a planning request, stop here.

## Approve the appearance

Generate one front-facing, open-eyed pose using the [PNG and scale requirements](references/production.md#prepare-the-artwork). Compare the new pose with the [feather shading guide](../desknest-pet-art/references/pose-review.md#feather-shading) before drawing any motion. Show the original, the three desktop sizes beside Sanko and Yaya, the pet in the nest and a 20 pt head portrait on light and dark backgrounds.

Wait for the owner to approve the appearance, proportions and perch position. Save the chosen original as `canonical.png`. In `character.json`, update the measurements, eye line and portrait crop, then set `approval.appearance` to the approved revision.

## Approve the motion

Reuse the approved face and proportions. Follow the [pose sequence and reuse guidance](references/production.md#draw-the-poses). Make a short prototype with a blink, travel in each direction, a jump, a tilt, the four cardinal looks and **all four wave frames**. Run the [prototype checks](references/production.md#check-the-frames) and show the owner a timed preview at Medium.

In the Relax preview, place an occasional wave at a randomly chosen pause between completed blinks, glances or tilts. Start and end in neutral. Include at least one full wave so the owner can judge the transition. Leave the app scheduler unchanged.

Wait for approval of the movement and transitions. Record the approved preview and timing in `approval.motion`. If the base design changes, revisit both approvals. If only a gesture changes, review that transition again.

## Finish the artwork

Reuse the approved poses and draw only the missing frames. Run the [full checks](references/production.md#check-the-frames). Deliver the reviewed strips, plan, original artwork, previews and measurement report. Identify unresolved issues by pose and size.

Stop at the artwork unless the owner requested app integration. For integration, follow the [loader and playback checks](references/production.md#integrate-on-request).
