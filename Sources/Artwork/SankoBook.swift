import AppKit
import ImageIO

final class SankoBook: SpriteBook {
    // The status item uses a square close-up of the stationary PNG.
    // Crop in source pixels, then follow the cheeks above the wings.
    override var menuBarIcon: NSImage {
        Self.portrait(self[.neutral].picture)
    }

    static func portrait(_ portrait: CGImage) -> NSImage {
        let crop = CGRect(x: 85, y: 70, width: 170, height: 170)
        let size = NSSize(width: 20, height: 20)
        guard let face = portrait.cropping(to: crop),
              let canvas = Self.context(width: face.width, height: face.height) else {
            return NSImage(size: size)
        }
        let bounds = CGRect(origin: .zero, size: crop.size)
        canvas.clear(bounds)
        canvas.move(to: CGPoint(x: 0, y: 22))
        canvas.addLine(to: CGPoint(x: 27, y: 22))
        canvas.addCurve(to: CGPoint(x: 84, y: 7),
                        control1: CGPoint(x: 42, y: 16), control2: CGPoint(x: 64, y: 7))
        canvas.addCurve(to: CGPoint(x: 142, y: 22),
                        control1: CGPoint(x: 104, y: 7), control2: CGPoint(x: 127, y: 16))
        canvas.addLine(to: CGPoint(x: 170, y: 22))
        canvas.addLine(to: CGPoint(x: bounds.maxX, y: bounds.maxY))
        canvas.addLine(to: CGPoint(x: 0, y: bounds.maxY))
        canvas.closePath()
        canvas.clip()
        canvas.draw(face, in: bounds)

        let icon = NSImage(size: size)
        let bitmap = NSBitmapImageRep(cgImage: canvas.makeImage() ?? face)
        bitmap.size = size
        icon.addRepresentation(bitmap)
        icon.isTemplate = false
        icon.accessibilityDescription = "Sanko"
        return icon
    }

    // Each source strip is a full-resolution original from before the
    // small sprite sheet was assembled. X coordinates are measured in that
    // strip. Scale maps original pixels to the logical 192 × 208 stage.
    private struct Strip {
        let file: String
        let centers: [CGFloat]
        let floor: CGFloat
        let scale: CGFloat
        let cuts: [Int]?
        init(_ file: String, _ centers: [CGFloat], _ floor: CGFloat, _ scale: CGFloat, cuts: [Int]? = nil) {
            self.cuts = cuts
            self.file = file
            self.centers = centers
            self.floor = floor
            self.scale = scale
        }
    }
    private static let run = Strip("running-right", [148, 426, 692, 970, 1236, 1513, 1780, 2056], 492, 0.554)
    private static let strips = [
        Strip("idle", [183.5, 547, 909, 1271, 1633, 1995], 604, 0.310),
        run, run,
        Strip("waving", [274, 816, 1359, 1901], 668, 0.250),
        Strip("jumping", [230, 656, 1075, 1496, 1929], 663, 0.301),
        Strip("failed", [136, 409, 681, 952, 1223, 1495, 1766, 2037], 536, 0.414),
        Strip("waiting", [183, 540, 899, 1257, 1618, 1982], 627, 0.305,
              cuts: [0, 368, 734, 1104, 1469, 1822, 2172]),
        Strip("running", [182, 544, 906, 1269, 1631, 1992], 600, 0.310),
        Strip("review", [185.5, 541, 894, 1259, 1619, 1984], 595, 0.318,
              cuts: [0, 365, 735, 1107, 1444, 1806, 2172]),
        Strip("look-row-9", [160, 425, 690, 956, 1223, 1489.5, 1755, 2019], 564, 0.405),
        Strip("look-row-10", [157.5, 424.5, 691, 956.5, 1221.5, 1488, 1754.5, 2021], 576, 0.405)
    ]

    // Match head size at the shoulders, independent of where the tips of
    // the crest or bill happen to be. The nod is intentional.
    private static let looks: [(shoulder: CGFloat, scale: CGFloat, y: CGFloat)] = [
        (368, 0.366, 122), (364, 0.388, 122), (365, 0.389, 122), (366, 0.397, 122.5),
        (363, 0.398, 122), (364, 0.421, 123.5), (366, 0.440, 125.5), (372, 0.463, 129),
        (388, 0.455, 131), (383, 0.461, 129.5), (384, 0.452, 128), (381, 0.438, 126),
        (381, 0.431, 126), (381, 0.425, 126), (381, 0.422, 125.5), (382, 0.424, 126)
    ]

    private static func draw(_ cell: Cell, from sheet: CGImage, strip: Strip, resting: CGImage?) -> Sprite? {
        let i = cell.col
        let centers = strip.centers
        let x = centers[i]
        // A tilted crest can extend beyond the midpoint between bodies.
        let left = strip.cuts?[i] ?? (i == 0 ? 0 : Int((x + centers[i-1]) / 2))
        let right = strip.cuts?[i+1] ?? (i+1 == centers.count ? sheet.width : Int((x + centers[i+1]) / 2))
        let bounds = CGRect(x: left, y: 0, width: right-left, height: sheet.height)
        guard let frame = sheet.cropping(to: bounds), let c = context(width: width, height: height) else { return nil }
        var scale = strip.scale, anchor = strip.floor, y: CGFloat = 199
        if cell.row >= 9 {
            (anchor, scale, y) = looks[(cell.row - 9) * 8 + i]
        }
        // Small differences in the source toes can round to an
        // extra screen pixel. Keep the tilt and landing on the same floor.
        if (cell.row == 4 && i == 4) || (cell.row == 8 && i == 1) {
            anchor -= cell.row == 4 ? 2 : 1
        }
        guard scale * density <= 1 else { return nil }
        let dest = CGRect(x: (cell.row >= 9 ? 96.36 : 96) - (x - CGFloat(left)) * scale,
                          y: 208 - y - (CGFloat(frame.height) - anchor) * scale,
                          width: CGFloat(frame.width) * scale, height: CGFloat(frame.height) * scale)
        guard place(frame, in: c, rect: dest, mirrored: cell.row == 2) else { return nil }
        guard let pixels = c.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        if cell.row >= 9 {
            guard let resting, let body = context(width: width, height: height),
                  let reference = body.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
            body.draw(resting, in: CGRect(x: 0, y: 0, width: width, height: height))
            withExtendedLifetime(body) {
                align(pixels, to: reference, direction: (cell.row - 9) * 8 + i)
            }
        }
        guard let picture = c.makeImage(), let small = context(width: 192, height: 208),
              let bytes = small.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        small.draw(picture, in: CGRect(x: 0, y: 0, width: 192, height: 208))
        let mask = withExtendedLifetime(small) {
            stride(from: 3, to: 768 * 208, by: 4).map { bytes[$0] }
        }
        guard mask.contains(where: { $0 > 128 }) else { return nil }
        return Sprite(picture: picture, mask: mask)
    }

    // Stitch the two original PNG layers along similar colours in the
    // collar. The path stays clear of the eyes and bill even in a deep nod.
    private static func align(_ pixels: UnsafeMutablePointer<UInt8>, to body: UnsafeMutablePointer<UInt8>, direction: Int) {
        // Dynamic programming finds a low-contrast seam through the neck.
        // This runs only at launch. It never adjusts the face or eye pixels.
        let nod = (6...10).contains(direction)
        let start = Int(118 * density), end = Int(168 * density)
        let count = end - start
        var prev = [Int](repeating: 0, count: count), next = prev
        var trace = [Int](repeating: 0, count: count * width)
        for x in 0..<width {
            let dx = abs(CGFloat(x) / density - 96)
            let low: CGFloat
            if !nod || dx > 34 { low = 128 }
            else if dx > 28 { low = 133 }
            else if dx > 21 { low = 144 }
            else { low = 159 }
            let preferred = nod ? min(164, max(131, 199 - 1.9 * dx)) : 133
            for j in 0..<count {
                let y = j + start
                let offset = (y * width + x) * 4
                var cost = 0
                for channel in offset..<(offset + 4) {
                    cost += abs(Int(pixels[channel]) - Int(body[channel]))
                }
                cost += Int(abs(CGFloat(y) / density - preferred) * 1.25)
                if CGFloat(y) / density < low { cost += 1500 }
                var best = j, penalty = prev[j]
                for k in max(0,j-3)...min(count-1,j+3) {
                    let p = prev[k] + abs(k-j) * 4
                    if p < penalty { best = k; penalty = p }
                }
                trace[x * count + j] = best
                next[j] = penalty + cost
            }
            swap(&prev, &next)
        }
        // Feather only the ten pixels straddling the chosen seam.
        var j = prev.indices.min(by: { prev[$0] < prev[$1] }) ?? 0
        for x in (0..<width).reversed() {
            for y in (start+j-5)..<height {
                let offset = (y * width + x) * 4
                let f = min(10, y - (start + j - 5))
                for k in offset..<(offset+4) {
                    pixels[k] = UInt8((Int(pixels[k]) * (10 - f) + Int(body[k]) * f + 5) / 10)
                }
            }
            j = trace[x * count + j]
        }
    }

    // Both palettes start from the same aligned artwork. Keep it only while
    // loading the books, so neither bird can inherit the other's colors.
    struct Originals {
        let frames: [Cell: Sprite]
    }

    static func originals(from root: URL) -> Originals? {
        let url = root.appendingPathComponent("Pets/Sanko/Poses")
        var result: [Cell: Sprite] = [:]
        for (row, strip) in Self.strips.enumerated() {
            let file = url.appendingPathComponent(strip.file).appendingPathExtension("png")
            guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
                  let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
            for col in strip.centers.indices {
                let cell = Cell(row, col)
                guard let sprite = Self.draw(cell, from: sheet, strip: strip, resting: result[Cell(0,0)]?.picture)
                    else { return nil }
                result[cell] = sprite
            }
        }
        result[.neutral] = result[Cell(0,0)]
        guard result.count == Cell.counts.reduce(0, +) else { return nil }
        return Originals(frames: result)
    }

    init?(originals: Originals) {
        var poses = [Cell: Sprite]()
        for (cell, source) in originals.frames where cell != .neutral {
            let pose: SankoPalette.Pose
            switch cell.row {
            case 1, 2: pose = .stride(facingLeft: cell.row == 2)
            case 4: pose = .front(lift: [0, 31, 61, 32, 0][cell.col])
            default: pose = .front(lift: 0)
            }
            guard let image = SankoPalette.paint(source.picture, pose: pose) else { return nil }
            poses[cell] = Sprite(picture: image, mask: source.mask)
        }
        poses[.neutral] = poses[Cell(0, 0)]
        super.init(frames: poses)
    }
}
