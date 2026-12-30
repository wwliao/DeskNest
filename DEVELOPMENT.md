# DeskNest

Build with the macOS Command Line Tools and a current SDK. Quit the running
development copy before rebuilding. No external assets or packages are required.

| Command | Result |
| --- | --- |
| `./test.sh` | Check all pet renderers, gaze, travel, relaxation, switching, saved positions and nest state |
| `./build.sh` | Build and locally sign the universal executable under `build/DeskNest.app` |
| `./preview.sh` | Render the size previews, full-body portraits, feature demos and `dist/DeskNest.gif` |
| `./package.sh` | Verify and package the app and source separately |
| `build/DeskNest.app/Contents/MacOS/DeskNest --check-bundle` | Check version labels, licenses and artwork without a window server |
| `build/DeskNest.app/Contents/MacOS/DeskNest --smoke-test` | Check panels, picker and menus in a logged-in graphical session, then quit without saving preferences |

## Project map

- `Sources/Catalog.swift` defines the selectable pets, artwork loader, eye height, tilt poses and local language choice.
- `Sources/Behavior.swift` controls the single active animation. The selected mode is distinct from a temporary Relax interval.
- `Sources/Nest.swift` stores a profile per stable pet ID and one active ID. A missing pet coordinate denotes a perched bird. The shared nest center defaults to the lower right of the main display. `Home` leaves room for a Large bird and derives the perch from the nest frame.
- `Sources/Desktop.swift` creates the bird and two nest layers. `Sprites.swift` handles dragging. Both nest layers check `Nest.canMoveNest` through the controller, and the model rejects moves during a return. `Menus.swift` and `Views.swift` implement the bilingual controls. No network access is needed.
- `Sources/About.swift` reads the release version and the two bundled licenses. The About window shows `CFBundleShortVersionString`. Keep the build number in `CFBundleVersion` for distribution.
- `Sources/Artwork` loads PNG strips under `Resources/Pets/<ID>/Poses`. To add another character, add its stable ID and pose profile to the catalog, supply a renderer for the cell layout and cover it in the tests. The shared engine needs no duplicate app target.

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

## Illustration and sources

The original poses and alignment logic for Sanko and Yaya come from
the owner's Sanko 1.3.6 and Yaya 1.0.6 projects. Both flycatchers start
from the original poses in `SankoBook`. Apply `SankoPalette` only to Sanko
after alignment. The app icon and menu artwork use that palette too.
Keep the shared PNG strips in their original colors.

`HoshiBook` uses the original poses and portrait crop. It applies a single palette sampled
from Hoshi’s painted poses and clips Sanko’s short tail from the body
and hit mask. Only `tail.png` is unique to Hoshi in the app bundle.

When updating Sanko’s PNGs or alignment, check both flycatchers in sync.
The clipping paths use the 336 × 364 display bitmap. Check the ankles,
belly and both running profiles before restoring the long tail. `Tail`
uses the same bounds for drawing and hit testing. At a screen edge,
shorten the tail horizontally while keeping the body size and center.

The nest is an original stylized drawing viewed slightly from above. Its leaves, woven straw
and dimensions are illustrative. No biological scale is implied.

Edit `Tools/NestDrawing.swift` for the vector contours and
`Sources/NestGeometry.swift` for the shared rim, foot and branch landmarks.
`Tools/main.swift` rasterizes the PNG layers, menu portraits and ICNS entries.
The desktop uses a full background with the near rim repeated above the feet.
The small icon uses a simplified weave. `Tools/Preview.swift` composites the
same PNGs and animation frames over a demo background. It switches pets every
seven seconds for the demo.

`Tools/ReadmeMedia.swift` renders front and side views and drives Sanko through
the three modes with `Behavior.tick`. The Click to Jump demo calls `Nest.jump`
when the pointer reaches Sanko. A ring highlights the click or drag in the
demos only.

The Return to Nest demo calls `Nest.returnToNest` and draws the front rim
over Sanko's feet when she lands. Drag the Bird uses `Nest.drag` to drop
Sanko into the nest. Drag the Nest uses `Nest.moveNest` to slide the empty
nest under her feet. Both demos then move the nest with Sanko inside.

After building, run `./preview.sh` and review the files in `dist/`. Check that
Sanko completes a wave in Relax, lands where she started in Click to Jump
and runs back before hopping into the nest in Return to Nest.
In both drag demos, check that Sanko's feet stay visible until the first
release. The rim should then cover her feet throughout the second drag.

Copy the approved `Sanko.png`, `Yaya.png`, `Hoshi.png`, `Observe.gif`, `Follow.gif`,
`Relax.gif`, `ClickToJump.gif`, `ReturnToNest.gif`, `DragNest.gif` and
`NestUnderBird.gif` into `docs/images/`.
