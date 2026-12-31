---
name: desknest-ui
description: DeskNest menus, pet picker, Settings, About, Licenses, localization, pointer handling, click to wake and Launch at Login.
---

# Change the interface

## Menu commands

Use [Menus.swift](../../../Sources/Menus.swift) to route shared commands through `buildMenu` and `performRequest`. For persistent pet changes, call `sync(save: true)` in [Desktop.swift](../../../Sources/Desktop.swift). Invoke the command from the menu bar and the bird's context menu when both are accessible. Reopen both and compare the checkmarks and enabled states.

Select Wander in each menu and check the icon, tooltip and checkmark in both languages. Auto Relax applies only to Observe and Follow. During Auto Relax the selected mode stays checked.

Keep the label "Return to Nest" for the command that sends the bird to the current nest position.

## Windows and language

In [Views.swift](../../../Sources/Views.swift), keep `ViewState` visible to the properties that use it. Use `tr` in [Catalog.swift](../../../Sources/Catalog.swift) for both languages. Switch languages with a window open, then reopen the menus. Check labels, window titles and button widths in each language.

With four or more pets, scroll to the last card, select it and reopen the picker. Check the label, tint, shadow and full silhouette. Switch pets while the current and incoming frames use the same neutral cell. [BirdView.show](../../../Sources/Sprites.swift) must check both the cell and the sprite book so the old image cannot linger after a switch.

## About and Licenses

Open About DeskNest from both menus. The same window should come forward. Open Licenses, switch languages in Settings and check the tagline, release version, links and license tabs in both languages. Keep the original license texts readable offline.

## Pointer handling

Check `Desktop.render` against the current frame's hit mask and the press state in `BirdView`. Try a click on the body, a click through transparent pixels and a drag across the silhouette edge. The drag should continue until release. Enable Click Through and confirm the menu bar can turn it off again.

With Click Through off, exercise [clickBird](../../../Sources/Behavior.swift) on the same spot during a blink and a brief rest. A blink still allows a jump. A click during a rest, nod, half-open peek or nap wakes the bird in place. Wait until it wakes, then click again to jump.

In Relax and Wander, check that waking preserves the mode. In Auto Relax, park the pointer over the bird before it falls asleep so movement cannot wake it first. Click once and verify the selected mode resumes without a jump.

Drag the front rim while the bird is perched and the empty nest while the bird is away or hidden. Test the transparent corners and the bird's exposed breast. Click Through must disable dragging on both nest layers and the bird. During Return to Nest, verify [click and drag behavior](../desknest-session/SKILL.md#return-to-nest). Check both layers again after landing.

## Launch at Login

Read the current `SMAppService.mainApp.status` when Settings regains focus. For pending approval, verify the Login Items link and status message. Record which macOS states you exercised.
