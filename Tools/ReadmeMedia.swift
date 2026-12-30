import AppKit

// The README uses the same sprite books and motion engine as the desktop.
enum ReadmeMedia {
    static func write(pet: Pet, book: SpriteBook, nest: (back: CGImage, front: CGImage), to directory: URL) throws {
        // Fit the standing body once, before drawing either pose or its separate tail.
        let front = book[.neutral]
        let mask = front.mask
        let top = mask.firstIndex { $0 >= 128 }! / 192
        let bottom = mask.lastIndex { $0 >= 128 }! / 192
        let scale = min(1, 155 / CGFloat(bottom - top + 1))
        let width = CGFloat(front.picture.width) * scale
        let height = CGFloat(front.picture.height) * scale
        let originY = (36 - CGFloat(207 - bottom) * SpriteBook.density * scale).rounded()
        let pair = canvas(width: 800, height: 364)
        let poses: [(CGFloat, Cell)] = [(256, .neutral), (496, Cell(2, 0))]
        for (center, pose) in poses {
            let body = CGRect(x: center - width / 2, y: originY, width: width, height: height)
            book[pose].draw(in: body, on: pair)
        }
        let image = NSBitmapImageRep(cgImage: pair.makeImage()!)
        try image.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent(pet.id + ".png"))

        if pet.id == "Tsuki" {
            for mode in Mode.allCases {
                demo(mode, pet: pet, book: book, to: directory.appendingPathComponent(mode.rawValue + ".gif"))
            }
            clickToJump(pet: pet, book: book, to: directory.appendingPathComponent("ClickToJump.gif"))
            nestDemos(pet: pet, book: book, layers: nest, to: directory)
        }
    }

    private static func canvas(width: Int, height: Int) -> CGContext {
        let c = SpriteBook.context(width: width, height: height)!
        c.interpolationQuality = .high
        c.setFillColor(CGColor(red: 0.89, green: 0.96, blue: 0.95, alpha: 1))
        c.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return c
    }

    // A fixed seed keeps the same uncut blink, tilt, wave and glance in the short loop.
    private struct PreviewRandom: RandomNumberGenerator {
        var state: UInt64 = 122
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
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
                            now: 0, delay: nil, random: PreviewRandom())
        let ticks: Range<Int>
        switch mode {
        case .observe: ticks = 0..<120
        case .follow:  ticks = 0..<117
        case .relax:   ticks = 408..<603
        }
        var samples: [(Int, CGImage)] = []
        var seen = Set<Cell>()
        var previous: Cell?
        for tick in 0..<ticks.upperBound {
            let time = Double(tick) / 30
            let pointer: CGPoint?
            switch mode {
            case .observe:
                let angle = time * .pi / 2
                let eyeY = start.y + size.height * bird.pet.eyeOffset / 208
                pointer = CGPoint(x: start.x + 126 * cos(angle), y: eyeY + 72 * sin(angle))
            case .follow: pointer = followPointer(at: time, y: start.y)
            case .relax: pointer = nil
            }
            bird.tick(now: time, cursor: pointer ?? .zero, screens: [screen])
            guard ticks.contains(tick) else { continue }
            if mode == .relax && bird.cell == previous { continue }
            previous = bird.cell
            seen.insert(bird.cell)
            let frame = demoFrame()
            let bounds = CGRect(x: bird.center.x - size.width / 2, y: bird.center.y - size.height / 2,
                                width: size.width, height: size.height)
            frame.draw(book[bird.cell].picture, in: bounds)
            if let pointer { drawPointer(pointer, in: frame) }
            samples.append((tick - ticks.lowerBound, frame.makeImage()!))
        }
        precondition(bird.center.distance(to: start) < 1, "The demo must loop without a position jump")
        switch mode {
        case .observe: precondition((0..<16).allSatisfy { seen.contains(.gaze($0)) })
        case .follow: precondition(seen.contains(Cell(1, 0)) && seen.contains(Cell(4, 2)))
        case .relax: precondition([Cell(0, 2), Cell(8, pet.motion.peaks[0]), Cell(3, 2)].allSatisfy(seen.contains))
        }
        Preview.writeGIF(samples, totalTicks: ticks.count, to: file)
    }

    private static func clickToJump(pet: Pet, book: SpriteBook, to file: URL) {
        let nest = Nest(preferences: nil, pets: [pet], screens: [screen], now: 0)
        let center = CGPoint(x: screen.midX, y: 106)
        nest.select(pet, now: 0)
        nest.drag(to: center, cursor: center, now: 0)
        nest.setMode(.relax, now: 0)
        let size = nest.size.dimensions
        let bounds = CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2,
                            width: size.width, height: size.height)
        let start = CGPoint(x: center.x + 116, y: center.y - 38)
        let target = CGPoint(x: center.x + 10, y: center.y - 21)
        let click = 24
        var samples: [(Int, CGImage)] = []
        var poses = Set<Cell>()
        for tick in 0...54 {
            let time = Double(tick) / 30
            let distance = min(1, max(0, Double(abs(tick - click) - 3) / 17))
            let pointer = target.toward(start, by: (1 - cos(.pi * distance)) / 2)
            if tick == click {
                let point = CGPoint(x: pointer.x - bounds.minX, y: pointer.y - bounds.minY)
                precondition(book[nest.model!.cell].contains(point, size: size))
                nest.jump(now: time)
            }
            nest.tick(now: time, cursor: pointer)
            let bird = nest.model!
            if bird.isJumping { poses.insert(bird.cell) }
            let frame = demoFrame()
            frame.draw(book[bird.cell].picture, in: bounds)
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
            samples.append((tick, frame.makeImage()!))
        }
        precondition(poses == Set((0..<5).map { Cell(4, $0) }))
        precondition(nest.model!.center == center && nest.model!.cell == .neutral)
        Preview.writeGIF(samples, totalTicks: 84, to: file)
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
            let bounds = CGRect(x: (bird.center.x - bird.size.width / 2).rounded(),
                                y: (bird.center.y - bird.size.height / 2).rounded(),
                                width: bird.size.width, height: bird.size.height)
            frame.draw(layers.back, in: nest.homeFrame)
            frame.draw(book[bird.cell].picture, in: bounds)
            if nest.atHome { frame.draw(layers.front, in: nest.homeFrame) }
            return frame
        }

        var samples = [(0, render().makeImage()!)]
        var seen = Set<Cell>()
        let departure = 21
        nest.returnToNest(now: Double(departure) / 30)
        for tick in departure..<(departure + 120) {
            nest.tick(now: Double(tick) / 30, cursor: target)
            seen.insert(nest.model!.cell)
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

    // Grip the right side of the front rim, clear of Tsuki's wing.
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
                // Release slightly off center, with Tsuki's feet in the nest.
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
