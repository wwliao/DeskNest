import AppKit

// The README uses the same sprite books and motion engine as the desktop.
enum ReadmeMedia {
    static func write(pet: Pet, book: SpriteBook, to directory: URL) throws {
        // Show the whole bird from the front and with its head turned.
        let pair = canvas(width: 600, height: 364)
        let side = Cell.gaze(pet == .sanko ? 4 : 12)
        // Keep the feet on one line and leave extra space for Yaya's tail.
        let centers = pet == .sanko ? [150, 450] : [142, 424]
        for (center, pose) in zip(centers, [Cell.neutral, side]) {
            let frame = book[pose].picture
            pair.draw(frame, in: CGRect(x: center - frame.width / 2, y: 20, width: frame.width, height: frame.height))
        }
        let image = NSBitmapImageRep(cgImage: pair.makeImage()!)
        try image.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent(pet.id + ".png"))

        if pet == .sanko {
            for mode in Mode.allCases {
                demo(mode, book: book, to: directory.appendingPathComponent(mode.rawValue + ".gif"))
            }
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

    private static func demo(_ mode: Mode, book: SpriteBook, to file: URL) {
        let screen = CGRect(x: 0, y: 0, width: 480, height: 208)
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
            let frame = canvas(width: 600, height: 260)
            frame.scaleBy(x: 1.25, y: 1.25)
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
