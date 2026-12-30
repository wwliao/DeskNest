import AppKit
import ImageIO

final class YayaBook: SpriteBook {
    // The status item uses a square close-up of the stationary PNG.
    // Crop in source pixels, then follow the cheeks above the wings.
    override var menuBarIcon: NSImage {
        let portrait = self[.neutral].picture
        let crop = CGRect(x: 90, y: 36, width: 154, height: 154)
        let size = NSSize(width: 20, height: 20)
        guard let face = portrait.cropping(to: crop),
              let canvas = Self.context(width: face.width, height: face.height) else {
            return NSImage(size: size)
        }
        let bounds = CGRect(origin: .zero, size: crop.size)
        canvas.clear(bounds)
        canvas.move(to: CGPoint(x: 0, y: 30))
        canvas.addLine(to: CGPoint(x: 22, y: 30))
        canvas.addCurve(to: CGPoint(x: 78, y: 10),
                        control1: CGPoint(x: 37, y: 23), control2: CGPoint(x: 56, y: 10))
        canvas.addCurve(to: CGPoint(x: 135, y: 30),
                        control1: CGPoint(x: 100, y: 10), control2: CGPoint(x: 120, y: 23))
        canvas.addLine(to: CGPoint(x: 154, y: 30))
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
        icon.accessibilityDescription = "Yaya"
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
        init(_ file: String, _ centers: [CGFloat], _ floor: CGFloat, _ scale: CGFloat) {
            self.file = file
            self.centers = centers
            self.floor = floor
            self.scale = scale
        }
    }
    // Centers are measured on the lower body. The run is centered on
    // the walking cycle, before the yellow-tipped tail is composited.
    private static let run = Strip("running-right", [138, 415, 686, 960.5, 1226, 1500.5, 1772, 2046.5], 523, 171/340)
    private static let strips = [
        Strip("idle", [180, 543, 904.5, 1268, 1629.5, 1992], 628, 171/526),
        run, run,
        // Anchor the raised-wing poses to the feet so the body stays on its perch.
        Strip("waving", [271, 814, 1356, 1899], 689, 169/635),
        Strip("jumping", [227, 658, 1084, 1510.5, 1941.5], 642, 164/520),
        Strip("failed", [136, 408, 680, 951, 1223, 1494, 1765, 2037], 558, 166/383),
        Strip("waiting", [182, 548, 913, 1272, 1628, 1990], 629, 172/537),
        Strip("running", [181, 543, 906.5, 1267.5, 1630, 1991.5], 625, 169/528),
        Strip("review", [181, 542.5, 905, 1267, 1629.5, 1991], 624, 170/537),
        Strip("look-row-9", [145.5, 416, 686, 956, 1225.5, 1494, 1764, 2034.5], 562, 0.433),
        Strip("look-row-10", [151.5, 421, 689, 955.5, 1223, 1491, 1758, 2026], 565, 0.433)
    ]

    // Scale matching excludes the tail so a profile can expose more
    // feathers without making the parrot's chest and head smaller.
    private static let turns: [CGFloat] = [
        0.429, 0.430, 0.432, 0.430, 0.429, 0.433, 0.441, 0.444,
        0.434, 0.433, 0.433, 0.429, 0.426, 0.428, 0.428, 0.428
    ]

    // The tail is a separate, original PNG. Rotate it around the rump
    // and draw behind the bird only when the profile exposes it.
    private static func addTail(_ tail: CGImage, for cell: Cell, in c: CGContext) {
        let x: CGFloat, top: CGFloat, angle: CGFloat, mirror: Bool
        switch cell.row {
        case 1, 2:
            x = 102
            top = 128
            angle = [2, 4, 3, 1][cell.col % 4]
            mirror = cell.row == 1
        case 9, 10:
            let reach: [CGFloat] = [0,0,10,21,28,14,0,0, 0,0,0,14,28,21,10,0]
            let amount = reach[(cell.row - 9) * 8 + cell.col]
            guard amount > 0 else { return }
            x = 72 + amount
            top = 111
            angle = 11
            mirror = cell.row == 9
        default: return
        }
        c.saveGState()
        defer { c.restoreGState() }
        c.setBlendMode(.destinationOver)
        c.interpolationQuality = .high
        c.scaleBy(x: density, y: density)
        if mirror {
            c.translateBy(x: 192, y: 0)
            c.scaleBy(x: -1, y: 1)
        }
        c.translateBy(x: x, y: 208 - top)
        c.rotate(by: -angle * .pi / 180)
        let h = CGFloat(tail.height) * 82 / CGFloat(tail.width)
        c.draw(tail, in: CGRect(x: 0, y: -h, width: 82, height: h))
    }

    private static func draw(_ cell: Cell, from sheet: CGImage, strip: Strip,
                             resting: CGImage?, tail: CGImage?) -> Sprite? {
        let i = cell.col
        let centers = strip.centers
        let x = centers[i]
        let left = i == 0 ? 0 : Int((x + centers[i-1]) / 2)
        let right = i+1 == centers.count ? sheet.width : Int((x + centers[i+1]) / 2)
        let bounds = CGRect(x: left, y: 0, width: right-left, height: sheet.height)
        guard let frame = sheet.cropping(to: bounds), let c = context(width: width, height: height) else { return nil }
        let scale = cell.row >= 9 ? turns[(cell.row - 9) * 8 + i] : strip.scale
        let anchor = strip.floor
        // Keep one scale throughout each action, including airborne poses.
        guard scale * density <= 1 else { return nil }
        let dest = CGRect(x: 96 - (x - CGFloat(left)) * scale,
                          y: 208 - 197 - (CGFloat(frame.height) - anchor) * scale,
                          width: CGFloat(frame.width) * scale, height: CGFloat(frame.height) * scale)
        guard place(frame, in: c, rect: dest, mirrored: cell.row == 2) else { return nil }
        guard let pixels = c.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        if cell.row >= 9 {
            guard let resting, let body = context(width: width, height: height),
                  let reference = body.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
            body.draw(resting, in: CGRect(x: 0, y: 0, width: width, height: height))
            withExtendedLifetime(body) {
                registerTorso(pixels, resting: reference)
            }
        }
        if let tail { addTail(tail, for: cell, in: c) }
        guard let picture = c.makeImage(), let small = context(width: 192, height: 208),
              let bytes = small.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        small.draw(picture, in: CGRect(x: 0, y: 0, width: 192, height: 208))
        let mask = withExtendedLifetime(small) {
            stride(from: 3, to: 768 * 208, by: 4).map { bytes[$0] }
        }
        guard mask.contains(where: { $0 > 128 }) else { return nil }
        return Sprite(picture: picture, mask: mask)
    }

    // All turns hold the same perch. Keep the whole head and the tip
    // of the hooked beak above the transition at the lower breast.
    private static func registerTorso(_ pose: UnsafeMutablePointer<UInt8>,
                                      resting: UnsafePointer<UInt8>) {
        let start = Int(130 * density), end = Int(143 * density)
        for y in start..<end {
            let a = y - start, b = end - y
            for i in (y * width * 4)..<((y + 1) * width * 4) {
                pose[i] = UInt8((Int(pose[i]) * b + Int(resting[i]) * a + (a+b)/2) / (a+b))
            }
        }
        let offset = end * width * 4
        (pose + offset).update(from: resting + offset, count: height * width * 4 - offset)
    }

    init?(url: URL, includeTail: Bool = true) {
        func load(_ name: String) -> CGImage? {
            let file = url.appendingPathComponent(name).appendingPathExtension("png")
            guard let src = CGImageSourceCreateWithURL(file as CFURL, nil) else { return nil }
            return CGImageSourceCreateImageAtIndex(src, 0, nil)
        }
        guard let tailImage = load("tail"),
              let tail = tailImage.cropping(to: CGRect(x: 321, y: 74, width: 1115, height: 720)) else { return nil }
        var result: [Cell: Sprite] = [:]
        for (row, strip) in Self.strips.enumerated() {
            guard let sheet = load(strip.file) else { return nil }
            for col in strip.centers.indices {
                let cell = Cell(row, col)
                guard let sprite = Self.draw(cell, from: sheet, strip: strip,
                                             resting: result[Cell(0,0)]?.picture,
                                             tail: includeTail ? tail : nil) else { return nil }
                result[cell] = sprite
            }
        }
        result[.neutral] = result[Cell(0,0)]
        guard result.count == Cell.counts.reduce(0, +) else { return nil }
        super.init(frames: result)
    }
}
