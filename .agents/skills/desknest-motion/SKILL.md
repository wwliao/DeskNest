---
name: desknest-motion
description: Use for DeskNest gaze, Follow movement across displays, Relax gestures such as blinking, tilting and waving, or transitions into and out of Auto Relax.
---

# Change pet motion

Reproduce the transition in [Tests/Checks.swift](../../../Tests/Checks.swift) with explicit timestamps, cursor positions and visible screen frames in points. Drive [Behavior.tick](../../../Sources/Behavior.swift) directly. Use the existing seeded `TestRandom` for gestures so a failing sequence can be replayed.

## Gaze and travel

Measure the bearing from the [eye offset](../../../DEVELOPMENT.md#pet-settings) in the pet manifest. Sweep all 16 headings, then move the cursor across a sector boundary and through the neutral zone. In Observe, the center should stay fixed as the head turns. Keep the previous heading near sector boundaries to prevent flicker. Disable Auto Relax during a long gaze test.

In Follow, move the pointer far enough to trigger travel, then reverse direction. The bird should stop short of the pointer and cancel an obsolete trip. Test a brief crossing and a sustained stop on a second display with a negative origin. Check that the pet stays on the first display during the brief crossing and lands inside the second display after the pause.

## Idle transitions

Run the same idle sequence in Observe and Follow. Keep `mode` and its menu checkmark intact while `activeMode` changes. Test just before, at and after the configured delay. During travel, measure inactivity from the last pointer movement. The bird must still enter Auto Relax and cancel its trip.

Move the pointer by one point. Check that the chosen behavior resumes on that tick, then repeat the idle cycle. With Auto Relax off, idle time must leave Observe and Follow active. Manual Relax should ignore movement.

## Relax gestures

Sample durations when scheduling each gesture. Set the tilt columns and durations in the manifest. Verify each configured peak appears between the lead and trail poses. Check the seeded five-minute sequence for varied glance holds and occasional double blinks and tilts. Look for an open frame between paired blinks and a complete turn, hold and return. After a long pause, resume without replaying missed gestures.

Check that each wave starts and ends in neutral and completes both sweeps without interrupting another gesture. Move the pointer while the wing is raised in Auto Relax. Observe and Follow must resume on that tick. In manual Relax the wave should finish.
