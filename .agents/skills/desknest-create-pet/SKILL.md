---
name: desknest-create-pet
description: Design a DeskNest pet from a brief or reference image, review its appearance and motion, or finish original pose strips.
---

# Create a DeskNest pet

Route an existing `spritesheet-extended.png` to [sheet import](../desknest-import-pet/SKILL.md) and corrections to a bundled pet to [pet artwork](../desknest-pet-art/SKILL.md).

## Plan the character

1. Choose an unused ID following [Pet settings](../../../DEVELOPMENT.md#pet-settings). Plan a front run unless the bird should hop on vertical returns. Plan [sleep poses](../../../DEVELOPMENT.md#sleep-poses) and a separate tail for [Relax sway](../../../DEVELOPMENT.md#relax-sway) independently.
2. [Create a work folder and plan](references/production.md#start-a-revision) or resume the requested revision. Record the species, personality, reference images, colors, markings, expression and left-right differences. Identify details that must stay visible at Small.
3. Show the target size, [pose sequence](references/production.md#draw-the-poses) and file list. Resolve any missing design choices that would change the drawing. For a planning request, stop here.

## Approve the appearance

Generate one front-facing, open-eyed pose using the [PNG and scale requirements](references/production.md#prepare-the-artwork). Compare the new pose with the [feather shading guide](../desknest-pet-art/references/pose-review.md#feather-shading) before drawing any motion. Show the original, the three desktop sizes beside Tsuki and Yaya, the pet in the nest and a 20 pt head portrait on light and dark backgrounds.

Wait for the owner to approve the appearance, proportions and perch position. Save the chosen original as `canonical.png`. In `character.json`, update the measurements, eye line and portrait crop, then set `approval.appearance` to the approved revision.

## Approve the motion

Reuse the approved face and proportions. Follow the [pose sequence and reuse guidance](references/production.md#draw-the-poses). Make a short prototype with a blink, both side runs, a jump, a tilt, the four cardinal looks and **all four wave frames**. For a planned front run, show a complete stride into the jump with the nest directly below the bird. Run the [prototype checks](references/production.md#check-the-frames) and show the owner a timed preview at Medium.

Choose a continuous Relax excerpt with a complete wave from neutral and back. Keep the app scheduler unchanged. Preview each planned [sleep gesture](../desknest-motion/SKILL.md#sleep-and-waking) and [tail sweep](../desknest-motion/SKILL.md#tail-motion) before approval.

Wait for approval of the movement and transitions. Record the approved preview and timing in `approval.motion`. If the base design changes, revisit both approvals. If only a gesture changes, review that transition again.

## Finish the artwork

Reuse the approved poses and draw only the missing frames. Run the [full checks](references/production.md#check-the-frames). Deliver the reviewed strips, plan, original artwork, previews and measurement report. Identify unresolved issues by pose and size.

Stop at the artwork unless the owner requested app integration. For integration, follow the [loader and playback checks](references/production.md#integrate-on-request).
