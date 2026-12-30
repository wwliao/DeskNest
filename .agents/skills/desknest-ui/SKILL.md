---
name: desknest-ui
description: Use for DeskNest menu commands, the pet picker, Settings, English and Traditional Chinese localization, click handling or Launch at Login.
---

# Change the interface

## Menu commands

Use [Menus.swift](../../../Sources/Menus.swift) to route shared commands through `buildMenu` and `performRequest`. For persistent pet changes, call `sync(save: true)` in [Desktop.swift](../../../Sources/Desktop.swift). Invoke the command from the menu bar and the bird's context menu when both are accessible. Reopen both and compare the checkmarks and enabled states.

Keep the label "Return to Nest" for the fixed destination. "Here" suggested that the user could choose a location.

## Windows and language

In [Views.swift](../../../Sources/Views.swift), keep `ViewState` visible to the properties that use it. Making the alias private broke the Command Line Tools build. Use `tr` in [Catalog.swift](../../../Sources/Catalog.swift) for both languages. Switch languages with a window open, then reopen the menus. Check labels, window titles and button widths in each language.

Switch pets while the current and incoming frames use the same neutral cell. [BirdView.show](../../../Sources/Sprites.swift) must check both the cell and the sprite book so the old image cannot linger after a switch.

## Pointer handling

Check `Desktop.render` against the current frame's hit mask and the press state in `BirdView`. Try a click on the body, a click through transparent pixels and a drag across the silhouette edge. The drag should continue until release. Enable Click Through and confirm the menu bar can turn it off again.

## Launch at Login

Read the current `SMAppService.mainApp.status` when Settings regains focus. For pending approval, verify the Login Items link and status message. Record which macOS states you exercised.
