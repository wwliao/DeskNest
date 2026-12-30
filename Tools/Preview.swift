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
        let demoID = CommandLine.arguments.dropFirst(3).first ?? pets[0].id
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

        var samples = [(Int, CGImage)]()
        let ticks = 7 * 30
        for (index, pet) in pets.enumerated() {
            let book = try pet.load(from: root)
            try ReadmeMedia.writePair(pet: pet, book: book, to: dest)
            if pet.id == demoID {
                ReadmeMedia.writeDemos(pet: pet, book: book, nest: (back, front), to: dest)
            }
            let t = Double(index) * 35
            nest.select(pet, now: t)
            for size in PetSize.allCases {
                nest.resize(size, now: t)
                let file = dest.appendingPathComponent(pet.id + "-" + size.rawValue + ".png")
                try writePNG(render(book[.neutral]), to: file)
            }
            nest.resize(.medium, now: t)
            nest.setMode(.relax, now: t)
            let clip = relaxSamples(ticks: ticks, next: { time in
                nest.tick(now: t + time, cursor: .zero)
                return nest.model!.cell
            }, render: { render(book[$0]) })
            samples += clip.map { (index * ticks + $0.0, $0.1) }
        }
        writeGIF(samples, totalTicks: ticks * pets.count, to: dest.appendingPathComponent("DeskNest.gif"))
    }

    static func writePNG(_ image: CGImage, to url: URL) throws {
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: url)
    }

    // Center a real wave in each clip, cutting at rest so different gesture timings can loop.
    static func relaxSamples(ticks: Int, next: (Double) -> Cell, render: (Cell) -> CGImage) -> [(Int, CGImage)] {
        let frames = (0..<(35 * 30)).map { next(Double($0) / 30) }
        guard let wave = frames.firstIndex(of: Cell(3, 0)) else { fatalError("No Relax wave in 35 seconds") }
        func resting(_ cell: Cell) -> Bool { cell.row == 0 && cell.col >= 4 }
        // Leave a second before the wave and two seconds for both sweeps and recovery.
        let preferred = wave - 95
        let starts = (0...(frames.count - ticks)).filter { i in
            (30...(ticks - 60)).contains(wave - i) && resting(frames[i]) && resting(frames[i + ticks - 1])
        }
        let start = starts.min { abs($0 - preferred) < abs($1 - preferred) }
            ?? max(0, min(preferred, frames.count - ticks))
        var samples = [(Int, CGImage)]()
        for i in start..<(start + ticks) where i == start || frames[i] != frames[i - 1] {
            samples.append((i - start, render(frames[i])))
        }
        return samples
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
