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

## Project map

- `Sources/Catalog.swift` holds language settings and translated labels.
- `Sources/Behavior.swift` controls the single active animation. The selected mode is distinct from a temporary Relax interval.
- `Sources/Nest.swift` stores a profile per stable pet ID and one active ID. A missing pet coordinate denotes a perched bird. The shared nest center defaults to the lower right of the main display. `Home` leaves room for a Large bird and derives the perch from the nest frame.
- `Sources/Desktop.swift` creates the bird and two nest layers. `Sprites.swift` handles dragging. Both nest layers check `Nest.canMoveNest` through the controller, and the model rejects moves during a return. `Menus.swift` and `Views.swift` implement the bilingual controls. No network access is needed.
- `Sources/About.swift` reads the release version and the two bundled licenses. The About window shows `CFBundleShortVersionString`. Keep the build number in `CFBundleVersion` for distribution.
- `Sources/Artwork` discovers [bundled pets](#bundled-pets), loads the PNG strips and builds the masks for pointer interactions.

## About DeskNest

Open About DeskNest from the menu bar and the bird's context menu. Both
should bring the same window forward. Open Licenses and switch languages
in Settings with both windows open. Check the tagline, version, links and
license tabs. The original license texts should remain readable offline.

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
| `Poses/` | Eight horizontal PNG strips in the order defined by [SpriteBook.strips](Sources/Artwork/SpriteBook.swift) |
| `tail.png` | Optional horizontal strip of pre-drawn tail poses behind the body |

Use a transparent 336 × 364 pixel tile for each body frame. This corresponds
to 192 × 208 logical units at 1.75 pixels per unit and covers Large at 2×.
Align the torso and feet before export. Keep the origin and body scale fixed
when a wing or tail extends. Save final colors, contours and both travel
directions. The loader slices each strip without scaling. It reuses the first
idle frame for neutral. The eight strips contain 50 drawings.

### Pet settings

Use the folder name as the permanent `id`. Begin with an ASCII letter and use
only ASCII letters, digits, hyphens and underscores. Keep IDs unique ignoring
case. Renaming an ID disconnects saved preferences. Change `name` for display
text. The picker sorts by `order`, then ID. Choose a `tint` from
[Pet.Tint](Sources/Artwork/Pet.swift) and set `cardOffset` in points to shift
the card drawing and its shadow together.

Measure the eye line downward from the top of the logical body. Set
`eyeOffset` to 104 minus that measurement. In `motion`, use zero-based
columns of `tilt.png` for `enterLeft`, `enterRight` and `exit` around a
glance. A tilt plays `lead`, one of `peaks`, then `trail`. Set `leadTime`,
`trailTime`, `minPause` and `maxPause` in seconds.

### Separate tails

Omit both `tail` and `tail.png` when the body already includes its tail.
For a separate layer, inspect every body frame with the tail hidden.
Set `tail.count` to the number of equal tiles in `tail.png`. Bake direction
and rotation into those tiles. Reuse the same tile for identical poses.

`tail.rest` applies to any strip missing from `tail.strips`. Without it,
those strips have no tail. Use the strip filename without `.png` as the key.
Supply one entry per frame. Use null to hide the tail, or an object with a
zero-based `image` index and an optional `rect` of `[x, y, width, height]`.

The `jumping` strip controls the five poses of an in-place jump. Traveling
hops use those same poses and tails unless you supply a tail override.
Use `follow-hop` for all five Follow frames. For Return to Nest, supply
three entries for jump columns 1–3 in `landing-left` or `landing-right`.
The names describe the direction of travel toward the nest. Measure the angle
from the starting position to the perch.

For returns within 30° of vertical, set `motion.verticalRun` to true and
include an eight-frame `Poses/running-front.png`. Both directions use this
front-facing stride followed by the usual `jumping` strip.
At distances up to 75% of the pet frame height, skip the run and play all
five jump frames. Pets without this option use a single front-facing hop
for vertical returns.

The optional `tail.strips.sway` sequence uses the neutral body during Relax.
Supply 21 tail placements from the far left to the far right. The middle
entry is the resting position and can be null. No body strip is needed.
Relax starts at the center, sweeps to one side, crosses to the other and
returns to the center in 2.8 seconds.

Tail rectangles use logical units from the **bottom left** of the body.
The default `[0, 0, 192, 208]` aligns a body-sized overlay. A rectangle
can extend 64 units past either side. Keep its root inside the body and
provide at least 1.75 pixels per unit in each direction. Drawing and hit
testing use the same rectangle. At a display edge, the tail shortens while
the body keeps its size and position.

Run the tests, build and preview from the project root. The tests load each
pet in isolation. Inspect the preview for swapped headings, stray outlines,
foot drift and changes in expression that a valid manifest cannot detect.

## Illustration and sources

The original poses for Tsuki and Yaya came from the owner's standalone
projects. The flycatchers share proportions and motion timing. Each has
its own finished artwork. Keep high-resolution working files and temporary
exports outside the bundle. The app icon and the color and gray nest icons use Hoshi’s
[perched pose](Tools/Art/Perched.png) and [tail feathers](Tools/Art/Streamers.png).
The active menu bar portrait follows the selected pet.

The nest is an original stylized drawing viewed slightly from above. Its leaves, woven straw
and dimensions are illustrative. No biological scale is implied.

Edit `Tools/NestDrawing.swift` for the vector contours and
`Sources/NestGeometry.swift` for the shared rim, foot and branch landmarks.
`Tools/main.swift` rasterizes the PNG layers, menu portraits and ICNS entries.
The desktop uses a full background with the near rim repeated above the feet.
The small icon uses a simplified weave. `Tools/Preview.swift` composites the
same PNGs and animation frames over a demo background. It switches pets every
seven seconds for the demo.

`Tools/ReadmeMedia.swift` pairs each standing pose with the first frame of the
leftward run. Both poses use the same scale, based on standing height without
the separate tail. The tool also drives Tsuki through the three modes
with `Behavior.tick`. The Click to Jump demo calls `Nest.jump`
when the pointer reaches Tsuki. A ring highlights the click or drag in the
demos only.

The Return to Nest demo calls `Nest.returnToNest` and draws the front rim
over Tsuki's feet when she lands. Drag the Bird uses `Nest.drag` to drop
Tsuki into the nest. Drag the Nest uses `Nest.moveNest` to slide the empty
nest under her feet. Both demos then move the nest with Tsuki inside.

After building, run `./preview.sh` and review the files in `dist/`. Check that
Tsuki completes a wave in Relax, lands where she started in Click to Jump
and runs back before hopping into the nest in Return to Nest.
In both drag demos, check that Tsuki's feet stay visible until the first
release. The rim should then cover her feet throughout the second drag.

Copy the approved `Tsuki.png`, `Yaya.png`, `Hoshi.png`, `Observe.gif`, `Follow.gif`,
`Relax.gif`, `ClickToJump.gif`, `ReturnToNest.gif`, `DragNest.gif` and
`NestUnderBird.gif` into `docs/images/`.
