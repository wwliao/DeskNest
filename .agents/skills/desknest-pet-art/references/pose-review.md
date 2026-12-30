# Review size, sharpness and expression

## Establish a reference

Use each bird's own `Cell(0, 0)` as the neutral reference. Save the original, the failing pose and their transition at the same display size, zoom and screen position. Hide the nest to expose the feet. Compare the body against the same bird throughout the sequence.

## Feather shading

Use Tsuki and Yaya as style references. Keep feathers matte with subtle, broad changes in tone. Preserve the species’ color markings and the white catchlights in open eyes. Keep bright rims, glossy streaks and reflected highlights off the crest, wings and tail.

Compare the neutral pose and menu portrait with the references at the same display size on light and dark backgrounds. For a repair, match the bird’s neutral pose and both neighboring frames.

## Color and contour changes

For a palette change, compare decoded RGBA pixels before and after export at native resolution. Check every affected frame, including optional strips and separate layers. Preserve alpha, ink, pupils and catchlights. Confirm the changes stay inside the requested region and other pets are untouched.

Sample solid interior pixels in sRGB. Account for premultiplied alpha when checking rendered colors. For Hoshi and Tsuki, verify both feet against `checkFootColor` in [Checks.swift](../../../../Tests/Checks.swift), including overlapping toes during side runs. Inspect the menu portrait and build-time icon sources separately if the edited feature appears there.

When a body feature changes, trace the intended contour and fill it before exporting the strip. For a removed tail, continue the belly line into the ankles and reconstruct the wing edge on both running profiles. Inspect the entire old outline on light and dark backgrounds. A single clear pixel at the tail tip can miss a narrow band near the body.

Inspect the body PNG and its hit mask with the separate layer hidden. Restore the layer for motion and pointer checks.

## When the body seems to grow or shrink

- Align the torso and planted feet first. A bounding box grows when a crest turns, a wing extends or a tail appears. Fitting each box to the same height makes the chest pulse.
- For [Tsuki](../../../../Resources/Pets/Tsuki/Poses), match the head at the shoulders. Keep the collar seam below the eyes and bill, including the deepest nod. Inspect strip cuts for clipped crest tips and stray feathers from the next pose.
- Play [Hoshi](../../../../Resources/Pets/Hoshi/Poses) beside Tsuki in sync. Compare every pose, including headings 2 through 4 in both directions. Keep the same crest, pupils, eye reflections, height and foot placement. Inspect the belly and ankles with the long tail hidden. Tsuki’s short tail must be absent from Hoshi’s drawing and hit mask.

## Separate tails

Inspect both profiles with the separate layer off and on. On Hoshi, check the roots against the rump at both screen edges and every size. Only the tail may shorten. On [Yaya](../../../../Resources/Pets/Yaya/Poses), check the side views and both running directions. Replay [tail motion](../../desknest-motion/SKILL.md#tail-motion) with all layers visible.

## Feet and takeoff

- Inspect the ankle outlines from belly to toes on light and dark backgrounds. Check for cut-off ankles, a leftover standing leg, toes crossing the belly or gaps next to the short tail.
- Step through both side runs and, when present, all eight front frames. Check that each foot lifts and makes contact in turn. Replay the loop seam and transition to the jump at normal speed.
- Keep the same scale through the jump. Check the apex lift and match the resting floor at takeoff and landing. Inspect the feet with the nest hidden, then check the rim on landing.
- Compare the foot center and floor of all four wave frames with neutral. Watch both sweeps for sliding.

## When feathers blur or the face changes

Inspect the [finished strips](../../../../DEVELOPMENT.md#bundled-pets) at native size. Keep high-resolution originals for all 16 gaze directions and return to the source drawing for changes in scale. Resample once at export. Use the alpha mask for coverage and the full rendered image for display. When adding a display size, verify the image supplies at least two pixels per point along both axes.

If the export would enlarge a source crop, obtain a larger original or redraw the affected PNG at sufficient resolution. Compare the eye highlights, bill angle and expression with that exact source pose. Check Tsuki's cyan eye rings and swept crest, and Yaya's hooked bill and yellow-tipped tail.

## Automated checks

Run `./test.sh` and record the worst difference for each bird. [Checks.swift](../../../../Tests/Checks.swift) counts mask pixels with alpha at least 128. Each of the 16 tail-free gaze poses must differ from neutral by less than 1% in area. Jump endpoints have a separate limit of less than 4%. Check the foot and wing assertions too. A shifted body can keep exactly the same area.

For the two flycatchers, the tests also sample the brightest crest feathers above the eyes across all 16 turns. Check the wings, tail and other gestures visually.

## Visual checks

At Small, Medium and Large, sweep the pointer around the bird in Observe, then return to eye level at the center. Alternate front and profile. Trigger a jump, run in both directions in Follow, and watch the blink and tilt in Relax. Review any other changed strip frame by frame.

Step through head turns, wing lifts and tail movement with all layers visible. Check [feather shading](#feather-shading) across transitions and loop boundaries. If a feather flashes brighter or darker, correct the affected frame and replay the sequence at normal speed.

For return changes, follow the [route checks](../../desknest-motion/SKILL.md#return-to-nest) and compare [feet and takeoff](#feet-and-takeoff) at each size.

Check for sudden size changes, sliding feet, blurred edges, seams and changes in expression. Restore the nest and check the feet against the rim. Report the affected pet, size and transition for any remaining defect. A passing area check cannot certify the face or movement.
