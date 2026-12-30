---
name: desknest-session
description: Use for DeskNest pet selection, preferences, restore and reset, display changes, Hide and Show, or Return to Nest behavior.
---

# Change session state

## First launch

Start with empty DeskNest preferences in an isolated test. The chooser should appear before any bird. Try each pet as the first choice and compare its initial settings with the [installation guide](../../../docs/Installation.txt). The bird should start inside the visible nest at the lower right of the main display regardless of the cursor location or which standalone apps are running. Keep DeskNest independent of their defaults and launch order.

## Save and switch pets

Decide what should survive switching pets and relaunching. In [Nest.swift](../../../Sources/Nest.swift), put individual settings in `PetOptions` and shared settings in `Preferences`. Keep temporary visibility on the live session.

Capture `Nest.preferences` before replacing the active model. Follow [SessionTests.swift](../../../Tests/SessionTests.swift) to give the pets different settings, switch back and forth, then recreate the session from the saved snapshot. Check each setting after both transitions. In particular, change the shared delay while one pet has Auto Relax disabled. Switching pets must preserve that switch and the shared delay.

When changing the Codable schema, decode a saved DeskNest fixture without the new field. A missing required key can discard the whole profile. Use isolated test defaults and check that reset preserves the selected pet, language and login choice.

## Restore a position

A missing `center` means the bird is perched. Recompute `Home.perch` on resize or display changes. Away from the nest, resize the bird and verify the feet stay on the same baseline unless the screen edge forces a correction. Test a saved position on a secondary display, then remove that display. The bird should return to a reachable perch.

## Change visibility

Hide the nest and verify that the bird stays put. Hide the bird too, then invoke Return to Nest. The bird and nest should reappear at their original positions.

## Return to Nest

Start away from the nest in each mode. Check that the bird runs from its current position, hops over the rim and lands on the perch. Move the pointer during the run, then hold it still. In Follow, only movement after landing should draw the bird away. Dragging during the run should cancel it.

Switch pets or quit during a return. The bird should be perched when restored. Keep first launch, reset and recovery from a disconnected display immediate.
