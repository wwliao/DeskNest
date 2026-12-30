---
name: desknest-nest-art
description: Use for DeskNest nest illustration, perch and rim alignment, missing nest layers, or damaged Finder icons at small sizes.
---

# Draw the nest and check app icons

## Nest and perch

For a redraw, use `illustrate-science` when available. Match the birds' dark contours and rounded shapes. Keep the woven straw and leaves readable at desktop size. Edit [NestDrawing.swift](../../../Tools/NestDrawing.swift) and share the rim and seat landmarks through [NestGeometry.swift](../../../Sources/NestGeometry.swift). Its transform flips the top-left artwork coordinates into AppKit coordinates. Trace `Home.perch` through that transform if the feet float.

Follow the [preview workflow](../desknest-verify/SKILL.md#visual-changes). Check each pet in every size. Feet should sit behind the front rim with the breast visible. Drag the rim and check that both layers stay aligned with the perched bird. Drag the bird away, move the empty nest and choose Return to Nest. The full nest should remain intact when empty. Show the extra foreground rim only while the visible bird is perched in a visible nest. Transparent pixels should pass clicks through. With Click Through enabled, both layers must pass all clicks through.

## Finder icons

Use the high-resolution [icon sources](../../../Tools/Art) when changing the Finder artwork. Check the perched pose and menu faces against the approved colors. A large Finder icon once looked correct while list view showed colored noise. Keep the simplified small drawing and ImageIO encoding in [Tools/main.swift](../../../Tools/main.swift). Preserve the scale-specific DPI so a 16 pt Retina image stays distinct from a 32 pt standard image.

After building, decode the actual bundle into a fresh directory.

```sh
review=$(mktemp -d)
iconutil -c iconset build/DeskNest.app/Contents/Resources/DeskNest.icns -o "$review/DeskNest.iconset"
ls "$review/DeskNest.iconset"
```

Compare all ten decoded entries with `build/DeskNest.iconset`. Match the dimensions and alpha masks and compare the visible colors pixel by pixel. Inspect the 16 and 32 pt entries at both scales for noise, damaged transparency and missing faces. Check Finder list and icon views separately. Record any view you could not inspect.
