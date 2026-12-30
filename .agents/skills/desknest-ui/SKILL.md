---
name: desknest-ui
description: DeskNest menus, pet picker, Settings, About, Licenses, localization, pointer handling and Launch at Login.
---

# Change the interface

## Menu commands

Use [Menus.swift](../../../Sources/Menus.swift) to route shared commands through `buildMenu` and `performRequest`. For persistent pet changes, call `sync(save: true)` in [Desktop.swift](../../../Sources/Desktop.swift). Invoke the command from the menu bar and the bird's context menu when both are accessible. Reopen both and compare the checkmarks and enabled states.

Keep the label "Return to Nest" for the command that sends the bird to the current nest position.

## Windows and language

In [Views.swift](../../../Sources/Views.swift), keep `ViewState` visible to the properties that use it. Use `tr` in [Catalog.swift](../../../Sources/Catalog.swift) for both languages. Switch languages with a window open, then reopen the menus. Check labels, window titles and button widths in each language.

With four or more pets, scroll to the last card, select it and reopen the picker. Check the label, tint, shadow and full silhouette. Switch pets while the current and incoming frames use the same neutral cell. [BirdView.show](../../../Sources/Sprites.swift) must check both the cell and the sprite book so the old image cannot linger after a switch.

## About and Licenses

Open About DeskNest from both menus. The same window should come forward. Open Licenses, switch languages in Settings and check the tagline, release version, links and license tabs in both languages. Keep the original license texts readable offline.

## Pointer handling

Check `Desktop.render` against the current frame's hit mask and the press state in `BirdView`. Try a click on the body, a click through transparent pixels and a drag across the silhouette edge. The drag should continue until release. Enable Click Through and confirm the menu bar can turn it off again.

Drag the front rim while the bird is perched and the empty nest while the bird is away or hidden. Test the transparent corners and the bird's exposed breast. Click Through must disable dragging on both nest layers and the bird. During Return to Nest, verify [click and drag behavior](../desknest-session/SKILL.md#return-to-nest). Check both layers again after landing.

## Launch at Login

Read the current `SMAppService.mainApp.status` when Settings regains focus. For pending approval, verify the Login Items link and status message. Record which macOS states you exercised.
