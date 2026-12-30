# Review size, sharpness and expression

The front view once looked larger than a turned pose even though both frames filled the same canvas. The continuous SVG experiment made Tsuki's turns look unnatural. Retain high-resolution originals when exporting the 16 PNG gaze directions. The nest has its own drawing pipeline.

## Establish a reference

Use each bird's own `Cell(0, 0)` as the neutral reference. Save the original, the failing pose and their transition at the same display size, zoom and screen position. Hide the nest to expose the feet. Compare the body against the same bird throughout the sequence.

## Feather shading

Use Tsuki and Yaya as style references. Keep feathers matte with subtle, broad changes in tone. Preserve the species’ color markings and the white catchlights in open eyes. Keep bright rims, glossy streaks and reflected highlights off the crest, wings and tail.

Compare the neutral pose and menu portrait with the references at the same display size on light and dark backgrounds. For a repair, match the bird’s neutral pose and both neighboring frames.

## Color and contour changes

For a palette change, preserve the original alpha channel, ink, pupils and catchlights. Compare every exported frame with its reference at native resolution. Check the menu portrait and build-time icon sources separately.

When a body feature changes, trace the intended contour and fill it before exporting the strip. For a removed tail, continue the belly line into the ankles and reconstruct the wing edge on both running profiles. Inspect the entire old outline on light and dark backgrounds. A single clear pixel at the tail tip can miss a narrow band near the body.

Inspect the body PNG and its hit mask with the separate layer hidden. Restore the layer for motion and pointer checks. Record the failing area in a regression test and verify it rejects the original defect.

## When the body seems to grow or shrink

- Align the torso and planted feet first. A bounding box grows when a crest turns, a wing extends or a tail appears. Fitting each box to the same height makes the chest pulse.
- For [Tsuki](../../../../Resources/Pets/Tsuki/Poses), match the head at the shoulders. Keep the collar seam below the eyes and bill, including the deepest nod. Inspect strip cuts for clipped crest tips and stray feathers from the next pose.
- Play [Hoshi](../../../../Resources/Pets/Hoshi/Poses) beside Tsuki in sync. Compare every pose, including headings 2 through 4 in both directions. Keep the same crest, pupils, eye reflections, height and foot placement. Inspect the belly and ankles with the long tail hidden. Tsuki’s short tail must be absent from Hoshi’s drawing and hit mask.
- Restore Hoshi’s two long feathers behind the body. Check both running directions and both screen edges at each size. Only the tail may shorten at an edge. In Follow, check that both feathers dip together during a traveling hop. For an in-place jump, check that the tail stays hidden throughout. Run home from both sides and check that the tail trails the last stride, shortens during the hop and disappears before touchdown.
- For [Yaya](../../../../Resources/Pets/Yaya/Poses), compare the torso in `Sprite.picture` before compositing. Restore the tail behind the body for the final review. It should appear in the appropriate side views and both walking directions.
- Keep a consistent scale through each jump. Preserve the lift at the apex and match the resting floor at takeoff and landing.
- For waves, compare the foot center and floor in all four frames with the neutral pose. Centering a raised wing by its outline made Yaya slide sideways. Check both sweeps with the nest hidden, then restore the rim.

## When feathers blur or the face changes

Inspect the [finished strips](../../../../DEVELOPMENT.md#bundled-pets) at native size. Return to the original drawing for changes in scale. Resample once at export. Use the alpha mask for coverage and the full rendered image for display. When adding a display size, verify the image supplies at least two pixels per point along both axes.

If the export would enlarge a source crop, obtain a larger original or redraw the affected PNG at sufficient resolution. Compare the eye highlights, bill angle and expression with that exact source pose. Check Tsuki's cyan eye rings and swept crest, and Yaya's hooked bill and yellow-tipped tail.

## Automated checks

Run `./test.sh` and record the worst difference for each bird. [Checks.swift](../../../../Tests/Checks.swift) counts mask pixels with alpha at least 128. Each of the 16 tail-free gaze poses must differ from neutral by less than 1% in area. Jump endpoints have a separate limit of less than 4%. Check the foot and wing assertions too. A shifted body can keep exactly the same area.

For the two flycatchers, the tests also sample the brightest crest feathers above the eyes across all 16 turns. Check the wings, tail and other gestures visually.

## Visual checks

At Small, Medium and Large, sweep the pointer around the bird in Observe, then return to eye level at the center. Alternate front and profile. Trigger a jump, run in both directions in Follow, and watch the blink and tilt in Relax. Review any other changed strip frame by frame.

Step through head turns, wing lifts and tail movement with all layers visible. Check [feather shading](#feather-shading) across transitions and loop boundaries. If a feather flashes brighter or darker, correct the affected frame and replay the sequence at normal speed.

Return to Nest from directly below and above, then repeat just inside and outside 30° from vertical. Inside that angle, check that the feet alternate, the bird faces forward throughout the run and hop, and Hoshi keeps his tail tucked. Step through all eight front frames on light and dark backgrounds. Follow both ink edges from the belly to each toe. Check for cut-off ankles, a leftover standing leg, toes crossing the belly or gaps next to a short tail. Repeat close to the rim to check the short hop. Outside that angle, verify the bird runs in profile toward the nest.

Check for sudden size changes, sliding feet, blurred edges, seams and changes in expression. Restore the nest and check the feet against the rim. Report the affected pet, size and transition for any remaining defect. A passing area check cannot certify the face or movement.
