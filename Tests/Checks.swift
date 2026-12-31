import Foundation
import CoreGraphics

extension SpriteBook {
    var bodyFrames: [Cell: Sprite] { frames.filter { $0.key.body == $0.key } }
}

@main
struct Checks {
    static var checks = 0
    static func check(_ condition: Bool, _ label: String) {
        checks += 1
        if !condition { fatalError("FAILED: " + label) }
    }
    // Sample the crest above the eye rings. The 95th percentile catches
    // bright streaks without treating a few antialiased pixels as a flash.
    private static func crestBrightness(_ sprite: SpriteBook.Sprite) -> Int {
        let top = sprite.mask.firstIndex(where: { $0 >= 128 })! / 192
        let canvas = SpriteBook.context(width: 192, height: 208)!
        canvas.draw(sprite.picture, in: CGRect(x: 0, y: 0, width: 192, height: 208))
        let bytes = canvas.data!.assumingMemoryBound(to: UInt8.self)
        var levels = [Int]()
        withExtendedLifetime(canvas) {
            for i in (top * 192)..<((top + 16) * 192) where bytes[4 * i + 3] >= 245 {
                let red = Int(bytes[4 * i]), green = Int(bytes[4 * i + 1]), blue = Int(bytes[4 * i + 2])
                levels.append((red * 3 + green * 6 + blue) / 10)
            }
        }
        return levels.sorted()[levels.count * 95 / 100]
    }

    private static func checkRelax(kind: Pet, book: SpriteBook, center: CGPoint, size: CGSize, screens: [CGRect]) {
        var bird = Behavior(pet: kind, mode: .relax, center: center, size: size, now: 0, random: TestRandom())
        var still = bird
        var frames = [Cell]()
        for step in 0...9000 {
            let now = Double(step) / 30
            bird.tick(now: now, cursor: step % 2 == 0 ? .zero : center, screens: screens)
            still.tick(now: now, cursor: center, screens: screens)
            check(bird.cell == still.cell && bird.center == center, "Relax ignores cursor movements")
            check(book.frames[bird.cell] != nil, "Relax frame exists")
            frames.append(bird.cell)
        }
        // Inspect what would actually appear on screen at the app's 30 Hz.
        let blinks = frames.indices.dropFirst().filter { frames[$0] == Cell(0, 2) && frames[$0-1] != frames[$0] }
        var doubles = 0, gaps = Set<Int>()
        for (a, b) in zip(blinks, blinks.dropFirst()) {
            if b - a < 30 {
                check((10...18).contains(b-a) && frames[a..<b].contains(Cell(0, 4)), "eyes reopen between blinks")
                doubles += 1
            } else {
                check(b-a >= 60, "no unexpected blink bursts")
                gaps.insert(b-a)
            }
        }
        check(gaps.count > 10 && doubles > 0 && doubles * 2 < blinks.count, "occasional double blinks")
        func distinctPoses(_ cells: ArraySlice<Cell>) -> [Cell] {
            cells.reduce(into: [Cell]()) { if $0.last != $1 { $0.append($1) } }
        }
        var holds = Set<Int>(), tilts = [Int](), waves = [Int]()
        var sways = [Int]()
        var crossings = 0, groundLooks = 0, groundScans = 0
        var directions = Set<Cell>(), focuses = 0, scans = 0, longLooks = 0
        for segment in frames.split(whereSeparator: { $0.row == 0 }) where segment.endIndex < frames.endIndex {
            if segment.first?.row == Cell.dozeRow {
                check(segment.allSatisfy { $0.row == Cell.dozeRow }, "sleep finishes before any waking gesture")
                continue
            }
            if segment.first?.row == Cell.swayRow {
                let reach = segment.map { $0.col - Cell.swayRadius }
                check(segment.allSatisfy { $0.row == Cell.swayRow } && (83...85).contains(segment.count),
                      "one slow tail sweep without interrupting other gestures")
                check(reach.first == 0 && reach.min() == -Cell.swayRadius && reach.max() == Cell.swayRadius &&
                      zip(reach, reach.dropFirst()).allSatisfy { abs($0 - $1) <= 1 }, "smooth sway on both sides")
                let pause = frames[segment.endIndex...].prefix(45)
                check(!pause.contains { (9...10).contains($0.row) }, "stay facing forward after a tail sweep")
                sways.append(segment.startIndex)
                continue
            }
            if segment.first?.row == 4 {
                check(distinctPoses(segment) == [0, 1, 3, 4].map { Cell(4, $0) }, "low hop skips the high apex")
                check(segment.startIndex >= 180 * 30 && (12...15).contains(segment.count)
                      && frames[segment.startIndex-1] == .neutral && frames[segment.endIndex] == .neutral,
                      "rare Relax hop takes off and lands facing forward")
                continue
            }
            if segment.first?.row == 3 {
                let expected = [0, 1, 2, 1, 2, 1, 3].map { Cell(3, $0) }
                check(distinctPoses(segment) == expected, "two sweeps in a complete wave")
                check(segment.startIndex > 0 && frames[segment.startIndex-1] == .neutral &&
                      frames[segment.endIndex] == .neutral, "neutral on both sides of a wave")
                check((26...40).contains(segment.count), "brief wave at 30 Hz")
                waves.append(segment.startIndex)
                continue
            }
            let look = segment.filter { $0.row >= 9 }
            if look.isEmpty {
                let motion = kind.motion
                let pause = Double(segment.count) / 30 - motion.leadTime - motion.trailTime
                check(pause >= motion.minPause - 1.0 / 30 && pause <= motion.maxPause + 1.0 / 30,
                      "configured tilt duration")
                check(segment.first == Cell(8, motion.lead) && segment.last == Cell(8, motion.trail) &&
                      segment.contains { motion.peaks.contains($0.col) } &&
                      segment.allSatisfy { $0.row == 8 }, "configured tilt sequence")
                if pickerOrder.contains(kind.id) {
                    let held = segment.filter { motion.peaks.contains($0.col) }.count
                    check((36...66).contains(held), "hold the tilted pose for 1.2–2.2 seconds, got \(held) ticks")
                }
                let pauseFrames = frames[..<segment.startIndex].reversed().prefix { $0 == .neutral }.count
                let end = segment.startIndex - pauseFrames
                check((9...18).contains(pauseFrames) && end > 0 && (9...10).contains(frames[end - 1].row), "tilt after looking around and pausing at center")
                tilts.append(segment.startIndex)
            } else {
                check(segment.startIndex > 0 && frames[segment.startIndex - 1] == .neutral
                      && segment.first == look.first, "turn directly from neutral without a preliminary tilt")
                check(look.prefix(while: { $0 == look.first }).count >= 12,
                      "hold the first focus without flashing a neighboring heading")
                check(segment.count == look.count && frames[segment.endIndex] == .neutral,
                      "return directly to neutral without a tilt frame")
                check(look.reversed().prefix(while: { $0 == look.last }).count >= 12,
                      "return from the last focus without a passing glance")
                let headings = distinctPoses(look[...]).map { ($0.row - 9) * 8 + $0.col }
                if headings == [8] && look.count >= 90 { groundLooks += 1 }
                if headings == [7, 8] || headings == [9, 8] ||
                    headings == [7, 8, 9] || headings == [9, 8, 7] {
                    check(headings.allSatisfy { h in look.filter { $0 == .gaze(h) }.count >= 27 },
                          "track a crawl more slowly than a flight")
                    groundScans += 1
                }
                let steps = zip(headings, headings.dropFirst()).map { ($1 - $0 + 16) % 16 }
                check(steps.allSatisfy { $0 == 1 || $0 == 15 }, "move through neighboring gaze sectors")
                let reversals = zip(steps, steps.dropFirst()).filter { $0 != $1 }
                check(reversals.count <= 1, "track one flight path without zigzagging")
                var stops = 0, run = 0
                var watchedLeft = false, watchedRight = false
                for i in look.indices {
                    run += 1
                    if i + 1 < look.count && look[i] == look[i + 1] { continue }
                    if run >= 8 {
                        check((12...60).contains(run) || (90...150).contains(run), "brief look or sustained attention")
                        if run >= 90 { longLooks += 1 }
                        if look[i].col != 0 {
                            if look[i].row == 9 { watchedRight = true } else { watchedLeft = true }
                        }
                        stops += 1
                        holds.insert(run)
                        directions.insert(look[i])
                    } else {
                        check(run >= 4, "give each intermediate heading time to register at 30 Hz")
                    }
                    run = 0
                }
                check((1...4).contains(stops), "watch up to four points before returning")
                if watchedLeft && watchedRight {
                    check(headings.contains(0) || headings.contains(8), "keep moving through the vertical heading")
                    crossings += 1
                }
                focuses += stops
                if stops > 1 { scans += 1 }
            }
        }
        check(groundLooks > 0 && groundScans > 0, "both stare and follow movement on the ground")
        check(crossings > 0 && crossings < scans, "mix continuous changes of side with shorter scans")
        check(longLooks > 0 && longLooks * 3 < focuses, "occasionally watch one spot for several seconds")
        check(focuses >= 40 && scans >= 8 && directions.count >= 10,
              "frequent varied looks: \(focuses) stops, \(scans) scans, \(directions.count) directions")
        check(kind.tail?.hasSway == true ? (13...22).contains(sways.count) : sways.isEmpty,
              "frequent forward-facing sweeps only for pets with a sway strip")
        check(holds.count > 5 && (3...5).contains(tilts.count), "variable glances and occasional tilts")
        check(tilts[0] >= 21 * 30 && zip(tilts, tilts.dropFirst()).allSatisfy { $1 - $0 >= 40 * 30 }, "space out complete head tilts")
        let intervals = zip(waves, waves.dropFirst()).map { $1 - $0 }
        check((1...2).contains(waves.count), "one or two waves in the seeded five-minute replay")
        check(focuses > tilts.count && tilts.count > waves.count, "looks outnumber tilts and tilts outnumber waves")
        check(waves[0] >= 50 * 30, "settle before the first wave")
        check(intervals.allSatisfy { $0 >= 100 * 30 }, "no back-to-back waves")
        bird.tick(now: 360, cursor: .zero, screens: screens)
        check(bird.cell == .neutral, "resume after pause without replaying actions")
        bird.setMode(.observe, now: 361)
        bird.tick(now: 361.1, cursor: .zero, screens: screens)
        check(bird.isLooking, "Observe tracks the pointer again")
        bird.setMode(.relax, now: 362)
        bird.tick(now: 362.5, cursor: .zero, screens: screens)
        check(bird.cell == .neutral, "fresh Relax timing after switching modes")
        print("PASS  Relax, 5 minutes,", blinks.count, "eye closures,", doubles, "pairs,", sways.count, "sways,", tilts.count, "tilts,", waves.count, "waves,", focuses, "looks,", scans, "scans,", crossings, "crossings,", groundLooks, "ground looks,", groundScans, "ground scans,", longLooks, "long looks")
    }

    private static func checkRelaxHops(kind: Pet, center: CGPoint, size: CGSize, screens: [CGRect]) {
        for mode in [Mode.relax, .observe, .follow] {
            var bird = Behavior(pet: kind, mode: mode, center: center, size: size, now: 0, random: TestRandom())
            var hops = [Int](), waves = [Int]()
            var last = Cell.neutral
            var lastSleep = -Double.infinity
            for tick in 0...(720 * 30) {
                let now = Double(tick) / 30
                bird.tick(now: now, cursor: center, screens: screens, inNest: mode == .relax)
                if bird.cell.row == Cell.dozeRow { lastSleep = now }
                if bird.cell.row == 3 && last.row != 3 { waves.append(tick) }
                if bird.cell == Cell(4, 1) && last != bird.cell {
                    check(bird.isJumping && bird.activeMode == .relax && bird.center == center,
                          "autonomous hop stays in Relax at the original position")
                    check(now - lastSleep >= 8, "allow time to wake before hopping")
                    hops.append(tick)
                    var returning = bird
                    returning.runHome(to: CGPoint(x: center.x - 160, y: center.y), now: now)
                    check(returning.isReturning && !returning.isJumping, "return takes priority over an idle hop")
                    var moved = bird
                    moved.tick(now: now + 1.0 / 30, cursor: CGPoint(x: center.x + 80, y: center.y), screens: screens)
                    check(mode == .relax ? moved.isJumping : moved.activeMode == mode && moved.isLooking,
                          "only Auto Relax interrupts a hop on pointer movement")
                }
                last = bird.cell
            }
            let intervals = zip(waves, waves.dropFirst()).map { $1 - $0 }
            check(Set(intervals).count > 1 && intervals.allSatisfy { $0 >= 100 * 30 },
                  "waves vary in spacing and stay at least 100 seconds apart")
            check((2...4).contains(hops.count) && hops[0] >= 180 * 30
                  && zip(hops, hops.dropFirst()).allSatisfy { $1 - $0 >= 180 * 30 },
                  "only a few autonomous hops in twelve minutes")
        }
    }

    private static func checkAutoRelax(kind: Pet, center: CGPoint, size: CGSize, screens: [CGRect]) {
        let near = CGPoint(x: center.x + 70, y: center.y)
        let far = CGPoint(x: center.x - 480, y: center.y)
        for selected in [Mode.observe, .follow] {
            var pet = Behavior(pet: kind, mode: selected, center: center, size: size, now: 0, random: TestRandom())
            pet.tick(now: 0, cursor: center, screens: screens)
            pet.tick(now: 5, cursor: near, screens: screens)
            pet.tick(now: 10.49, cursor: near, screens: screens)
            check(pet.activeMode == selected, "moving the pointer restarts the idle countdown")

            // Automatic and manual Relax share the same sequence until the pointer moves.
            var manual = Behavior(pet: kind, mode: .relax, center: center, size: size, now: 10.5, random: TestRandom())
            var checkedWave = false, checkedSway = false
            // Allow for a nap or a long look before the first wave.
            let duration = 120
            for frame in 0...(duration * 30) {
                let now = 10.5 + Double(frame) / 30
                pet.tick(now: now, cursor: near, screens: screens)
                manual.tick(now: now, cursor: far, screens: screens)
                check(pet.mode == selected && pet.activeMode == .relax, "temporary Relax after 5.5 seconds")
                check(pet.cell == manual.cell && pet.center == center, "same motion as manual Relax")
                if !checkedSway && pet.cell.row == Cell.swayRow && pet.cell.col == 0 {
                    var waking = pet
                    let eyes = CGPoint(x: center.x, y: center.y + kind.eyeOffset * size.height / 208)
                    waking.tick(now: now + 1.0/30, cursor: eyes, screens: screens)
                    check(waking.activeMode == selected && waking.cell == .neutral,
                          "pointer at the eyes immediately tucks a swaying tail")
                    checkedSway = true
                }
                if !checkedWave && pet.cell == Cell(3, 2) {
                    var waking = pet
                    waking.tick(now: now + 1.0/30, cursor: CGPoint(x: near.x + 1, y: near.y), screens: screens)
                    check(waking.activeMode == selected && waking.isLooking, "pointer movement interrupts an Auto Relax wave")
                    checkedWave = true
                }
            }
            check(checkedWave, "Auto Relax reaches a wave")
            check(checkedSway == (kind.tail?.hasSway == true), "Auto Relax uses the optional sway")

            let wake = 11 + Double(duration)
            pet.tick(now: wake, cursor: far, screens: screens)
            check(pet.activeMode == selected, "wake on first pointer change")
            check(selected == .follow ? pet.isTraveling : pet.isLooking, "immediate response in selected mode")
            pet.tick(now: wake + 0.25, cursor: far, screens: screens)
            check(selected == .follow ? pet.center.x < center.x : pet.center == center, "resume the chosen behavior")
            pet.tick(now: wake + 5.5, cursor: far, screens: screens)
            check(pet.activeMode == .relax && !pet.isTraveling, "second idle period cancels any unfinished trip")
            pet.tick(now: wake + 5.6, cursor: CGPoint(x: far.x + 1, y: far.y), screens: screens)
            check(pet.activeMode == selected, "even one point of movement wakes the bird")
            pet.tick(now: wake + 11.2, cursor: CGPoint(x: far.x + 1, y: far.y), screens: screens)
            pet.setMode(.relax, now: wake + 12)
            pet.tick(now: wake + 13, cursor: center, screens: screens)
            pet.tick(now: wake + 14, cursor: far, screens: screens)
            check(pet.mode == .relax && pet.activeMode == .relax && !pet.isTraveling, "manual Relax stays selected")
        }
        print("PASS  Automatic Relax, same-tick wake, repeated idle periods and manual override")
    }

    // Follow the toes through the full jump and the crossing legs of a side stride.
    private static func checkFootColor(_ sprite: SpriteBook.Sprite, pet: Pet, cell: Cell) {
        let image = sprite.picture
        let pixels = image.dataProvider!.data! as Data
        let floor = sprite.mask.lastIndex { $0 >= 128 }! / 192
        let bottom = min(image.height, (floor + 1) * image.height / 208 + 1)
        var fill = Set<Int>()
        for y in (bottom - 52)..<bottom {
            for x in 0..<image.width {
                let i = y * image.bytesPerRow + 4 * x
                // SpriteBook decodes to premultiplied RGBA, including slightly translucent fills.
                let alpha = Int(pixels[i+3])
                guard alpha >= 240 else { continue }
                func matches(_ channel: Int, _ value: Int) -> Bool {
                    abs(Int(pixels[i + channel]) - (value * alpha + 127) / 255) <= 1
                }
                if matches(0, 0x36) && matches(1, 0x3B) && matches(2, 0x43) {
                    fill.insert(y * image.width + x)
                }
            }
        }
        var feet = 0
        while let seed = fill.popFirst() {
            var pending = [seed], area = 0
            while let i = pending.popLast() {
                area += 1
                for j in [i-1, i+1, i-image.width, i+image.width] where fill.remove(j) != nil {
                    pending.append(j)
                }
            }
            if area >= 45 { feet += 1 }
        }
        check(feet == 2, "\(pet.id) needs two #363B43 feet in \(cell)")
    }

    private static func checkTailGeometry(_ book: SpriteBook) {
        for option in PetSize.allCases {
            let size = option.dimensions
            let screen = CGRect(x: -1440, y: -240, width: 1440, height: 900)
            for pose in book.frames.values {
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
                }
            }
        }
    }

    static func checkVerticalReturn(_ pet: Pet, book: SpriteBook) {
        let screen = CGRect(x: 0, y: 0, width: 1200, height: 1000)
        let target = CGPoint(x: 600, y: 430)
        if pet.motion.verticalRun {
            // Measure the contact points on each half of the body, independently of the bob.
            let strides = (0..<8).map { book[Cell(Cell.frontRunRow, $0)] }
            func foot(_ frame: Int, _ half: Int) -> Int {
                let mask = strides[frame].mask
                return mask.indices.last { $0 % 192 / 96 == half && mask[$0] >= 128 }! / 192
            }
            for (frame, sprite) in strides.enumerated() {
                let belly = sprite.mask.indices.last { $0 % 192 == 96 && sprite.mask[$0] >= 128 }! / 192
                for half in 0...1 {
                    let tip = foot(frame, half)
                    check(tip >= belly + 5, "\(pet.id) toes clear the belly in front stride \(frame)")
                    let columns = (half * 96)..<(half * 96 + 96)
                    for y in belly...tip {
                        check(columns.contains { sprite.mask[y * 192 + $0] >= 128 },
                              "\(pet.id) ankle stays connected in front stride \(frame)")
                    }
                }
            }
            check(foot(0, 0) - foot(0, 1) >= 8 && foot(4, 1) - foot(4, 0) >= 8,
                  "opposite feet reach the ground half a stride apart")
            check(foot(0, 0) - foot(3, 0) >= 8 && foot(4, 1) - foot(7, 1) >= 8,
                  "both legs lift during a vertical stride")
        }
        for size in PetSize.allCases {
            for dy in [-240, -40, 40, 240] {
                for dx in abs(dy) == 40 ? [0] : [0, -1, 1, -138, 138, -140, 140] {
                    let nest = Nest(preferences: nil, pets: [pet], screens: [screen], now: 0)
                    nest.select(pet, now: 0)
                    nest.resize(size, now: 0)
                    nest.moveNest(to: target, cursor: target, now: 0, released: true)
                    let perch = nest.model!.center
                    let start = CGPoint(x: perch.x + CGFloat(dx), y: perch.y + CGFloat(dy))
                    nest.drag(to: start, cursor: start, now: 0)
                    nest.returnToNest(now: 0)
                    if abs(dx) == 140 {
                        check(nest.model!.cell.row == (dx < 0 ? 1 : 2), "outside 30 degrees keep the side run")
                        continue
                    }
                    var poses = Set<Cell>()
                    for tick in 0...60 {
                        let bird = nest.model!
                        if nest.atHome { break }
                        check((bird.cell.row == Cell.frontRunRow || bird.cell.row == 4) && bird.cell.jumpTail == nil,
                              "vertical returns stay front-facing in both directions until touchdown")
                        if bird.cell.row == Cell.frontRunRow {
                            check(book[bird.cell].tail == nil, "front strides never show a separate tail")
                        }
                        check(!nest.canMoveNest, "nest locked during vertical return")
                        poses.insert(bird.cell)
                        nest.tick(now: Double(tick + 1) / 30, cursor: start)
                    }
                    let steps = poses.filter { $0.row == Cell.frontRunRow }
                    check(steps.count == (pet.motion.verticalRun && abs(dy) > 40 ? 8 : 0),
                          "complete the vertical stride when available")
                    check(poses.contains(Cell(4, 2)), "vertical return hops over the rim")
                    check(nest.atHome && nest.model!.center == perch && nest.canMoveNest, "land and unlock the nest")
                }
            }
        }
    }

    private static func checkReturn(_ pet: Pet, screen: CGRect) {
        for size in PetSize.allCases {
            let perch = Home(on: screen).perch(size: size.dimensions)
            for mode in Mode.allCases {
                let origin = CGPoint(x: 280, y: 550)
                var bird = Behavior(pet: pet, mode: mode, center: origin, size: size.dimensions,
                                    now: 0, delay: 0.5, random: TestRandom())
                bird.tick(now: 0, cursor: origin, screens: [screen])
                bird.tick(now: 1, cursor: origin, screens: [screen])
                bird.runHome(to: perch, now: 1)
                var strides = Set<Int>(), landing = Set<Int>()
                var previous = origin
                var cursor = origin
                for frame in 1...240 {
                    let now = 1 + Double(frame) / 60
                    // Wait past the shortest idle delay, then move against the direction of travel.
                    if frame > 60 { cursor.x -= 1 }
                    bird.tick(now: now, cursor: cursor, screens: [screen])
                    check(bird.mode == mode, "return preserves the selected mode")
                    check(bird.center.distance(to: previous) < 10, "no position jump during return")
                    check(bird.center.distance(to: perch) < previous.distance(to: perch), "approach the perch")
                    previous = bird.center
                    if !bird.isTraveling {
                        check(bird.center == perch && bird.cell == .neutral, "land exactly on the perch")
                        bird.tick(now: now + 0.1, cursor: cursor, screens: [screen])
                        check(bird.center == perch && !bird.isTraveling && bird.activeMode == mode,
                              "ignore pointer movements made before landing")
                        if mode == .follow {
                            cursor.x += 1
                            bird.tick(now: now + 0.15, cursor: cursor, screens: [screen])
                            check(bird.isTraveling && !bird.isReturning, "Follow responds to the first move after landing")
                        }
                        break
                    }
                    if bird.cell.row == 1 && landing.isEmpty { strides.insert(bird.cell.col) }
                    else if bird.cell.row == 4 { landing.insert(bird.cell.col) }
                    else { check(false, "only run and landing frames during return") }
                }
                check(!bird.isReturning && strides.count == 8 && landing == [1, 2, 3], "run and hop into the nest")
            }
        }
        print("PASS  Return to Nest in every size and mode")
    }

    private static func checkAbout() {
        var info = ["CFBundleShortVersionString": "1.0.0", "CFBundleVersion": "1"]
        check(AboutInfo.versionLabel(in: info, language: .english) == "Version 1.0.0", "English About version")
        check(AboutInfo.versionLabel(in: info, language: .traditional) == "版本 1.0.0", "Chinese About version")
        info["CFBundleVersion"] = "72"
        check(AboutInfo.versionLabel(in: info, language: .english) == "Version 1.0.0", "About hides the build")
        info["CFBundleShortVersionString"] = "2.3.4"
        check(AboutInfo.versionLabel(in: info, language: .traditional) == "版本 2.3.4", "About follows the release")
        info["CFBundleShortVersionString"] = nil
        check(AboutInfo.versionLabel(in: info, language: .english) == nil, "Never substitute the build")
        print("PASS  About shows only the release version in both languages")
    }

    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1])
        checkAbout()
        try checkCatalog(root)
        try checkPetPreviews(root.deletingLastPathComponent())
        for kind in pets { try run(kind, root: root) }
        checkNest()
        checkWanderSession()
        print("Passed", checks, "checks")
    }

    static func run(_ kind: Pet, root: URL) throws {
        let book = try kind.load(from: root)
        checkRestAndWander(kind, book: book)
        var expected = [(0,7), (1,8), (2,8), (3,4), (4,5), (8,3), (9,8), (10,8)]
        if kind.motion.verticalRun {
            expected.append((Cell.frontRunRow, 8))
        }
        if kind.motion.dozing { expected.append((Cell.dozeRow, 7)) }
        var keys = expected.flatMap { row, count in (0..<count).map { Cell(row, $0) } }
        for variant in Cell.JumpTail.allCases where kind.tail?.hasJumpTail(variant) == true {
            keys += variant.columns.map { Cell(4, $0, jumpTail: variant) }
        }
        if kind.tail?.hasSway == true {
            keys += (0...(2 * Cell.swayRadius)).map { Cell(Cell.swayRow, $0) }
        }
        check(Set(book.frames.keys) == Set(keys), "exact sprite keys for \(kind.id)")
        for cell in keys where cell.body != cell {
            check(book[cell].picture === book[cell.body].picture && book[cell].mask == book[cell.body].mask,
                  "\(kind.id) reuses the body for \(cell)")
        }
        checkTailGeometry(book)
        if kind == .tsuki { checkTsukiColors(book) }
        if kind == .hoshi { try checkHoshi(book, root: root) }
        if kind == .tsuki || kind == .hoshi {
            // The belly covers the toes during dozing. WanderChecks measures those frames separately.
            for (cell, sprite) in book.bodyFrames where cell.row != Cell.dozeRow {
                checkFootColor(sprite, pet: kind, cell: cell)
            }
            let levels = (0..<16).map { crestBrightness(book[.gaze($0)]) }
            let range = levels.max()! - levels.min()!
            check(range <= 8, "\(kind.id) crest lighting stays consistent across gaze directions")
            check(levels.max()! <= 65, "\(kind.id) keeps its dark matte crest")
        }
        let size = PetSize.medium.dimensions
        let center = CGPoint(x: 750, y: 490)
        let box = CGRect(x: 0, y: 40, width: 1512, height: 910)
        let left = CGRect(x: -1930, y: -250, width: 1920, height: 1060)
        let screens = [box, left]
        // Keep the same margins on a display to the left of the main one.
        for screen in screens {
            let start = Workspace.rest(in: screen, size: size)
            check(start.x == screen.maxX - 102, "medium starts 42 pt from the right edge")
            check(start.y == screen.minY + 87, "medium starts 22 pt above the bottom edge")
        }
        let neutral = book[.neutral]
        let icon = book.menuBarIcon
        check(!icon.isTemplate, "full-color menu bar portrait")
        check(icon.accessibilityDescription == kind.name, "accessible menu bar label")
        check(icon.size == CGSize(width: 20, height: 20), "square menu bar headshot")
        let edge = icon.representations.first!.pixelsWide
        check(edge >= 40 && edge == icon.representations.first?.pixelsHigh, "Retina portrait")
        if let expected = ["Tsuki": 170, "Hoshi": 170, "Yaya": 154][kind.id] {
            check(edge == expected, "source resolution of cropped face")
        }
        print("PASS  Full-color", kind.id, "head in the menu bar")
        for image in book.frames.values {
            check(image.picture.width == 336 && image.picture.height == 364, "frame geometry")
            check(!image.contains(.zero, size: size), "transparent corner")
            check(!image.contains(CGPoint(x: -20, y: 40), size: size), "outside bird")
            check(image.contains(CGPoint(x: 60, y: 65), size: size), "solid center")
        }
        check(neutral.contains(CGPoint(x:60,y:42),size:size), "belly")
        check(!neutral.contains(CGPoint(x:60,y:124),size:size), "space above head")
        check(neutral.mask == book[Cell(0,0)].mask, "idle neutral")
        print("PASS  All \(book.frames.count) sprites and hit masks")
        // Use alpha coverage to compare apparent size, while allowing
        // a nod to lower the head. Check the tail separately from body scale.
        func coverage(_ s: SpriteBook.Sprite) -> Int { s.mask.filter { $0 >= 128 }.count }
        func extraCoverage(_ sprite: SpriteBook.Sprite) -> Int {
            let canvas = SpriteBook.context(width: 192, height: 208)!
            sprite.draw(in: CGRect(x: 0, y: 0, width: 192, height: 208), on: canvas)
            let pixels = canvas.makeImage()!.dataProvider!.data! as Data
            return stride(from: 3, to: pixels.count, by: 4).filter { pixels[$0] >= 128 }.count - coverage(sprite)
        }
        let area = coverage(neutral)
        if kind == .yaya {
            let middle = Cell.swayRadius
            check(kind.tail?.hasSway == true && book[Cell(Cell.swayRow, middle)].tail == nil,
                  "Yaya tucks his tail at the center of a sweep")
            for side in [-1, 1] {
                let profile = book[.gaze(side < 0 ? 4 : 12)]
                var visible = 0
                for step in 1...middle {
                    let sprite = book[Cell(Cell.swayRow, middle + side * step)]
                    let coverage = extraCoverage(sprite)
                    check(sprite.tail?.picture === profile.tail?.picture && coverage > visible,
                          "Yaya gradually reveals the matching profile feathers")
                    visible = coverage
                }
                check(visible > 800, "Yaya's gold tips clear the wing on both sides")
            }
        }
        let lower = (174 * 192)..<(208 * 192)
        let wing = 145 * 192..<(146 * 192)
        var largestChange = 0
        for i in 0..<16 {
            let sprite = book[.gaze(i)]
            if kind == .yaya {
                let visible = (2...5).contains(i) || (11...14).contains(i)
                check((sprite.tail != nil) == visible, "gold tail visibility")
                if visible { check(extraCoverage(sprite) > 300, "gold tail extends past the body") }
            }
            check(sprite.mask[(186 * 192)...] == neutral.mask[(186 * 192)...], "perched feet")
            let delta = abs(coverage(sprite) - area)
            largestChange = max(delta, largestChange)
            check(delta * 100 < area, "less than one percent silhouette change")
            check(sprite.mask[lower] == neutral.mask[lower], "matching lower body and feet")
            let band = sprite.mask[wing]
            let base = neutral.mask[wing]
            check(band.firstIndex(where: { $0 >= 128 }) == base.firstIndex(where: { $0 >= 128 }) &&
                  band.lastIndex(where: { $0 >= 128 }) == base.lastIndex(where: { $0 >= 128 }), "matching wing width")
            for option in PetSize.allCases {
                let full = option.dimensions
                check(CGFloat(sprite.picture.width) >= full.width * 2, "native Retina width")
                check(CGFloat(sprite.picture.height) >= full.height * 2, "native Retina height")
                check(sprite.contains(CGPoint(x: full.width / 2, y: full.height / 2), size: full), "click target")
            }
        }
        for col in 0..<8 where kind == .yaya {
            let right = book[Cell(1,col)], left = book[Cell(2,col)]
            check(extraCoverage(right) > 900 && extraCoverage(left) > 900, "walking tail")
            check(abs(coverage(right) - coverage(left)) <= 15,"matched walking profiles")
        }
        let landing = neutral.mask.lastIndex(where: { $0 >= 128 })! / 192
        let feet = ((landing - 7) * 192)..<((landing + 1) * 192)
        func footCenter(_ sprite: SpriteBook.Sprite) -> Int {
            let xs = feet.filter { sprite.mask[$0] >= 128 }.map { $0 % 192 }
            guard let left = xs.min(), let right = xs.max() else { fatalError("Missing feet on the resting floor") }
            return (left + right) / 2
        }
        let restingCenter = footCenter(neutral)
        for i in 0..<4 {
            let wave = book[Cell(3, i)]
            check(wave.mask.lastIndex(where: { $0 >= 128 })! / 192 == landing, "\(kind.id) wave \(i) on resting floor")
            check(abs(footCenter(wave) - restingCenter) <= 1, "\(kind.id) wave \(i) keeps feet centered")
        }
        let apex = book[Cell(4,2)].mask.lastIndex(where: { $0 >= 128 })! / 192
        check(landing - apex >= 16, "visible jump")
        for i in [0,4] {
            let pose = book[Cell(4,i)]
            check(pose.mask.lastIndex(where: { $0 >= 128 })! / 192 == neutral.mask.lastIndex(where: { $0 >= 128 })! / 192, "jump endpoints on floor")
            check(abs(coverage(pose) - area) * 100 < area * 4, "jump scale")
        }
        print("PASS  16 PNG directions, worst body area difference excluding tail", 100 * Double(largestChange) / Double(area), "%")
        var observer = Behavior(pet: kind, mode: .observe, center: center, size: size, now: 0)
        let eye = CGPoint(x: center.x, y: center.y + (kind.eyeOffset / 208) * size.height)
        for i in 0..<16 {
            let angle = CGFloat(i) * .pi / 8
            let point = CGPoint(x: eye.x + 320 * sin(angle), y: eye.y + 320 * cos(angle))
            observer.tick(now: Double(i)/12, cursor: point, screens: screens)
            check(observer.cell == Cell(9 + i/8, i%8), "gaze " + String(i))
            check(observer.center == center, "stationary")
        }
        observer.tick(now: 2, cursor: eye, screens: screens)
        check(observer.cell == .neutral, "pointer at eyes")
        check(Behavior.bearing(from: .zero, to: CGPoint(x: 21, y: 100), previous: 0) == 0, "hysteresis")
        observer.tick(now: 10, cursor: eye, screens: screens)
        check(observer.cell.row == 0, "rest")
        print("PASS  Observe, clockwise headings and dead zone")

        for (index,dest) in [CGPoint(x: 100,y: 300), CGPoint(x: 1460,y: 720),
                             CGPoint(x: 733,y: 870), CGPoint(x: 759,y: 100),
                             CGPoint(x: -1500,y: 320)].enumerated() {
            var follower = Behavior(pet: kind, mode: .follow, center: center, size: size, now: 0)
            var rows = Set<Int>()
            var previous = center.distance(to: dest)
            for step in 0...800 {
                // Keep the long cross-display trip active with a final one-point move.
                let target = index == 4 && step < 240 ? CGPoint(x: dest.x + 1, y: dest.y) : dest
                follower.tick(now: Double(step)/60, cursor: target, screens: screens)
                let p = follower.center, d = p.distance(to: dest)
                rows.insert(follower.cell.row)
                check(screens.contains(where: { Workspace.clamp(p, size: size, in: $0) == p }),"visible bounds")
                check(d >= 104, "clearance around pointer")
                check(d <= previous + 0.01, "approach")
                previous = d
            }
            check(previous < 128 && !follower.isTraveling, "settled near pointer")
            check(rows.contains([2,1,4,4,2][index]), "appropriate movement")
        }
        print("PASS  Follow in four directions, rest distance and multi-display handoff")
        checkReturn(kind, screen: box)
        checkVerticalReturn(kind, book: book)
        checkAutoRelax(kind: kind, center: center, size: size, screens: screens)
        checkRelaxHops(kind: kind, center: center, size: size, screens: screens)
        checkRelax(kind: kind, book: book, center: center, size: size, screens: screens)
        var actor = Behavior(pet: kind, mode: .follow, center: center, size: size, now: 0)
        actor.tick(now: 1, cursor: CGPoint(x: 200, y: 200), screens: screens)
        check(actor.isTraveling,"started run")
        actor.setMode(.observe, now: 1.1)
        check(!actor.isTraveling,"cancel run")
        actor.clickBird(now: 2)
        for i in 0...4 {
            actor.tick(now: 2.01 + Double(i)*0.14, cursor: center, screens: screens)
            check(actor.cell == Cell(4,i),"jump sequence")
        }
        actor.tick(now: 2.85, cursor: center, screens: screens)
        check(!actor.isJumping && actor.center == center, "land at origin")
        actor.place(at: .zero, size: size, in: box, now: 4)
        check(actor.center == CGPoint(x: 60,y: 105),"drag edge")
        print("PASS  Mode switch, jump and drag")
    }
}
