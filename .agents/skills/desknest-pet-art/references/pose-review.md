# Review size, sharpness and expression

The front view once looked larger than a turned pose even though both frames filled the same canvas. The continuous SVG experiment made Sanko's turns look unnatural. Keep the original high-resolution PNG poses and their 16 gaze directions. The nest has its own drawing pipeline.

## Establish a reference

Use each bird's own `Cell(0, 0)` as the neutral reference. Save the original, the failing pose and their transition at the same display size, zoom and screen position. Hide the nest to expose the feet. Compare the body against the same bird throughout the sequence.

## When the body seems to grow or shrink

- Align the torso and planted feet first. A bounding box grows when a crest turns, a wing extends or a tail appears. Fitting each box to the same height makes the chest pulse.
- For [Sanko](../../../../Sources/Artwork/SankoBook.swift), match the head at the shoulders. Keep the collar seam below the eyes and bill, including the deepest nod. Inspect strip cuts for clipped crest tips and stray feathers from the next pose.
- For [Yaya](../../../../Sources/Artwork/YayaBook.swift), compare the torso with `includeTail: false`. Restore the tail behind the body for the final review. It should appear in the appropriate side views and both walking directions.
- Keep a consistent scale through each jump. Preserve the lift at the apex and match the resting floor at takeoff and landing.
- For waves, compare the foot center and floor in all four frames with the neutral pose. Centering a raised wing by its outline made Yaya slide sideways. Check both sweeps with the nest hidden, then restore the rim.

## When feathers blur or the face changes

Start from `Resources/Pets/<ID>/Poses`. Keep the single high-quality resampling step in [SpriteBook.place](../../../../Sources/Artwork/SpriteBook.swift). Use the alpha mask for coverage and the full rendered image for display. When adding a display size, verify the image supplies at least two pixels per point along both axes.

If `scale * density` exceeds one, obtain a larger original or redraw the affected PNG at sufficient resolution. Compare the eye highlights, bill angle and expression with that exact source pose. Check Sanko's cyan eye rings and swept crest, and Yaya's hooked bill and yellow-tipped tail.

## Automated checks

Run `./test.sh` and record the worst difference for each bird. [Checks.swift](../../../../Tests/Checks.swift) counts mask pixels with alpha at least 128. Each of the 16 tail-free gaze poses must differ from neutral by less than 1% in area. Jump endpoints have a separate limit of less than 4%. Check the foot and wing assertions too. A shifted body can keep exactly the same area.

## Visual checks

At Small, Medium and Large, sweep the pointer around the bird in Observe, then return to eye level at the center. Alternate front and profile. Trigger a jump, run in both directions in Follow, and watch the blink and tilt in Relax. Review any other changed strip frame by frame.

Check for sudden size changes, sliding feet, blurred edges, seams and changes in expression. Restore the nest and check the feet against the rim. Report the affected pet, size and transition for any remaining defect. A passing area check cannot certify the face or movement.
