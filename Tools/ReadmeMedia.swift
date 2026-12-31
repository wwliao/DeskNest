import AppKit

// The README uses the same sprite books and motion engine as the desktop.
enum ReadmeMedia {
    static func writePair(pet: Pet, book: SpriteBook, to directory: URL) throws {
        // Fit the standing body once, before drawing either pose or its separate tail.
        let front = book[.neutral]
        let mask = front.mask
        let top = mask.firstIndex { $0 >= 128 }! / 192
        let bottom = mask.lastIndex { $0 >= 128 }! / 192
        let scale = min(1, 155 / CGFloat(bottom - top + 1))
        let width = CGFloat(front.picture.width) * scale
        let height = CGFloat(front.picture.height) * scale
        let originY = (36 - CGFloat(207 - bottom) * SpriteBook.density * scale).rounded()
        // Render the same composition at twice the README width of 600 pixels.
        let pair = canvas(width: 1200, height: 546)
        pair.scaleBy(x: 1.5, y: 1.5)
        let poses: [(CGFloat, Cell)] = [(256, .neutral), (496, Cell(2, 0))]
        for (center, pose) in poses {
            let body = CGRect(x: center - width / 2, y: originY, width: width, height: height)
            book[pose].draw(in: body, on: pair)
        }
        try Preview.writePNG(pair.makeImage()!, to: directory.appendingPathComponent(pet.id + ".png"))
    }

    static func writeDemos(pet: Pet, book: SpriteBook, nest: (back: CGImage, front: CGImage), to directory: URL) {
        for mode in Mode.allCases where mode != .wander {
            demo(mode, pet: pet, book: book, to: directory.appendingPathComponent(mode.rawValue + ".gif"))
        }
        wander(pet: pet, book: book, layers: nest, to: directory.appendingPathComponent("Wander.gif"))
        sleep(pet: pet, book: book, layers: nest, to: directory.appendingPathComponent("Sleep.gif"))
        clickToJump(pet: pet, book: book, to: directory.appendingPathComponent("ClickToJump.gif"))
        nestDemos(pet: pet, book: book, layers: nest, to: directory)
    }

    private static func canvas(width: Int, height: Int) -> CGContext {
        let c = SpriteBook.context(width: width, height: height)!
        c.interpolationQuality = .high
        c.setFillColor(CGColor(red: 0.89, green: 0.96, blue: 0.95, alpha: 1))
        c.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return c
    }

    private static let screen = CGRect(x: 0, y: 0, width: 480, height: 208)

    private static func demoFrame() -> CGContext {
        let frame = canvas(width: 600, height: 260)
        frame.scaleBy(x: 1.25, y: 1.25)
        return frame
    }

    private static func demo(_ mode: Mode, pet: Pet, book: SpriteBook, to file: URL) {
        let size = PetSize.medium.dimensions
        let start = CGPoint(x: mode == .follow ? 138 : screen.midX, y: 106)
        var bird = Behavior(pet: pet, mode: mode, center: start, size: size,
                            now: 0, delay: nil, random: TestRandom(seed: 2042))
        let ticks: Int
        var samples = [(Int, CGImage)]()
        var seen = Set<Cell>()
        func render(_ cell: Cell, pointer: CGPoint? = nil) -> CGImage {
            seen.insert(cell.body)
            let frame = demoFrame()
            book[cell].draw(in: bird.bodyFrame, on: frame, screen: screen)
            if let pointer { drawPointer(pointer, in: frame) }
            return frame.makeImage()!
        }

        if mode == .relax {
            ticks = 480
            samples = Preview.relaxSamples(ticks: ticks, next: { time in
                bird.tick(now: time, cursor: .zero, screens: [screen])
                return bird.cell
            }, render: { render($0) })
        } else {
            ticks = mode == .observe ? 120 : 117
            for tick in 0..<ticks {
                let time = Double(tick) / 30
                let angle = time * .pi / 2
                let pointer = mode == .observe
                    ? CGPoint(x: start.x + 126 * cos(angle), y: bird.eyes.y + 72 * sin(angle))
                    : followPointer(at: time, y: start.y)
                bird.tick(now: time, cursor: pointer, screens: [screen])
                samples.append((tick, render(bird.cell, pointer: pointer)))
            }
        }
        precondition(bird.center.distance(to: start) < 1, "The demo must loop without a position jump")
        switch mode {
        case .observe: precondition((0..<16).allSatisfy { seen.contains(.gaze($0)) })
        case .follow: precondition(seen.contains(Cell(1, 0)) && seen.contains(Cell(4, 2)))
        case .wander: preconditionFailure("Wander uses a visible nest")
        case .relax: precondition((0..<4).allSatisfy { seen.contains(Cell(3, $0)) })
        }
        Preview.writeGIF(samples, totalTicks: ticks, to: file)
    }

    // Keep complete trips and the nod into and out of sleep, cutting only
    // long waits. Start on the perch and loop back to the same landing.
    private static func wander(pet: Pet, book: SpriteBook, layers: (back: CGImage, front: CGImage), to file: URL) {
        let size = PetSize.medium.dimensions
        let home = Home(on: screen)
        let perch = home.perch(size: size)
        var bird = Behavior(pet: pet, mode: .wander, center: perch, size: size, now: 0, random: TestRandom(seed: 4))
        var frames = [(cell: Cell, body: CGRect, perched: Bool)]()
        var keep = IndexSet()
        var returned = false
        for tick in 0..<(600 * 30) {
            let returning = bird.isReturning
            bird.tick(now: Double(tick) / 30, cursor: CGPoint(x: -300, y: 0), screens: [screen],
                      perch: perch, inNest: bird.center == perch)
            frames.append((bird.cell, bird.alignedBodyFrame, bird.center == perch))
            if bird.isTraveling { keep.insert(integersIn: max(0, tick - 32)...(tick + 32)) }
            if returning && !bird.isReturning { returned = true; break }
        }
        precondition(returned)
        if let first = frames.firstIndex(where: { $0.cell.row == Cell.dozeRow && $0.perched }),
           let last = frames[first...].firstIndex(where: { $0.cell.row != Cell.dozeRow }) {
            keep.insert(integersIn: max(0, first - 110)...min(first + 135, last))
            keep.insert(integersIn: max(first, last - 53)...(last + 34))
        }
        var samples = [(Int, CGImage)]()
        var previous: (cell: Cell, body: CGRect, perched: Bool)?
        var ticks = 0
        for i in frames.indices where keep.contains(i) || i < 18 {
            let pose = frames[i]
            if previous?.cell != pose.cell || previous?.body != pose.body {
                let frame = demoFrame()
                frame.draw(layers.back, in: home.frame)
                book[pose.cell].draw(in: pose.body, on: frame, screen: screen)
                if pose.perched { frame.draw(layers.front, in: home.frame) }
                samples.append((ticks, frame.makeImage()!))
                previous = pose
            }
            ticks += 1
        }
        Preview.writeGIF(samples, totalTicks: ticks + 20, to: file)
    }

    // Compare complete rests at desktop speed, skipping repeated nods and breaths.
    private static func sleep(pet: Pet, book: SpriteBook, layers: (back: CGImage, front: CGImage), to file: URL) {
        let size = PetSize.medium.dimensions
        let home = Home(on: screen, center: CGPoint(x: 392, y: 50))
        let perch = home.perch(size: size)
        var bird = Behavior(pet: pet, mode: .relax, center: perch, size: size, now: 0, random: TestRandom(seed: 3))
        let frames = (0..<(1200 * 30)).map { tick -> Cell in
            bird.tick(now: Double(tick) / 30, cursor: .zero, screens: [screen], perch: perch, inNest: true)
            return bird.cell
        }
        let rests = frames.split { cell in
            cell.row != Cell.dozeRow && !(cell.row == 0 && (1...3).contains(cell.col))
        }.filter { $0.count > 60 && $0.endIndex < frames.endIndex }
        guard let brief = rests.first(where: { !$0.contains { $0.row == Cell.dozeRow } }) else {
            preconditionFailure("Missing brief rest in Relax")
        }
        var clips = [Array(brief)]
        if pet.motion.dozing {
            let upright = Cell(Cell.dozeRow, 0), breath = Cell(Cell.dozeRow, 5)
            guard let nod = rests.first(where: { $0.contains(Cell(Cell.dozeRow, 3)) }),
                  let peek = nod.firstIndex(of: Cell(0, 3)),
                  let settled = nod[peek...].firstIndex(of: upright),
                  let rise = nod.lastIndex(of: upright),
                  let nap = rests.first(where: { $0.contains(breath) }) else {
                preconditionFailure("Missing nod or nest nap in Relax")
            }
            let breaths = nap.indices.filter { frames[$0] == breath && frames[$0 - 1] != breath }
            precondition(breaths.count >= 3)
            clips.append(Array(nod[..<min(settled + 30, rise)]) + Array(nod[rise...]))
            clips.append(Array(nap[..<breaths[2]]) + Array(nap[breaths.last!...]))
        }

        let ticks = clips.map(\.count).max()! + 45
        var samples = [(Int, CGImage)]()
        var previous = [Cell]()
        for tick in 0..<ticks {
            let i = tick - 18
            let cells = clips.map { $0.indices.contains(i) ? $0[i] : .neutral }
            if cells == previous { continue }
            let frame = demoFrame()
            if pet.motion.dozing { frame.draw(layers.back, in: home.frame) }
            for (index, cell) in cells.enumerated() {
                let x = screen.midX + CGFloat(index - cells.count / 2) * (perch.x - screen.midX)
                let bounds = CGRect(x: x - size.width / 2, y: perch.y - size.height / 2,
                                    width: size.width, height: size.height)
                book[cell].draw(in: bounds, on: frame, screen: screen)
            }
            if pet.motion.dozing { frame.draw(layers.front, in: home.frame) }
            samples.append((tick, frame.makeImage()!))
            previous = cells
        }
        Preview.writeGIF(samples, totalTicks: ticks, to: file)
    }

    private static func clickToJump(pet: Pet, book: SpriteBook, to file: URL) {
        let nest = Nest(preferences: nil, pets: [pet], screens: [screen], now: 0)
        let center = CGPoint(x: screen.midX, y: 106)
        nest.select(pet, now: 0, random: TestRandom(seed: 3))
        nest.drag(to: center, cursor: center, now: 0)
        nest.setMode(.relax, now: 0)
        let bounds = nest.model!.bodyFrame
        let start = CGPoint(x: center.x + 116, y: center.y - 38)
        let target = CGPoint(x: center.x + 10, y: center.y - 21)
        // Start with the eyes closing. Wait for a nod if the pet has sleep poses.
        var opening = [Cell]()
        var elapsed = 0
        while elapsed < 1200 * 30 {
            nest.tick(now: Double(elapsed) / 30, cursor: start)
            elapsed += 1
            let cell = nest.model!.cell
            if cell == Cell(0, 1) || cell == Cell(0, 2) || cell.row == Cell.dozeRow {
                opening.append(cell)
            } else {
                opening.removeAll(keepingCapacity: true)
            }
            if pet.motion.dozing ? cell == Cell(Cell.dozeRow, 3) : opening.count >= 50 { break }
        }
        precondition(elapsed < 1200 * 30, "Missing sleep before click")
        let wake = opening.count + 5
        let jump = wake + 48
        var samples: [(Int, CGImage)] = []
        var poses = Set<Cell>()
        var previous: Cell?
        for tick in -18...(jump + 30) {
            let time = Double(elapsed + tick - opening.count) / 30
            let click = tick < (wake + jump) / 2 ? wake : jump
            let distance = min(1, max(0, Double(abs(tick - click) - 3) / 17))
            let pointer = target.toward(start, by: (1 - cos(.pi * distance)) / 2)
            if tick == click {
                let point = CGPoint(x: pointer.x - bounds.minX, y: pointer.y - bounds.minY)
                precondition(book[nest.model!.cell].contains(point, size: bounds.size))
                nest.clickBird(now: time)
                precondition(nest.model!.isJumping == (tick == jump))
            }
            let cell: Cell
            if tick < opening.count {
                cell = tick < 0 ? .neutral : opening[tick]
            } else {
                nest.tick(now: time, cursor: pointer)
                cell = nest.model!.cell
                if nest.model!.isJumping { poses.insert(cell) }
            }
            if tick < wake - 20 && previous == cell { continue }
            previous = cell
            let frame = demoFrame()
            book[cell].draw(in: bounds, on: frame, screen: screen)
            // Mark the click at the contact point as the pointer moves away.
            if (0..<10).contains(tick - click) {
                let progress = CGFloat(tick - click) / 10
                let radius = 5 + 21 * progress
                frame.setStrokeColor(CGColor(red: 0, green: 0.55, blue: 0.58, alpha: 1 - progress))
                frame.setLineWidth(3)
                frame.strokeEllipse(in: CGRect(x: target.x - radius, y: target.y - radius,
                                              width: radius * 2, height: radius * 2))
            }
            drawPointer(pointer, in: frame)
            samples.append((tick + 18, frame.makeImage()!))
        }
        precondition(poses == Set((0..<5).map { Cell(4, $0) }))
        precondition(nest.model!.center == center && nest.model!.cell == .neutral)
        Preview.writeGIF(samples, totalTicks: jump + 78, to: file)
    }

    private static func nestDemos(pet: Pet, book: SpriteBook, layers: (back: CGImage, front: CGImage), to directory: URL) {
        // Show the bottom of a taller display so a vertical drag has room above the nest.
        let desktop = CGRect(x: 0, y: 0, width: screen.width, height: 800)
        let nest = Nest(preferences: nil, pets: [pet], screens: [desktop], now: 0)
        let start = CGPoint(x: 78, y: 120)
        nest.select(pet, now: 0)
        nest.drag(to: start, cursor: start, now: 0)
        let target = CGPoint(x: nest.homeFrame.midX, y: nest.homeFrame.midY)
        nest.tick(now: 0, cursor: target)

        func render() -> CGContext {
            let bird = nest.model!
            let frame = demoFrame()
            frame.draw(layers.back, in: nest.homeFrame)
            book[bird.cell].draw(in: bird.alignedBodyFrame, on: frame, screen: desktop)
            if nest.atHome { frame.draw(layers.front, in: nest.homeFrame) }
            return frame
        }

        var samples = [(0, render().makeImage()!)]
        var seen = Set<Cell>()
        let departure = 21
        nest.returnToNest(now: Double(departure) / 30)
        for tick in departure..<(departure + 120) {
            nest.tick(now: Double(tick) / 30, cursor: target)
            seen.insert(nest.model!.cell.body)
            samples.append((tick, render().makeImage()!))
            if nest.atHome { break }
        }
        precondition(nest.atHome && seen.contains(Cell(1, 0)) && seen.contains(Cell(4, 2)))
        writeWithFade(samples, to: directory.appendingPathComponent("ReturnToNest.gif"))

        dragBird(nest, after: samples.last!.0, render: render, to: directory.appendingPathComponent("DragNest.gif"))

        nest.reset(now: 0)
        dragNest(nest, render: render, to: directory.appendingPathComponent("NestUnderBird.gif"))
    }

    private static func ease(_ tick: Int, _ span: ClosedRange<Int>) -> CGFloat {
        let t = min(1, max(0, CGFloat(tick - span.lowerBound) / CGFloat(span.upperBound - span.lowerBound)))
        return (1 - cos(.pi * t)) / 2
    }

    // Grip the right side of the front rim, clear of the bird’s wing.
    private static func rimGrip(in frame: CGRect) -> CGPoint {
        CGPoint(x: 242, y: 81).applying(NestGeometry.transform(in: frame))
    }

    private static func dragBird(_ nest: Nest, after landing: Int, render: () -> CGContext, to file: URL) {
        let origin = nest.homeFrame
        let start = CGPoint(x: origin.midX, y: origin.midY)
        let end = CGPoint(x: 110, y: start.y + 38)
        let perch = nest.model!.center
        let birdStart = CGPoint(x: 104, y: 116)
        let drop = CGPoint(x: perch.x - 12, y: perch.y + 9)
        let release = 57
        let grip = rimGrip(in: origin)
        nest.setMode(.relax, now: Double(landing) / 30)
        nest.drag(to: birdStart, cursor: birdStart, now: Double(landing) / 30)
        var samples: [(Int, CGImage)] = []
        for tick in 0...144 {
            let time = Double(landing + tick) / 30
            let pointer: CGPoint
            let pressed: Bool
            if tick <= release {
                // Release slightly off center, with the bird’s feet in the nest.
                let center = birdStart.toward(drop, by: ease(tick, 20...53))
                let approach = 1 - ease(tick, 4...16)
                pointer = CGPoint(x: center.x + 10 + 80 * approach, y: center.y - 20 - 30 * approach)
                pressed = (17..<release).contains(tick)
                if pressed || tick == release {
                    nest.drag(to: center, cursor: pointer, now: time, released: tick == release)
                }
                precondition(nest.atHome == (tick == release))
            } else {
                let center = start.toward(end, by: ease(tick, 85...123))
                let reach = CGPoint(x: drop.x + 10, y: drop.y - 20).toward(grip, by: ease(tick, 65...80))
                let away = ease(tick, 129...144)
                pointer = CGPoint(x: reach.x + center.x - start.x + 27 * away,
                                  y: reach.y + center.y - start.y + 54 * away)
                pressed = (81...127).contains(tick)
                if pressed {
                    nest.moveNest(to: center, cursor: pointer, now: time)
                } else {
                    nest.tick(now: time, cursor: pointer)
                }
                let expected = CGPoint(x: perch.x + nest.homeFrame.minX - origin.minX,
                                       y: perch.y + nest.homeFrame.minY - origin.minY)
                precondition(nest.atHome && nest.model!.center.distance(to: expected) < 0.01)
            }
            let frame = render()
            drawPointer(pointer, pressed: pressed, in: frame)
            samples.append((tick, frame.makeImage()!))
        }
        precondition(nest.preferences.nestCenter == end)
        writeWithFade(samples, to: file)
    }

    private static func dragNest(_ nest: Nest, render: () -> CGContext, to file: URL) {
        let standing = CGPoint(x: 116, y: 116)
        let start = CGPoint(x: nest.homeFrame.midX, y: nest.homeFrame.midY)
        let pickup = CGPoint(x: 126, y: 60.5)
        let end = CGPoint(x: 330, y: 46.5)
        let grip = rimGrip(in: nest.homeFrame)
        let firstDrag = 17..<56
        let secondDrag = 83..<119
        nest.setMode(.relax, now: 0)
        nest.drag(to: standing, cursor: standing, now: 0, released: true)

        var samples: [(Int, CGImage)] = []
        for tick in 0...132 {
            let time = Double(tick) / 30
            let center = start.toward(pickup, by: ease(tick, 20...52)).toward(end, by: ease(tick, 87...115))
            // Lift the pointer away from the rim between the two drags.
            let away = 1 - ease(tick, 4...16) + ease(tick, 57...65) - ease(tick, 72...81) + ease(tick, 120...132)
            let pointer = CGPoint(x: grip.x + center.x - start.x + 24 * away,
                                  y: grip.y + center.y - start.y + 47 * away)
            let pressed = firstDrag.contains(tick) || secondDrag.contains(tick)
            let released = tick == firstDrag.upperBound || tick == secondDrag.upperBound
            if pressed || released {
                nest.moveNest(to: center, cursor: pointer, now: time, released: released)
            } else {
                nest.tick(now: time, cursor: pointer)
            }
            precondition(nest.atHome == (tick >= firstDrag.upperBound))
            let seat = Home(on: nest.screens[0], center: center).perch(size: nest.size.dimensions)
            precondition(nest.model!.center == (nest.atHome ? seat : standing))
            let frame = render()
            drawPointer(pointer, pressed: pressed, in: frame)
            samples.append((tick, frame.makeImage()!))
        }
        precondition(nest.preferences.nestCenter == end)
        writeWithFade(samples, to: file)
    }

    // Hold the final position, then fade through the background before restarting.
    private static func writeWithFade(_ frames: [(Int, CGImage)], to file: URL) {
        var samples = frames
        let first = frames[0].1
        let (arrival, last) = frames.last!
        for step in 1..<12 {
            let frame = demoFrame()
            frame.setAlpha(CGFloat(abs(step - 6)) / 6)
            frame.draw(step < 6 ? last : first, in: screen)
            samples.append((arrival + 36 + step, frame.makeImage()!))
        }
        Preview.writeGIF(samples, totalTicks: arrival + 48, to: file)
    }

    // The pointer moves far enough for a run, then leads two shorter hops back.
    private static func followPointer(at time: Double, y: CGFloat) -> CGPoint {
        func arc(from x: Double, to end: Double, during span: ClosedRange<Double>, height: Double) -> CGPoint {
            let t = max(0, min(1, (time - span.lowerBound) / (span.upperBound - span.lowerBound)))
            let progress = (1 - cos(.pi * t)) / 2
            return CGPoint(x: x + (end - x) * progress, y: y + height * sin(.pi * progress))
        }
        if time < 1.31 { return arc(from: 24, to: 452, during: 0.05...0.67, height: 78) }
        if time < 2.4 { return arc(from: 452, to: 124, during: 1.31...1.71, height: 78) }
        return arc(from: 124, to: 24, during: 2.4...2.73, height: 18)
    }

    private static func drawPointer(_ p: CGPoint, pressed: Bool = false, in c: CGContext) {
        c.saveGState()
        defer { c.restoreGState() }
        if pressed {
            c.setStrokeColor(CGColor(red: 0, green: 0.55, blue: 0.58, alpha: 1))
            c.setLineWidth(3)
            c.strokeEllipse(in: CGRect(x: p.x - 8, y: p.y - 8, width: 16, height: 16))
        }
        c.translateBy(x: p.x, y: p.y)
        c.setFillColor(CGColor(gray: 0.09, alpha: 1))
        c.setStrokeColor(CGColor(gray: 1, alpha: 1))
        c.setLineJoin(.round)
        c.setLineWidth(2)
        c.move(to: .zero)
        for (x, y) in [(0,-20), (5,-15), (9,-24), (13,-22), (9,-14), (16,-14)] {
            c.addLine(to: CGPoint(x: x, y: y))
        }
        c.closePath()
        c.drawPath(using: .fillStroke)
    }
}
