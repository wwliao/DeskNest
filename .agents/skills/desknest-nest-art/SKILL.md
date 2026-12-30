---
name: desknest-nest-art
description: DeskNest nest illustration, perch alignment, rim layers, Finder icons and GitHub social preview.
---

# Draw the nest and check app icons

## Nest and perch

For a redraw, use `illustrate-science` when available. Match the birds' dark contours and rounded shapes. Keep the woven straw and leaves readable at desktop size. Edit [NestDrawing.swift](../../../Tools/NestDrawing.swift) and share the rim and seat landmarks through [NestGeometry.swift](../../../Sources/NestGeometry.swift). Its transform flips the top-left artwork coordinates into AppKit coordinates. Trace `Home.perch` through that transform if the feet float.

Follow the [preview workflow](../desknest-verify/SKILL.md#visual-changes). Check each pet in every size. Feet should sit behind the front rim with the breast visible. Drag the rim and check that both layers stay aligned with the perched bird. Drag the bird away, move the empty nest and choose Return to Nest. The full nest should remain intact when empty. Show the extra foreground rim only while the visible bird is perched in a visible nest. Check both layers with [pointer handling](../desknest-ui/SKILL.md#pointer-handling).

## Finder icons

Use the high-resolution [icon sources](../../../Tools/Art) when changing the Finder artwork. Check the perched pose and menu faces against the approved colors. Keep the simplified small drawing and ImageIO encoding in [Tools/main.swift](../../../Tools/main.swift). Preserve the scale-specific DPI so a 16 pt Retina image stays distinct from a 32 pt standard image.

After building, decode the actual bundle into a fresh directory.

```sh
review=$(mktemp -d)
iconutil -c iconset build/DeskNest.app/Contents/Resources/DeskNest.icns -o "$review/DeskNest.iconset"
ls "$review/DeskNest.iconset"
```

Compare all ten decoded entries with `build/DeskNest.iconset`. Match the dimensions and alpha masks and compare the visible colors pixel by pixel. Inspect the 16 and 32 pt entries at both scales for noise, damaged transparency and missing faces. Check Finder list and icon views separately. Record any view you could not inspect.

## GitHub social preview

Compare the [README banner](../../../docs/images/DeskNest-Social-Preview.png) with the desktop nest at the same scale. Use the full `Home.png` and `HomeFront.png` from `build/DeskNest.app/Contents/Resources/` as references. Match the left leaves, woven rim and branch against the [shared landmarks](../../../Sources/NestGeometry.swift). Check that the rim covers Hoshi’s feet and both long feathers fit.

Review the 1280 × 640 PNG at full size and as a thumbnail. Keep the title and bird readable. Report the local file and GitHub upload status separately. Follow the [owner approval rule](../../../AGENTS.md#git-workflow-and-commit-messages) before changing repository settings.
