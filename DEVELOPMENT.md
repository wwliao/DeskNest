# DeskNest

Build with the macOS Command Line Tools and a current SDK. Quit the running
development copy before rebuilding. No external assets or packages are required.

| Command | Result |
| --- | --- |
| `./test.sh` | Check the catalog, PNGs, all four modes, sleep and waking, switching, saved positions and nest state |
| `./build.sh` | Build and locally sign the universal executable under `build/DeskNest.app` |
| `./preview.sh` | Render [size and sleep previews, pet portraits and feature demos](#readme-previews) |
| `./package.sh` | Verify and package the app and source separately |
| `build/DeskNest.app/Contents/MacOS/DeskNest --check-bundle` | Check version labels, licenses and artwork without a window server |
| `build/DeskNest.app/Contents/MacOS/DeskNest --smoke-test` | Check panels, picker and menus in a logged-in graphical session, then quit without saving preferences |

Run `./build.sh` before previewing or packaging. Both commands read the existing app.
For the checks required by each change, see [Verification](.agents/skills/desknest-verify/SKILL.md).

## Project map

- `Sources/Catalog.swift` holds language settings and translated labels.
- [Behavior.swift](Sources/Behavior.swift) runs the selected mode. Auto Relax temporarily changes `activeMode` in Observe and Follow. Wander uses the same resting gestures between trips.
- [Wander.swift](Sources/Wander.swift) chooses stops, departure times and when to return. Each completed stop expands the search around the bird up to a limit based on its size and display width. A return uses the existing route to the perch.
- [Checks.swift](Tests/Checks.swift) replays Relax gestures and Auto Relax transitions. [WanderChecks.swift](Tests/WanderChecks.swift) covers exploration, returns, sleep poses and waking.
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
[Yaya](Resources/Pets/Yaya/pet.json) for a tail that shares artwork between turns and sways or
[Hoshi](Resources/Pets/Hoshi/pet.json) for a tail that extends past the body.

| Path relative to the pet folder | What to ship |
| --- | --- |
| `pet.json` | DeskNest identity, picker settings, motion and optional tail placements |
| `portrait.png` | Square transparent headshot, at least 40 pixels per side for a 20 pt menu item |
| `Poses/` | Eight base strips from [SpriteBook.strips](Sources/Artwork/SpriteBook.swift) plus optional [front runs](#pet-settings) and [sleep poses](#sleep-poses) |
| `tail.png` | Optional horizontal strip of pre-drawn tail poses behind the body |

Use a transparent 336 × 364 pixel tile for each body frame. This corresponds
to 192 × 208 logical units at 1.75 pixels per unit and covers Large at 2×.
Align the torso and feet before export. Keep the origin and body scale fixed
when a wing or tail extends. Save final colors, contours and both travel
directions. The loader slices each strip without scaling. It reuses the first
idle frame for neutral. The base set has 50 drawings and 51 body keys.
Each optional body frame adds one drawing and one key. Each tail variant
adds a key and reuses the body image and hit mask.

### Pet settings

Use the folder name as the permanent `id`. Begin with an ASCII letter and use
only ASCII letters, digits, hyphens and underscores. Keep IDs unique ignoring
case. Renaming an ID disconnects saved preferences. Change `name` for display
text. The picker sorts by `order`, then ID. Choose a `tint` from
[Pet.Tint](Sources/Artwork/Pet.swift) and set `cardOffset` in points to shift
the card drawing and its shadow together.

Measure the eye line downward from the top of the logical body. Set
`eyeOffset` to 104 minus that measurement.

Use `"motion": {}` for a standard three-frame tilt, a vertical hop and
brief closed-eye rests. Override only the fields that differ from the
[MotionProfile defaults](Sources/Artwork/Pet.swift). A tilt can follow a scan.
Map `lead`, each entry in `peaks` and `trail` to zero-based columns in
`tilt.png`. Set `leadTime`, `minPause`, `maxPause` and `trailTime` in seconds.

For front-facing runs on vertical returns and Wander trips, set
`motion.verticalRun` to `true` and ship eight frames in
`Poses/running-front.png`. Omit the flag and strip for pets that hop
the entire vertical return. Both variants use `jumping.png` for the hop.
See [Return to Nest](.agents/skills/desknest-motion/SKILL.md#return-to-nest)
for route selection and timing.

### Sleep poses

Every pet uses its own `idle.png` for brief rests. To add nodding and nest
naps, set `motion.dozing` to `true` and ship `Poses/dozing.png`. Arrange
seven closed-eye frames from left to right. Columns 0–2 lower the head,
3 is the deepest nod, 4 is a partial crouch and 5–6 form the breathing pair.
The two gestures take different paths through the strip. Check both in
[sleep playback](.agents/skills/desknest-motion/SKILL.md#sleep-and-waking).

For timing and probabilities, see `RelaxMotion` in [Behavior.swift](Sources/Behavior.swift).
In Relax and Auto Relax, longer rests become possible over time. The bird
can still rest briefly. Wander considers a rest once per stop and checks
how much time remains before departure.
Only a bird perched in a visible nest can take a deep nap.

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

Front runs and sleep poses hide the separate tail. [TailPlan](Sources/Artwork/Tail.swift)
rejects `running-front` and `dozing` as tail keys even when the body strips are enabled.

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
  describes the direction of travel. Wander reuses them for sideways hops,
  including the hop out of the nest.

#### Relax sway

`tail.strips.sway` uses the neutral body. Supply 21 placements from far left
to far right. Match the center entry to the resting tail, using `null` for
a tucked tail. See [tail motion](.agents/skills/desknest-motion/SKILL.md#tail-motion)
for timing and playback checks.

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

Run `./preview.sh` after building. In `build/preview-images/`, each pet
has a neutral pose at each size. Pets with [sleep poses](#sleep-poses)
also have a `<pet>-<size>-Doze.png` sheet with neutral followed by the
seven poses. These sheets include the nest rim.

The README animations feature Hoshi by default. A catalog
without Hoshi uses the first pet in picker order. Pass a pet ID, for example
`./preview.sh Yaya`, to change only the feature demos. Each run
replaces the demos in `dist/`. Run the default command again after a
pet-specific preview before copying Hoshi’s demos into the README.

Review the affected outputs in `dist/` against [README.md](README.md).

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
- In `Wander.gif`, check the descent into a nest nap, breathing, wake-up,
  hop out and return. The demo cuts long pauses. Use the
  [Wander checks](.agents/skills/desknest-motion/SKILL.md#wander) for timing and range.
- In `Sleep.gif`, compare the brief rest, nod and nest nap from left to
  right. Check that Hoshi peeks after nodding and stays low behind the rim
  while breathing. The loop skips repeated nods and breaths.
- In `ClickToJump.gif`, the first click should wake Hoshi in place.
  The second should make him jump and land where he started.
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
