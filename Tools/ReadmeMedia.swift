import AppKit

// The README uses the same sprite books and motion engine as the desktop.
enum ReadmeMedia {
    static func write(pet: Pet, book: SpriteBook, nest: (back: CGImage, front: CGImage), to directory: URL) throws {
        // Pair the front view with the same left-facing profile for every bird.
        let pair = canvas(width: 600, height: 364)
        let left = Cell.gaze(12)
        // Keep the feet on one line and leave extra space for Yaya's tail.
        let centers = pet == .sanko ? [150, 450] : [142, 424]
        for (center, pose) in zip(centers, [Cell.neutral, left]) {
            let frame = book[pose].picture
            pair.draw(frame, in: CGRect(x: center - frame.width / 2, y: 20, width: frame.width, height: frame.height))
        }
        let image = NSBitmapImageRep(cgImage: pair.makeImage()!)
        try image.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent(pet.id + ".png"))

        if pet == .sanko {
            for mode in Mode.allCases {
                demo(mode, book: book, to: directory.appendingPathComponent(mode.rawValue + ".gif"))
            }
            clickToJump(book: book, to: directory.appendingPathComponent("ClickToJump.gif"))
            returnToNest(book: book, layers: nest, to: directory.appendingPathComponent("ReturnToNest.gif"))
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

    private static func demo(_ mode: Mode, book: SpriteBook, to file: URL) {
        let size = PetSize.medium.dimensions
        let start = CGPoint(x: mode == .follow ? 138 : screen.midX, y: 106)
        var bird = Behavior(pet: .sanko, mode: mode, center: start, size: size,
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
        case .relax: precondition([Cell(0, 2), Cell(8, 2), Cell(3, 2)].allSatisfy(seen.contains))
        }
        Preview.writeGIF(samples, totalTicks: ticks.count, to: file)
    }

    private static func clickToJump(book: SpriteBook, to file: URL) {
        let nest = Nest(preferences: nil, screens: [screen], now: 0)
        let center = CGPoint(x: screen.midX, y: 106)
        nest.select(.sanko, now: 0)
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

    private static func returnToNest(book: SpriteBook, layers: (back: CGImage, front: CGImage), to file: URL) {
        let nest = Nest(preferences: nil, screens: [screen], now: 0)
        let start = CGPoint(x: 78, y: 120)
        nest.select(.sanko, now: 0)
        nest.drag(to: start, cursor: start, now: 0)
        let target = CGPoint(x: nest.homeFrame.midX, y: nest.homeFrame.midY)
        nest.tick(now: 0, cursor: target)

        func render() -> CGImage {
            let bird = nest.model!
            let frame = demoFrame()
            let bounds = CGRect(x: (bird.center.x - bird.size.width / 2).rounded(),
                                y: (bird.center.y - bird.size.height / 2).rounded(),
                                width: bird.size.width, height: bird.size.height)
            frame.draw(layers.back, in: nest.homeFrame)
            frame.draw(book[bird.cell].picture, in: bounds)
            if nest.atHome { frame.draw(layers.front, in: nest.homeFrame) }
            return frame.makeImage()!
        }

        let first = render()
        var samples = [(0, first)]
        var seen = Set<Cell>()
        let departure = 21
        nest.returnToNest(now: Double(departure) / 30)
        for tick in departure..<(departure + 120) {
            nest.tick(now: Double(tick) / 30, cursor: target)
            seen.insert(nest.model!.cell)
            samples.append((tick, render()))
            if nest.atHome { break }
        }
        precondition(nest.atHome && seen.contains(Cell(1, 0)) && seen.contains(Cell(4, 2)))

        // Hold the landing, then fade through the background to restart the one-way trip.
        let (arrival, last) = samples.last!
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

    private static func drawPointer(_ p: CGPoint, in c: CGContext) {
        c.saveGState()
        defer { c.restoreGState() }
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
