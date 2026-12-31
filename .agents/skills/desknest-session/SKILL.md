---
name: desknest-session
description: DeskNest selection, saved preferences, reset, display changes, visibility, nest position, Wander and Return to Nest locks, cancellation or restoration.
---

# Change session state

## First launch

Start with empty DeskNest preferences in an isolated test. The chooser should appear before any bird. Try each pet as the first choice and compare its initial settings with the [installation guide](../../../docs/Installation.txt). The bird should start inside the visible nest at the lower right of the main display regardless of the cursor location or which standalone apps are running. Keep DeskNest independent of their defaults and launch order.

## Save and switch pets

Decide what should survive switching pets and relaunching. In [Nest.swift](../../../Sources/Nest.swift), put individual settings in `PetOptions` and shared settings in `Preferences`. Keep the bird’s temporary visibility on the live session. Save nest visibility in shared preferences.

Save the selected folder ID as a string. Check that changing a display name preserves its profile and that a missing ID opens the picker. Capture `Nest.preferences` before replacing the active model. Follow [SessionTests.swift](../../../Tests/SessionTests.swift) to give the pets different settings, switch back and forth, then recreate the session from the saved snapshot. Check each setting after both transitions. In particular, change the shared delay while one pet has Auto Relax disabled. Switching pets must preserve that switch and the shared delay.

When changing the Codable schema, decode a saved DeskNest fixture without the new field. A missing required key can discard the whole profile. Use isolated test defaults and check that reset preserves the selected pet, language and login choice.

## Restore a position

A missing `center` means the bird is perched. Recompute `Home.perch` on resize or display changes. Away from the nest, resize the bird and verify the feet stay on the same baseline unless the screen edge forces a correction. Test a saved position on a secondary display, then remove that display. The bird should return to a reachable perch.

## Move the nest

Drag the nest across displays with a perched bird and with an empty nest. Only a perched bird should move with it. Switch pets and relaunch to check that both use the same saved position. Test the top edge with a Large bird, then disconnect the display. The nest must remain reachable. Reset to Defaults should restore the lower-right position.

## Change visibility

Hide the nest and verify that the bird stays put. Hide the bird too, then invoke Return to Nest. Both should reappear immediately. The bird should return from its current position to the saved nest.

## Wander

Use [checkWanderSession](../../../Tests/WanderChecks.swift) as a fixture for these transitions.

- Switch pets or restore a snapshot away from the nest. Preserve Wander and
  the saved position. Start a fresh exploration there. Leave pending trips
  and sleep timers out of preferences.
- Hide the nest during an automatic return. On the next tick the bird
  should stop in place. Keep the nest hidden and check that the bird
  explores without returning. Changing modes also cancels an automatic return.
- Choose Return to Nest during an automatic return. The route should
  continue as a manual return. A subsequent mode change must let it finish.
- Compare the departure deadlines in [WanderMotion.settle](../../../Sources/Wander.swift).
  Return to Nest should schedule a longer stay than an automatic return,
  even when already perched. Measure the deadline separately from the
  final gesture and look toward the next stop.

## Return to Nest

Start away from the nest in each mode. Exercise the [return routes](../desknest-motion/SKILL.md#return-to-nest), including a short hop. Try moving the nest and clicking the bird during each phase. A click must not interrupt the return. The nest must stay fixed until the bird lands. Dragging the bird cancels the return and releases the lock. In Follow, only pointer movement after landing should draw the bird away.

Switch pets or quit during a return. The bird should be perched when restored. Keep first launch, reset and recovery from a disconnected display immediate.
