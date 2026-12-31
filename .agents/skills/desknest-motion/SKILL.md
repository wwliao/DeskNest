---
name: desknest-motion
description: DeskNest gaze, Follow travel, Wander, dozing, jumps, Return to Nest routes, tail motion and manual or Auto Relax timing.
---

# Change pet motion

Reproduce the transition with explicit timestamps, cursor positions and visible screen frames in points. Use [Behavior.tick](../../../Sources/Behavior.swift) for individual gestures and [Nest.tick](../../../Sources/Nest.swift) for session transitions. For desktop timing, advance by `1 / Double(nest.rate)` while the clock is running. Record the [TestRandom](../../../Tools/TestRandom.swift) seed for replay.

## Gaze and travel

Measure the bearing from the [eye offset](../../../DEVELOPMENT.md#pet-settings) in the pet manifest. Sweep all 16 headings, then move the cursor across a sector boundary and through the neutral zone. In Observe, the center should stay fixed as the head turns. Keep the previous heading near sector boundaries to prevent flicker. Disable Auto Relax during a long gaze test.

In Follow, move the pointer far enough to trigger travel, then reverse direction. The bird should stop short of the pointer and cancel an obsolete trip. Test a brief crossing and a sustained stop on a second display with a negative origin. Check that the pet stays on the first display during the brief crossing and lands inside the second display after the pause.

## Return to Nest

Use `checkVerticalReturn` in [Checks.swift](../../../Tests/Checks.swift) to test all sizes. Measure the route from the starting center to the perch once. Keep the same approach through landing.

- Within 30° of vertical, including the boundary, test both directions. With [verticalRun](../../../DEVELOPMENT.md#pet-settings) enabled and distance greater than 75% of the frame height, complete whole front strides before jumping. Preview the bird directly above the nest first so it runs toward the viewer.
- For shorter vertical routes or pets without a front run, play the five jump frames directly. If the bird is less than one point from the perch, dock immediately.
- Outside that angle, test both side runs just beyond the boundary. Face the direction of travel. After either kind of run, slow down over jump columns 1–3 and land exactly on the perch.

Check [return state](../desknest-session/SKILL.md#return-to-nest) for locks, cancellation and restoration. For changes to the drawings, review [feet and takeoff](../desknest-pet-art/references/pose-review.md#feet-and-takeoff).

## Tail motion

Use [Hoshi’s checks](../../../Tests/HoshiChecks.swift) for his configured [tail placements](../../../DEVELOPMENT.md#separate-tails). Select motion through the manifest. Verify a pet without the corresponding override still uses the base poses.

- In Observe, start at eye level, look straight up and down, then sweep to both profiles. Hoshi’s tucked tail should extend opposite the turn and retract smoothly on the way back.
- In Relax, sample the seeded sequence at 30 Hz for pets with `sway`. A sweep takes 2.8 seconds, passes through the center, reaches both extremes and returns to rest without moving the body. In Auto Relax, move the pointer at an extreme and check [wake timing](#idle-transitions).
- Compare Yaya’s sweep with both Follow profiles at every size. Watch the gold tips pass behind the blue wing edges and disappear at center. Check for a flash at the change of side, then watch the forward pause before the next scan.
- Hoshi tucks his tail for in-place jumps and vertical returns. During a Follow hop, both feathers dip with the body. On side returns they trail the final stride and fold out of sight before touchdown.

## Idle transitions

Run the same idle sequence in Observe and Follow. Keep `mode` and its menu checkmark intact while `activeMode` changes. Test just before, at and after the configured delay. During Follow travel, measure inactivity from the last pointer movement. The bird must still enter Auto Relax and cancel its trip.

Move the pointer by one point. Check that the chosen behavior resumes on that tick, then repeat the idle cycle. With Auto Relax off, idle time must leave Observe and Follow active. Manual Relax should ignore movement.

## Relax gestures

Sample durations when scheduling each gesture. Set the tilt columns and durations in the manifest. Verify each configured peak appears between the lead and trail poses. Check the [seeded five-minute sequence](../../../Tests/Checks.swift) for varied glance holds and occasional double blinks and tilts. Look for an open frame between paired blinks and a complete turn, hold and return. After a long pause, resume without replaying missed gestures.

Replay both directions at 30 Hz. Check that the first and last gaze
poses are sustained looks. Enter and leave a scan directly from neutral,
without a passing glance or tilt. A separate tilt can follow after
0.30–0.58 seconds at center.

Trace a flight across neighboring headings. Keep moving past the upward
or downward heading when changing sides, with the tail tucking at that
point. Check the 0.15–0.21 second transitions, a hover and an occasional
reversal after a pause. Compare a steady 3–5 second look straight down
with a slower crawl through headings 7, 8 and 9 in either direction.
In five minutes, expect more looks than tilts and more tilts than waves.

Replay twelve minutes of Relax. Check the rare low hop against a click
jump. Both should land on the original toes, but the low hop skips the
highest pose. Move the pointer mid-hop in manual and Auto Relax. Only
Auto Relax should yield to the pointer. Check that a nap postpones a hop.

Check that each wave starts and ends in neutral and completes both sweeps without interrupting another gesture. Move the pointer while the wing is raised in Auto Relax. Observe and Follow must resume on that tick. In manual Relax the wave should finish.

## Wander

Replay [WanderChecks.swift](../../../Tests/WanderChecks.swift) at each size.
Measure each trip from one stop to the next. Count a hop followed by a
run as one trip. Exclude returns to the perch from the
[local range limit](../../../Sources/Wander.swift).

- Start at the nest, then drag the bird to a new spot. Both starts should
  allow a pause and a short first trip. Later stops may reach farther.
  Check that canceling a plan leaves the range unchanged.
- Move the pointer near the destination before takeoff. The bird should
  abandon that spot. A glance at a nearby pointer must leave Wander active.
- Watch the bird face its destination, hop over the rim and land behind
  it on return. On a left hop, Hoshi’s feathers should stay on the right
  until tucked. Reverse this check for a right hop.

Check [Wander session state](../desknest-session/SKILL.md#wander) for
return locks, interruptions and saved positions.

## Sleep and waking

For frequency changes, replay uninterrupted sessions on the desktop
and in the nest. Use the same pets, seeds and durations before and after.
Count brief rests, dozes and deep naps separately. Report time asleep as
a share of the session. Exclude blinks and count a peek between nods as
part of the same doze.

Use the twenty-minute Relax replay in [WanderChecks.swift](../../../Tests/WanderChecks.swift)
to check the awake interval and a brief rest after a deep nap. In Wander,
check at most one rest per stop and let the gesture finish before departure.
A pet without [sleep poses](../../../DEVELOPMENT.md#sleep-poses) should
use only its own idle frames for brief rests.

For artwork changes, inspect each size in the [sleep previews](../../../DEVELOPMENT.md#readme-previews).
Replay the same poses without the rim to expose both feet.

- During a doze, keep the body upright and toes visible. Watch the head
  dip and rebound. The eyes should occasionally open halfway.
- During a nest nap, keep the bill centered as the body widens into an
  oval. The belly should gradually cover both feet down to the toe tips.
  During breathing, the toes stay planted and the head stops nodding.
- On waking, check for sudden changes in bill width or crest size.
  Hide the nest during a nap and check that the bird stands up in place.

Check [clicks during sleep](../desknest-ui/SKILL.md#pointer-handling).
In Auto Relax, move the pointer mid-nod and check for an immediate
return to Observe or Follow.
