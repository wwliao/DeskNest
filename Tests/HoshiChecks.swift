import CoreGraphics
import Foundation

extension Checks {
    // Compare native pixels above the belly, including half-closed eyes.
    private static func sameEyes(_ original: CGImage, _ variant: CGImage, before bellyTop: Int) -> Bool {
        guard original.width == variant.width, original.height == variant.height, original.height >= bellyTop,
              original.bitsPerPixel == 32, variant.bitsPerPixel == 32,
              let reference = original.dataProvider?.data, let painted = variant.dataProvider?.data,
              let a = CFDataGetBytePtr(reference), let b = CFDataGetBytePtr(painted) else { return false }
        defer { withExtendedLifetime((reference, painted)) {} }
        for y in 0..<bellyTop {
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

    private static func rumpY(_ cell: Cell) -> Int {
        let rows = [0: [310,311,313,312,310,310], 3: [310,310,310,310],
                    4: [311,279,250,278,311], 8: [309,307,308]]
        return cell == .neutral ? 310 : (rows[cell.row]?[cell.col] ?? 310)
    }

    // The two flycatchers share tapered belly feathers above different tails.
    // Compare the cream side of the stroke, allowing for antialiasing and tint.
    private static func checkFeatherTips(_ cell: Cell, _ reference: CGImage, _ image: CGImage) {
        let top = rumpY(cell)
        func cream(_ frame: CGImage) -> [Bool] {
            let pixels = frame.dataProvider!.data! as Data
            var mask = [Bool]()
            for y in (top-8)...(top+10) {
                for x in 118..<218 {
                    let i = y * frame.bytesPerRow + x * 4
                    mask.append(pixels[i] > 130 && pixels[i+1] > 120 && pixels[i+3] > 190)
                }
            }
            return mask
        }
        let differences = zip(cream(reference), cream(image)).filter { $0 != $1 }.count
        check(differences <= 20, "belly feather contours in \(cell) differ by \(differences) pixels")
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
        let top = rumpY(cell)
        for reverse in [false,true] {
            for dy in 4...16 {
                let edge = min(136, 124 + dy)
                for x in 120..<edge where !clear(x, top + dy, reverse) { return false }
            }
        }
        return true
    }

    // Check the native body before the long tail can hide gaps in the ink.
    private static func checkBellyOutline(_ image: CGImage, _ cell: Cell, from bellyTop: Int) {
        let pixels = image.dataProvider!.data! as Data
        let row = image.bytesPerRow
        var gaps = 0, highlights = 0
        for y in bellyTop..<330 {
            for x in 80..<256 {
                let i = y * row + x * 4
                guard pixels[i+3] >= 128, pixels[i] > 100, pixels[i+1] > 85 else { continue }
                let alpha = i + 3
                if pixels[alpha-4] < 128 || pixels[alpha+4] < 128 ||
                    pixels[alpha-row] < 128 || pixels[alpha+row] < 128 {
                    gaps += 1
                }
                // The cream feathers had a near-white fringe just inside the outline.
                if pixels[i+1] > 245 && pixels[i+2] > 220 { highlights += 1 }
            }
        }
        check(gaps == 0, "continuous belly outline in \(cell), \(gaps) exposed pixels")
        check(highlights == 0, "no white belly fringe in \(cell), \(highlights) bright pixels")
    }

    // On the downstroke the second primary meets the first just above the tail.
    // Check both the join and the underside in native right-facing coordinates.
    private static func checkRunningWing(_ cell: Cell, _ image: CGImage) {
        let pixels = image.dataProvider!.data! as Data
        let join = cell.col == 2 ? 275 : 273
        func hasInk(_ x: Int, _ y: Int) -> Bool {
            let column = cell.row == 2 ? image.width - 1 - x : x
            let i = y * image.bytesPerRow + column * 4
            return pixels[i+3] >= 230 && pixels[i] < 80 && pixels[i+1] < 40
        }
        check((85...88).allSatisfy { hasInk($0, join) },
              "connected flight feathers in \(cell)")
        check((86...100).allSatisfy { hasInk($0, join + 15) },
              "continuous lower wing outline in \(cell)")
    }

    private static func checkHoshiLanding(_ book: SpriteBook) {
        let screen = CGRect(x: 0, y: 0, width: 1200, height: 800)
        let target = CGPoint(x: 600, y: 300)
        for size in PetSize.allCases {
            for side in [-1, 1] {
                let nest = Nest(preferences: nil, pets: [.hoshi], screens: [screen], now: 0)
                nest.select(.hoshi, now: 0)
                nest.resize(size, now: 0)
                nest.moveNest(to: target, cursor: target, now: 0, released: true)
                let perch = nest.model!.center
                let start = CGPoint(x: perch.x + CGFloat(side) * 290, y: perch.y)
                nest.drag(to: start, cursor: start, now: 0)
                nest.returnToNest(now: 0)
                var widths = [CGFloat]()
                for tick in 0...60 {
                    nest.tick(now: Double(tick) / 30, cursor: target)
                    let bird = nest.model!
                    let tail = book[bird.cell].tail
                    if nest.atHome {
                        check(bird.center == perch && tail == nil, "land with the tail hidden")
                        break
                    }
                    if let tail {
                        check((tail.placement.midX < 96) == (side < 0), "tail stays behind Hoshi throughout the return")
                    }
                    let width = tail?.placement.width ?? 0
                    if widths.last != width { widths.append(width) }
                }
                check(nest.atHome && widths.count == 4 && widths.last == 0 &&
                      zip(widths, widths.dropFirst()).allSatisfy { $0 > $1 },
                      "tail folds progressively from the last stride to touchdown")
            }
        }
    }

    static func checkHoshi(_ book: SpriteBook, root: URL) throws {
        checkHoshiLanding(book)
        let tsuki = try Pet.tsuki.load(from: root)
        let rest = book[.neutral]
        func footprint(_ pose: SpriteBook.Sprite) -> (top: Int, floor: Int, area: Int) {
            let solid = pose.mask.indices.filter { pose.mask[$0] >= 128 }
            return (solid.first! / 192, solid.last! / 192, solid.count)
        }

        let a = footprint(tsuki[.neutral]), b = footprint(rest)
        check(a.floor == b.floor && a.top == b.top, "Hoshi and Tsuki share a floor and crest height")
        for (cell, pose) in book.frames {
            let base = tsuki[cell]
            if cell.row == Cell.frontRunRow {
                check(pose.tail == nil && footprint(base).floor == footprint(pose).floor,
                      "front strides match without long tail feathers")
                check(sameEyes(base.picture, pose.picture, before: 240), "matching eyes in front strides")
                continue
            }
            // Follow the jump lift so the belly and eye checks never overlap.
            let bellyTop = cell.row == 4 ? [250, 218, 186, 218, 250][cell.col] : 250
            checkBellyOutline(pose.picture, cell, from: bellyTop)
            check(cleanRump(cell, pose.picture), "clear contour around feet and rump \(cell)")
            check(!cleanRump(cell, base.picture), "reject a short tail in \(cell)")
            let first = footprint(base), second = footprint(pose)
            check(first.top == second.top && first.floor == second.floor, "height and lift \(cell)")
            // The two short feathers count toward Tsuki's area. Only the
            // rump may differ when comparing either bird without that tail.
            let running = cell.row == 1 || cell.row == 2
            if running && [2, 4, 6].contains(cell.col) { checkRunningWing(cell, pose.picture) }
            if !running { checkFeatherTips(cell, base.picture, pose.picture) }
            let limit = running ? 152 : (cell.row == 4 ? [175, 157, 141, 157, 175][cell.col] : 173)
            let head = 0..<(192 * limit)
            check(head.allSatisfy { (base.mask[$0] >= 128) == (pose.mask[$0] >= 128) }, "head and torso stay aligned \(cell)")
            let feet = ((second.floor - 6) * 192)..<pose.mask.count
            check(feet.allSatisfy { (base.mask[$0] >= 128) == (pose.mask[$0] >= 128) }, "feet match Tsuki \(cell)")
            let tipX = running ? (cell.row == 1 ? 46 : 145) : 76
            let tipY = running ? 167 : (cell.row == 4 ? [184, 166, 148, 165, 183][cell.col] : 183)
            let tip = tipY * 192 + tipX
            check(pose.mask[tip] < 40, "no short feather at the rump \(cell)")
            check(first.area > second.area, "short feathers removed \(cell)")
            check(sameEyes(base.picture, pose.picture, before: bellyTop),
                  "Hoshi keeps the same pupils and catchlights \(cell)")
        }
        check(book.frames.count == 59, "only desktop poses and neutral")
        for (cell, pose) in book.frames where [0, 3, 8].contains(cell.row) {
            check(pose.tail == nil, "front-facing gestures keep the tail tucked in \(cell)")
        }
        check(book.sway.count == 2 * Cell.swayRadius + 1, "Hoshi has a full Relax tail sweep")
        for (index, sprite) in book.sway.enumerated() {
            check(sprite.picture === rest.picture && sprite.mask == rest.mask, "sway only moves the tail")
            if index == Cell.swayRadius {
                check(sprite.tail == nil, "tail passes behind the body")
            } else {
                check((sprite.tail!.placement.midX < 96) == (index < Cell.swayRadius), "sway direction")
            }
        }
        // Sweep from vertical to horizontal in all four quadrants.
        for vertical in [0, 8] {
            check(book[.gaze(vertical)].tail == nil, "vertical gaze tucks the feathers behind Hoshi")
            for step in [-1, 1] {
                var reach: CGFloat = 0
                for offset in 1...4 {
                    let heading = (vertical + step * offset + 16) % 16
                    let tail = book[.gaze(heading)].tail!
                    let frame = tail.placement
                    let looksRight = heading < 8
                    let rootX = looksRight ? frame.maxX : frame.minX
                    check(rootX == (looksRight ? 84 : 108) && frame.minY == 47,
                          "tail stays rooted opposite gaze \(heading)")
                    check(frame.width > reach, "tail extends toward profile \(heading)")
                    reach = frame.width
                }
            }
        }
        for col in 0..<8 {
            let right = book[Cell(1, col)], left = book[Cell(2, col)]
            check(right.tail!.placement.maxX < 96 && left.tail!.placement.minX > 96,
                  "feathers trail the running bird")
            check(abs(footprint(left).area - footprint(right).area) <= 15, "matched left and right stride")
        }
        // Measure actual feather pixels relative to the root. Moving the
        // entire layer with the body must not pass as a change in angle.
        let takeoff = book[Cell(4, 0, jumpTail: .follow)].tail!.placement
        let tips: [Int] = (0..<5).map { col in
            let tail = book[Cell(4, col, jumpTail: .follow)].tail!
            let frame = tail.placement
            let angle: CGFloat = [0, 14, 26, 12, 0][col]
            let inset = ceil(72 * sin(angle * .pi / 180))
            let lift = frame.minY + inset - takeoff.minY
            check(frame.maxX == takeoff.maxX &&
                  abs(lift - CGFloat(b.floor - footprint(book[Cell(4, col, jumpTail: .follow)]).floor)) <= 1,
                  "Follow hop tail root follows the rump")
            let image = tail.picture
            let data = image.dataProvider!.data! as Data
            let border = (0..<image.width * image.height).filter { pixel in
                let x = pixel % image.width, y = pixel / image.width
                return x == 0 || x == image.width - 1 || y == 0 || y == image.height - 1
            }
            check(border.allSatisfy { data[4 * $0 + 3] <= 40 }, "uncropped Follow hop tail")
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
            for pose in Array(book.frames.values) + book.sway + book.hops.values {
                guard let tail = pose.tail else { continue }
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
        print("PASS  Tsuki and Hoshi height", b.floor - b.top + 1, "floor", b.floor,
              "with matched eyes, body, feet and separate tail at all three sizes")
    }
}
