# DeskNest

Build with the macOS Command Line Tools and a current SDK. Quit the running
development copy before rebuilding. No external assets or packages are required.

| Command | Result |
| --- | --- |
| `./test.sh` | Check the catalog, PNGs, gaze, travel, relaxation, switching, saved positions and nest state |
| `./build.sh` | Build and locally sign the universal executable under `build/DeskNest.app` |
| `./preview.sh` | Render the size previews, full-body portraits, feature demos and `dist/DeskNest.gif` |
| `./package.sh` | Verify and package the app and source separately |
| `build/DeskNest.app/Contents/MacOS/DeskNest --check-bundle` | Check version labels, licenses and artwork without a window server |
| `build/DeskNest.app/Contents/MacOS/DeskNest --smoke-test` | Check panels, picker and menus in a logged-in graphical session, then quit without saving preferences |

Run `./build.sh` before previewing or packaging. Both commands read the existing app.
For the checks required by each change, see [Verification](.agents/skills/desknest-verify/SKILL.md).

## Project map

- `Sources/Catalog.swift` holds language settings and translated labels.
- `Sources/Behavior.swift` controls the single active animation. The selected mode is distinct from a temporary Relax interval.
- [Wander.swift](Sources/Wander.swift) chooses stops and rest times. The first exploration step is at most 1.5 frame widths. Each completed stop adds 0.35 up to 3.25, capped at 28% of the display width. Returns use the existing route to the perch.
- `Sources/Nest.swift` stores a profile per stable pet ID and one active ID. A missing pet coordinate denotes a perched bird. The shared nest center defaults to the lower right of the main display. `Home` leaves room for a Large bird and derives the perch from the nest frame.
- `Sources/Desktop.swift` creates the bird and two nest layers. `Sprites.swift` handles dragging. Both nest layers check `Nest.canMoveNest` through the controller, and the model rejects moves during a return. `Menus.swift` and `Views.swift` implement the bilingual controls.
- `Sources/About.swift` reads the release version and the two bundled licenses. The About window shows `CFBundleShortVersionString`. Keep the build number in `CFBundleVersion` for distribution.
- `Sources/Artwork` discovers [bundled pets](#bundled-pets), loads the PNG strips and builds the masks for pointer interactions.
- [Tail.swift](Sources/Artwork/Tail.swift) validates separate tail placements and shares their geometry between drawing and hit testing.
- [NestGeometry.swift](Sources/NestGeometry.swift) supplies landmarks for the desktop nest and [nest drawing](Tools/NestDrawing.swift).
- [Preview.swift](Tools/Preview.swift) renders size samples and the Relax loop. [ReadmeMedia.swift](Tools/ReadmeMedia.swift) renders pet pairs and feature demos.

## Dragging a bird or nest

Check for a landing only on release. When the user drags a bird,
`Home.acceptsDrop` checks the pointer and the area from the bird's center
to its feet. When the user drags an empty nest, `Home.containsFeet` checks
the visible bird's feet against the final nest frame. The pointer can be
anywhere on the rim. Both drops and Return to Nest use `Behavior.land`.

## Bundled pets

Add one self-contained folder under [Resources/Pets](Resources/Pets). Use
[Tsuki](Resources/Pets/Tsuki/pet.json) for a single body layer,
[Yaya](Resources/Pets/Yaya/pet.json) for occasional tail poses or
[Hoshi](Resources/Pets/Hoshi/pet.json) for a tail that extends past the body.

| Path relative to the pet folder | What to ship |
| --- | --- |
| `pet.json` | DeskNest identity, picker settings, motion and optional tail placements |
| `portrait.png` | Square transparent headshot, at least 40 pixels per side for a 20 pt menu item |
| `Poses/` | Eight base strips from [SpriteBook.strips](Sources/Artwork/SpriteBook.swift) plus `running-front.png` and `dozing.png` when [enabled](#pet-settings) |
| `tail.png` | Optional horizontal strip of pre-drawn tail poses behind the body |

Use a transparent 336 × 364 pixel tile for each body frame. This corresponds
to 192 × 208 logical units at 1.75 pixels per unit and covers Large at 2×.
Align the torso and feet before export. Keep the origin and body scale fixed
when a wing or tail extends. Save final colors, contours and both travel
directions. The loader slices each strip without scaling. It reuses the first
idle frame for neutral. The base set has 50 drawings and 51 body keys.
With the front run it has 58 drawings and 59 body keys. Dozing adds seven drawings and keys. Each tail variant
adds a key to the same frame table and reuses the body image and hit mask.

### Pet settings

Use the folder name as the permanent `id`. Begin with an ASCII letter and use
only ASCII letters, digits, hyphens and underscores. Keep IDs unique ignoring
case. Renaming an ID disconnects saved preferences. Change `name` for display
text. The picker sorts by `order`, then ID. Choose a `tint` from
[Pet.Tint](Sources/Artwork/Pet.swift) and set `cardOffset` in points to shift
the card drawing and its shadow together.

Measure the eye line downward from the top of the logical body. Set
`eyeOffset` to 104 minus that measurement.

Use `"motion": {}` for a standard three-frame tilt and a vertical hop.
Override only the fields that differ from the [shared defaults](Sources/Artwork/Pet.swift).
Column numbers in `tilt.png` start at zero. Times are in seconds.

| Action | Default settings |
| --- | --- |
| Glance | Start and end in neutral. Use adjacent gaze headings to track a moving target. Reserve `tilt.png` for a separate tilt after the scan. |
| Tilt | Play `lead` (0), one of `peaks` (`[1]`), then `trail` (2). |
| Timing | `leadTime` is 0.12 and `trailTime` is 0.13. Hold the peak between `minPause` (1.2) and `maxPause` (2.2). |

For front-facing runs on vertical returns, set `motion.verticalRun` to
`true` and ship eight frames in `Poses/running-front.png`. Omit the flag
and strip for pets that hop the entire vertical route. Both variants use
`jumping.png` for the hop. See [Return to Nest](.agents/skills/desknest-motion/SKILL.md#return-to-nest)
for route selection and timing.

Set `motion.dozing` to `true` to enable `Poses/dozing.png`. Its seven
closed-eye frames show three increasing head dips (0–2), the deepest
nod (3), a partial crouch (4) and two low, forward-facing breathing
poses (5–6). Light dozing alternates a downward nod with
an upright recovery and a half-open glance. Deep sleep skips the quick
nod and keeps the bill centered through each breath.
Keep the toes planted as the belly gradually covers them. Keep the feet
still through both breaths and tuck the tail. Without this strip and flag,
the bird uses its own idle frames for closed-eye rests in all three
behaviors. See the [motion checks](Tests/WanderChecks.swift).

In uninterrupted Relax and Auto Relax, allow 75–135 seconds after a
rest before the next eligible blink. A doze becomes possible after one
minute and a nest nap after three. With all three available, the odds
are 50% brief rest, 28% doze and 22% nap. Wander makes one attempt per
stop (20% on the desktop, 65% in the nest) if time permits.

### Separate tails

Omit both `tail` and `tail.png` when the body already includes its tail.
For a separate layer, inspect every body frame with the tail hidden.
Set `tail.count` to the number of equal tiles in `tail.png`. Bake direction
and rotation into those tiles. Reuse the same tile for identical poses.

#### Base strips

`tail.rest` supplies the default placement for the eight base strips.
Without it, omitted strips have no separate tail. Override a base strip in
`tail.strips` using its filename without `.png`. Supply one entry per frame.
Use `null` to hide the tail or an object with a zero-based `image` index
and an optional `rect` of `[x, y, width, height]`.

For `running-left` and `running-right`, supply four placements if the tail
repeats on the second step. Supply all eight when the steps differ.
The body strip always has eight frames.

The front run always hides the separate tail. [TailPlan](Sources/Artwork/Tail.swift)
rejects `running-front` as a tail key even when the body strip is enabled.

Tail rectangles use logical units from the **bottom left** of the body.
The default `[0, 0, 192, 208]` aligns a body-sized overlay. A rectangle
can extend 64 units past either side. Keep its root inside the body and
provide at least 1.75 pixels per unit in each direction. Drawing and hit
testing use the same rectangle. At a display edge, the tail shortens while
the body keeps its size and position.

#### Jumps

In-place jumps and vertical returns use `jumping` placements. The rare
Relax hop uses columns 0, 1, 3 and 4 to stay below the full jump apex.
Follow and side returns also use the base jump placements unless you
supply these overrides in `tail.strips`.

- `follow-hop` covers all five jump frames.
- `landing-left` and `landing-right` each cover jump columns 1–3. The name
  describes the bird’s travel direction toward the perch.

#### Relax sway

`tail.strips.sway` uses the neutral body. Supply 21 placements from far left
to far right. Match the center entry to the resting tail, using `null` for
a tucked tail. Each sweep takes 2.8 seconds. Allow at least 1.5 seconds
before the next scan. See [tail motion](.agents/skills/desknest-motion/SKILL.md#tail-motion)
for playback checks.

## Illustration and sources

The original poses for Tsuki and Yaya came from the owner's standalone
projects. The flycatchers share proportions and motion timing. Each has
its own finished artwork. Keep high-resolution working files and temporary
exports outside the bundle. The app icon and the color and gray nest icons use Hoshi’s
[perched pose](Tools/Art/Perched.png) and [tail feathers](Tools/Art/Streamers.png).
The active menu bar portrait comes from the selected pet’s `portrait.png`.

[Tools/main.swift](Tools/main.swift) renders the nest layers, color and gray
nest icons and Finder artwork. On the desktop, `Home.png` shows the complete
nest. `HomeFront.png` repeats the near rim over the perched bird’s feet.
Small icons use a simplified weave.

## README previews

Run `./preview.sh` to render the README animations with Hoshi. A catalog
without Hoshi uses the first pet in picker order. Pass a pet ID, for example
`./preview.sh Yaya`, to change only the eight feature demos. Each run
replaces the generated files in `dist/`.

After [visual verification](.agents/skills/desknest-verify/SKILL.md#visual-changes),
review the affected outputs in `dist/` against [README.md](README.md).

- `DeskNest.gif` shows 21 continuous seconds of Hoshi in the nest. Both
  this loop and `Relax.gif` use excerpts around a wave. For frequency
  checks, replay the full sequence in `Tests/Checks.swift`. Check the
  single and double blinks, glances to both sides, head tilt, tail sweep
  and two wing sweeps. The rim should cover his feet throughout. Check
  that the last frame loops smoothly into the first.
- Each pet PNG pairs the standing pose with the first leftward running frame.
  Use the same scale for both, based on standing height without the separate
  tail. Check that the longest tail fits and the feet share a baseline.
- In the mode demos, check Hoshi’s gaze, Follow direction changes and a
  complete Relax wave. In the nest loop, watch for a short pause facing
  forward between a scan and a head tilt, then a longer hold at the peak.
  In Click to Jump, check that he lands where he started.
- In Wander, check the nod, breathing, wake-up, hop out and return. Long
  pauses are cut from the preview. Review each `*-Doze.png` sheet in
  `build/preview-images/` at all three sizes.
- In Return to Nest, check the side run, hop and landing. In both drag demos,
  the feet should stay visible until the first release, then remain behind
  the rim throughout the second drag.

Copy only reviewed, affected files from `dist/` to [docs/images/](docs/images),
including `DeskNest.gif` when the Relax loop changes. Match filenames to the
README image links. Run [the preview checks](Tests/ReadmeChecks.swift)
through `./test.sh` after replacing pet PNGs.

## GitHub social preview

The [1280 × 640 banner](docs/images/DeskNest-Social-Preview.png) also heads the
README. It is maintained separately from `./preview.sh`. Follow the
[banner checks](.agents/skills/desknest-nest-art/SKILL.md#github-social-preview)
when changing Hoshi or the nest in the banner.
