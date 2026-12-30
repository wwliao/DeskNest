import CoreGraphics
import Foundation

extension Checks {
    // Compare native pixels above the tail, including half-closed eyes.
    private static func sameEyes(_ original: CGImage, _ variant: CGImage, above limit: Int) -> Bool {
        guard original.width == variant.width, original.height == variant.height, original.height >= 250,
              original.bitsPerPixel == 32, variant.bitsPerPixel == 32,
              let reference = original.dataProvider?.data, let painted = variant.dataProvider?.data,
              let a = CFDataGetBytePtr(reference), let b = CFDataGetBytePtr(painted) else { return false }
        defer { withExtendedLifetime((reference, painted)) {} }
        for y in 0..<min(250, Int(CGFloat(limit) * SpriteBook.density)) {
            for x in 0..<original.width {
                let i = y * original.bytesPerRow + x * 4
                if a[i+3] < 245 { continue }
                let r = Int(a[i]), g = Int(a[i+1]), blue = Int(a[i+2])
                // The two palettes tint both feathers and eye rings differently.
                // Compare the black cores and white catchlights in both directions.
                let j = y * variant.bytesPerRow + x * 4
                let rgb = (Int(b[j]), Int(b[j+1]), Int(b[j+2]))
                if max(r,g,blue) <= 8 || max(rgb.0,rgb.1,rgb.2) <= 8 ||
                    min(r,g,blue) >= 248 || min(rgb.0,rgb.1,rgb.2) >= 248 {
                    if a[i] != b[j] || a[i+1] != b[j+1] || a[i+2] != b[j+2] { return false }
                }
            }
        }
        return true
    }

    // Scan the entire area outside the redrawn belly and rear ankle on both sides.
    // A single tip sample misses a thin wedge along the original short feather.
    static func cleanRump(_ cell: Cell, _ image: CGImage) -> Bool {
        let pixels = image.dataProvider!.data! as Data
        func clear(_ x: Int, _ y: Int, _ reversed: Bool) -> Bool {
            let column = reversed ? image.width - 1 - x : x
            return pixels[y * image.bytesPerRow + 4 * column + 3] <= 12
        }
        if cell.row == 1 || cell.row == 2 {
            for y in 280...310 {
                let edge: Int
                if cell.col % 2 == 1 { edge = y >= 300 ? 104 : 99 }
                else if y >= 299 { edge = 93 }
                else if y >= 294 { edge = 90 }
                else { edge = cell.col == 0 ? 87 : 75 }
                for x in 32..<edge where !clear(x, y, cell.row == 2) { return false }
            }
            return true
        }
        let rows = [0: [310,311,313,312,310,310], 3: [310,310,310,310],
                    4: [311,279,250,278,311], 8: [309,307,308]]
        let top = cell == .neutral ? 310 : (rows[cell.row]?[cell.col] ?? 310)
        for reverse in [false,true] {
            for dy in 4...16 {
                let edge = min(136, 124 + dy)
                for x in 120..<edge where !clear(x, top + dy, reverse) { return false }
            }
        }
        return true
    }

    static func checkHoshi(_ book: SpriteBook, root: URL) throws {
        let sanko = try Pet.sanko.load(from: root)
        let rest = book[.neutral]
        func footprint(_ pose: SpriteBook.Sprite) -> (top: Int, floor: Int, area: Int) {
            let solid = pose.mask.indices.filter { pose.mask[$0] >= 128 }
            return (solid.first! / 192, solid.last! / 192, solid.count)
        }

        let a = footprint(sanko[.neutral]), b = footprint(rest)
        check(a.floor == b.floor && a.top == b.top, "Hoshi and Sanko share a floor and crest height")
        for (cell, pose) in book.frames {
            let base = sanko[cell]
            check(cleanRump(cell, pose.picture), "clear contour around feet and rump \(cell)")
            check(!cleanRump(cell, base.picture), "reject a short tail in \(cell)")
            let first = footprint(base), second = footprint(pose)
            check(first.top == second.top && first.floor == second.floor, "height and lift \(cell)")
            // The two short feathers count toward Sanko's area. Only the
            // rump may differ when comparing either bird without that tail.
            let running = cell.row == 1 || cell.row == 2
            let limit = running ? 152 : (cell.row == 4 ? [175, 157, 141, 157, 175][cell.col] : 173)
            let head = 0..<(192 * limit)
            check(head.allSatisfy { (base.mask[$0] >= 128) == (pose.mask[$0] >= 128) }, "head and torso stay aligned \(cell)")
            let feet = ((second.floor - 6) * 192)..<pose.mask.count
            check(feet.allSatisfy { (base.mask[$0] >= 128) == (pose.mask[$0] >= 128) }, "feet match Sanko \(cell)")
            let tipX = running ? (cell.row == 1 ? 46 : 145) : 76
            let tipY = running ? 167 : (cell.row == 4 ? [184, 166, 148, 165, 183][cell.col] : 183)
            let tip = tipY * 192 + tipX
            check(pose.mask[tip] < 40, "no short feather at the rump \(cell)")
            check(first.area > second.area, "short feathers removed \(cell)")
            check(sameEyes(base.picture, pose.picture, above: limit),
                  "Hoshi keeps the same pupils and catchlights \(cell)")
        }
        check(book.frames.count == 51, "only desktop poses and neutral")
        for heading in 0..<16 {
            let pose = book[.gaze(heading)]
            check(pose.tail?.placement == rest.tail?.placement, "watching the pointer keeps the tail still")
        }
        for col in 0..<8 {
            let right = book[Cell(1, col)], left = book[Cell(2, col)]
            check(right.tail!.placement.maxX < 96 && left.tail!.placement.minX > 96,
                  "feathers trail the running bird")
            check(abs(footprint(left).area - footprint(right).area) <= 15, "matched left and right stride")
        }
        // Measure actual feather pixels relative to the root. Moving the
        // entire layer with the body must not pass as a change in angle.
        let tips: [Int] = (0..<5).map { col in
            let tail = book[Cell(4, col)].tail!
            let frame = tail.placement
            let angle: CGFloat = [0, 14, 26, 12, 0][col]
            let inset = ceil(72 * sin(angle * .pi / 180))
            let lift = frame.minY + inset - rest.tail!.placement.minY
            check(frame.maxX == rest.tail!.placement.maxX &&
                  abs(lift - CGFloat(b.floor - footprint(book[Cell(4, col)]).floor)) <= 1,
                  "jump tail root follows the rump")
            let image = tail.picture
            let data = image.dataProvider!.data! as Data
            let border = (0..<image.width * image.height).filter { pixel in
                let x = pixel % image.width, y = pixel / image.width
                return x == 0 || x == image.width - 1 || y == 0 || y == image.height - 1
            }
            check(border.allSatisfy { data[4 * $0 + 3] <= 40 }, "uncropped jump tail")
            let tip = (0..<Int(frame.height)).last { y in
                let p = CGPoint(x: frame.minX + frame.width * 0.1, y: frame.minY + CGFloat(y))
                return tail.contains(p, in: frame)
            }!
            return tip - Int(inset)
        }
        check(tips[0] == tips[4] && tips[1] < tips[0] && tips[2] < tips[1] &&
              tips[2] < tips[3] && tips[3] < tips[4] && (35...66).contains(tips[0] - tips[2]),
              "long tail dips at the apex and recovers before landing")
        for option in PetSize.allCases {
            let size = option.dimensions
            let screen = CGRect(x: -1440, y: -240, width: 1440, height: 900)
            for pose in book.frames.values {
                guard let tail = pose.tail else { fatalError("Missing Hoshi tail") }
                for x in [screen.minX, screen.midX, screen.maxX - size.width] {
                    let body = CGRect(origin: CGPoint(x: x, y: screen.minY), size: size)
                    let panel = pose.panelFrame(for: body)
                    let feathers = tail.frame(in: body, screen: screen)
                    check(panel.midX == body.midX && panel.height == body.height, "drag center and height")
                    check(panel.contains(feathers) && screen.contains(feathers) && feathers.intersects(body),
                          "tail stays connected inside the panel and display")
                    check(CGFloat(tail.picture.width) >= feathers.width * 2 &&
                          CGFloat(tail.picture.height) >= feathers.height * 2, "Retina tail")
                    let left = feathers.midX < body.midX
                    let dx = left ? 0.10 : 0.90
                    let tipX = feathers.minX + feathers.width * dx
                    let hit = (45...95).contains { percent in
                        let y = feathers.minY + feathers.height * CGFloat(percent) / 100
                        return tail.contains(CGPoint(x: tipX, y: y), in: feathers)
                    }
                    check(hit, "visible feathers accept clicks on either side")
                    check(!tail.contains(CGPoint(x: tipX, y: feathers.minY), in: feathers),
                          "transparent tail pixels pass clicks through")
                }
            }
        }
        print("PASS  Sanko and Hoshi height", b.floor - b.top + 1, "floor", b.floor,
              "with matched eyes, body, feet and separate tail at all three sizes")
    }
}
