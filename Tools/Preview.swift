// Renders the actual three desktop layers and a timed, single-pet Relax demo.
// No running app, settings, login registration or window server is required.
import AppKit
import ImageIO
import UniformTypeIdentifiers

@main struct Preview {
    static func main() throws {
        guard (3...4).contains(CommandLine.arguments.count) else {
            fputs("Usage: ./preview.sh [PET_ID]\n", stderr)
            exit(1)
        }
        let root = URL(fileURLWithPath: CommandLine.arguments[1])
        let dest = URL(fileURLWithPath: CommandLine.arguments[2])
        let display = CGRect(x: 0, y: 0, width: 1200, height: 800)
        let pets = try Pet.catalog(in: root)
        // An explicit pet ID overrides only the eight feature demos.
        let hoshi = pets.first { $0.id == "Hoshi" }
        let featured = hoshi ?? pets[0]
        let demoID = CommandLine.arguments.dropFirst(3).first ?? featured.id
        guard pets.contains(where: { $0.id == demoID }) else {
            fputs("Unknown demo pet. Choose one of \(pets.map(\.id).joined(separator: ", ")).\n", stderr)
            exit(1)
        }
        let nest = Nest(preferences: nil, pets: pets, screens: [display], now: 0)
        let back = try SpriteBook.png(root.appendingPathComponent("Home.png"))
        let front = try SpriteBook.png(root.appendingPathComponent("HomeFront.png"))
        let colors = [CGColor(red: 0.815, green: 0.939, blue: 0.942, alpha: 1),
                      CGColor(red: 1, green: 0.955, blue: 0.852, alpha: 1)]
        let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil)!
        func render(_ sprite: SpriteBook.Sprite) -> CGImage {
            let width = sprite.tail != nil && nest.size == .large ? 480 : 356
            let c = SpriteBook.context(width: width, height: 410)!
            c.interpolationQuality = .high
            c.drawLinearGradient(gradient, start: CGPoint(x: 110, y: 410), end: CGPoint(x: 170, y: 0),
                                 options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            c.scaleBy(x: 2, y: 2)
            c.translateBy(x: CGFloat(width) / 4 - nest.homeFrame.midX, y: 12)
            c.draw(back, in: nest.homeFrame)
            sprite.draw(in: nest.model!.alignedBodyFrame, on: c)
            c.draw(front, in: nest.homeFrame)
            return c.makeImage()!
        }

        for pet in pets {
            let book = try pet.load(from: root)
            try ReadmeMedia.writePair(pet: pet, book: book, to: dest)
            if pet.id == demoID {
                ReadmeMedia.writeDemos(pet: pet, book: book, nest: (back, front), to: dest)
            }
            nest.select(pet, now: 0)
            for size in PetSize.allCases {
                nest.resize(size, now: 0)
                let file = dest.appendingPathComponent(pet.id + "-" + size.rawValue + ".png")
                try writePNG(render(book[.neutral]), to: file)
            }
            if pet.motion.dozing {
                for size in PetSize.allCases {
                    nest.resize(size, now: 0)
                    let sheet = SpriteBook.context(width: 356 * 8, height: 410)!
                    for col in 0..<8 {
                        let cell = col == 0 ? Cell.neutral : Cell(Cell.dozeRow, col - 1)
                        sheet.draw(render(book[cell]), in: CGRect(x: col * 356, y: 0, width: 356, height: 410))
                    }
                    let file = dest.appendingPathComponent(pet.id + "-" + size.rawValue + "-Doze.png")
                    try writePNG(sheet.makeImage()!, to: file)
                }
            }
            guard pet == featured else { continue }
            nest.resize(.medium, now: 0)
            // Use a continuous excerpt around the first wave, including a tilt and a tail sweep.
            var bird = Behavior(pet: pet, mode: .relax, center: nest.model!.center,
                                size: nest.size.dimensions, now: 0, delay: nil, random: TestRandom(seed: 761))
            let ticks = 21 * 30
            var poses = [Cell]()
            let clip = relaxSamples(ticks: ticks, next: { time in
                bird.tick(now: time, cursor: .zero, screens: [display])
                return bird.cell
            }, render: { cell in
                poses.append(cell)
                return render(book[cell])
            })
            if pet == hoshi { checkNestLoop(poses, motion: pet.motion) }
            writeGIF(clip, totalTicks: ticks, to: dest.appendingPathComponent("DeskNest.gif"))
        }
    }

    // Check the poses actually sent to the GIF encoder, including both blink patterns.
    private static func checkNestLoop(_ poses: [Cell], motion: MotionProfile) {
        precondition(poses.first == .neutral && poses.last == .neutral, "Loop at rest")
        let gestures = poses.split { $0 == .neutral || $0 == Cell(0, 5) }.map(Array.init)
        let blink = (1...4).map { Cell(0, $0) }
        precondition(gestures.contains(blink) && gestures.contains(blink + blink), "Blink and double blink")
        precondition(poses.contains(.gaze(4)) && poses.contains(.gaze(12)), "Look both ways")
        precondition(motion.peaks.contains { gestures.contains([Cell(8, motion.lead), Cell(8, $0), Cell(8, motion.trail)]) },
                     "Complete a head tilt")
        precondition(gestures.contains([0, 1, 2, 1, 2, 1, 3].map { Cell(3, $0) }), "Wave twice")
        let sway = poses.filter { $0.row == Cell.swayRow }.map(\.col)
        precondition(sway.first == Cell.swayRadius && sway.contains(0) && sway.contains(2 * Cell.swayRadius),
                     "Sweep the tail to both sides")
    }

    static func writePNG(_ image: CGImage, to url: URL) throws {
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: url)
    }

    // Center a real wave in each clip, cutting at rest so different gesture timings can loop.
    static func relaxSamples(ticks: Int, next: (Double) -> Cell, render: (Cell) -> CGImage) -> [(Int, CGImage)] {
        let frames = (0..<(125 * 30)).map { next(Double($0) / 30) }
        guard let wave = frames.firstIndex(of: Cell(3, 0)) else { fatalError("No Relax wave in 125 seconds") }
        func resting(_ cell: Cell) -> Bool { cell.row == 0 && cell.col >= 4 }
        // Leave a second before the wave and two seconds for both sweeps and recovery.
        let preferred = wave - ticks / 2
        let starts = (0...(frames.count - ticks)).filter { i in
            (30...(ticks - 60)).contains(wave - i) && resting(frames[i]) && resting(frames[i + ticks - 1])
        }
        let start = starts.min { abs($0 - preferred) < abs($1 - preferred) }
            ?? max(0, min(preferred, frames.count - ticks))
        return samples(frames[start..<(start + ticks)], render: render)
    }

    private static func samples(_ frames: ArraySlice<Cell>, render: (Cell) -> CGImage) -> [(Int, CGImage)] {
        var result = [(Int, CGImage)]()
        for i in frames.indices where i == frames.startIndex || frames[i] != frames[i - 1] {
            result.append((i - frames.startIndex, render(frames[i])))
        }
        return result
    }

    // Each sample starts at its 30 Hz tick. Round cumulative time to GIF centiseconds.
    static func writeGIF(_ samples: [(Int, CGImage)], totalTicks: Int, to url: URL) {
        let out=CGImageDestinationCreateWithURL(url as CFURL,UTType.gif.identifier as CFString,samples.count,nil)!
        CGImageDestinationSetProperties(out,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
        let ticks = samples.map { $0.0 } + [totalTicks]
        for i in 0..<samples.count {
            let delay = (round(Double(ticks[i+1])*100/30)-round(Double(ticks[i])*100/30))/100
            CGImageDestinationAddImage(out,samples[i].1,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:delay]] as CFDictionary)
        }
        precondition(CGImageDestinationFinalize(out))
    }
}
