import AppKit
import ImageIO

// Hoshi shares Sanko's original poses, including the gaze seams, eye highlights,
// toe corrections and portrait crop. Only the plumage and long tail differ.
final class HoshiBook: SpriteBook {
    private let portrait: NSImage
    override var menuBarIcon: NSImage { portrait }

    init?(url: URL, originals: SankoBook.Originals) {
        let file = url.appendingPathComponent("tail.png")
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let crop = image.cropping(to: CGRect(x: 52, y: 63, width: 1510, height: 872)),
              let left = Tail(image: crop, mirrored: true),
              let right = Tail(image: crop, mirrored: false),
              let rising = Tail(image: crop, mirrored: true, dipDegrees: 14),
              let apex = Tail(image: crop, mirrored: true, dipDegrees: 26),
              let falling = Tail(image: crop, mirrored: true, dipDegrees: 12) else { return nil }
        let jump = [left, rising, apex, falling, left]

        guard let neutral = originals.frames[.neutral] else { return nil }
        let icon = SankoBook.portrait(neutral.picture)
        guard let face = (icon.representations.first as? NSBitmapImageRep)?.cgImage,
              let tinted = Self.plumage(face) else { return nil }
        let bitmap = NSBitmapImageRep(cgImage: tinted)
        bitmap.size = icon.size
        portrait = NSImage(size: icon.size)
        portrait.addRepresentation(bitmap)
        portrait.isTemplate = false
        portrait.accessibilityDescription = Pet.hoshi.id

        var poses = [Cell: Sprite]()
        for cell in Pet.hoshi.cells where cell != .neutral {
            guard let original = originals.frames[cell],
                  let picture = Self.plumage(original.picture, cell: cell),
                  let mask = Self.hitMask(picture) else { return nil }
            // A glance turns only the head. During travel the feathers trail the rump.
            let running = cell.row == 1 || cell.row == 2
            let lift: CGFloat = cell.row == 4 ? [0, 13, 32, 14, 0][cell.col] : 0
            var tail = cell.row == 2 ? right : left
            if cell.row == 4 { tail = jump[cell.col] }
            let reach: CGFloat = running ? 134 : tail.reach
            let root: CGFloat = running ? 19 : 12
            let height: CGFloat = running ? [78, 74, 71, 75][cell.col % 4] : Tail.restingSize.height
            tail.placement = CGRect(x: cell.row == 2 ? 96 + root : 96 - root - reach,
                                    y: (running ? 40 : 47) + lift - tail.rootInset, width: reach, height: height)
            poses[cell] = Sprite(picture: picture, mask: mask, tail: tail)
        }
        poses[.neutral] = poses[Cell(0, 0)]
        super.init(frames: poses)
    }

    private static func hitMask(_ image: CGImage) -> [UInt8]? {
        guard let c = context(width: 192, height: 208),
              let bytes = c.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        c.draw(image, in: CGRect(x: 0, y: 0, width: 192, height: 208))
        return withExtendedLifetime(c) {
            stride(from: 3, to: 768 * 208, by: 4).map { bytes[$0] }
        }
    }

    // Sanko's short tail is part of the original PNG. Clip it out at the
    // belly and ankles before placing Hoshi's two long feathers behind him.
    // Landmarks are in the 336 × 364 display bitmap, measured from the top.
    private static func clipBody(_ cell: Cell, on canvas: CGContext) {
        let path = CGMutablePath()
        path.addRect(CGRect(x: 0, y: 0, width: width, height: height))
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: cell.row == 2 ? CGFloat(width) - x : x, y: CGFloat(height) - y)
        }
        if cell.row == 1 || cell.row == 2 {
            path.move(to: point(30, 270))
            if cell.col % 2 == 1 {
                path.addLine(to: point(101, 270))
                path.addQuadCurve(to: point(107, 304), control: point(100, 291))
            } else if cell.col == 0 {
                path.addLine(to: point(60, 280))
                path.addLine(to: point(90, 279))
                path.addQuadCurve(to: point(96, 297), control: point(90, 293))
                path.addLine(to: point(95, 310))
            } else {
                path.addLine(to: point(55, 279))
                path.addLine(to: point(81, 277))
                path.addQuadCurve(to: point(94, 294), control: point(72, 292))
                path.addLine(to: point(96, 301))
                path.addLine(to: point(93, 310))
            }
            path.addLine(to: point(30, 310))
            path.closeSubpath()
        } else {
            // All gaze directions share the resting torso.
            typealias Ankles = (left: CGFloat, right: CGFloat, top: CGFloat)
            let anchors: [Ankles]
            switch cell.row {
            case 0: anchors = [(140,195,310), (140,195,311), (140,195,313),
                               (141,195,312), (140,195,310), (140,195,310)]
            case 3: anchors = [(140,195,310), (141,197,310), (140,196,310), (141,196,310)]
            case 4: anchors = [(142,197,311), (141,197,279), (143,196,250),
                               (141,196,278), (140,196,311)]
            case 8: anchors = [(138,195,309), (140,198,307), (138,195,308)]
            default: anchors = [(140,195,310)]
            }
            let i = cell.row == 8 ? cell.col - 1 : cell.col
            let (left, right, y) = anchors[anchors.count == 1 ? 0 : i]
            for (x, sign) in [(left, CGFloat(-1)), (right, CGFloat(1))] {
                path.move(to: point(x + sign * 25, y))
                path.addLine(to: point(x + sign * 15, y))
                path.addQuadCurve(to: point(x, y + 10), control: point(x + sign * 10, y + 7))
                path.addLine(to: point(x, y + 20))
                path.addLine(to: point(x + sign * 25, y + 20))
                path.closeSubpath()
            }
        }
        canvas.addPath(path)
        canvas.clip(using: .evenOdd)
    }

    // Median crest and wing colors across the seven painted Hoshi strips.
    // Use a single palette so changes in exposure never flash between poses.
    private static func plumage(_ source: CGImage, cell: Cell? = nil) -> CGImage? {
        let w = source.width, h = source.height
        guard let canvas = context(width: w, height: h),
              let pixels = canvas.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        if let cell { clipBody(cell, on: canvas) }
        canvas.draw(source, in: CGRect(x: 0, y: 0, width: w, height: h))
        for i in stride(from: 0, to: w * h * 4, by: 4) {
            let alpha = Int(pixels[i+3])
            if alpha == 0 { continue }
            let r = Int(pixels[i]), g = Int(pixels[i+1]), b = Int(pixels[i+2])
            // Leave the pupils, reflections, eye rings, bill and ink alone.
            if max(r, g, b) <= 32 || g > 2 * r || max(r, g, b) - min(r, g, b) < 10 { continue }
            let color: (Int, Int, Int), weight: Int, shade: Int
            if b > max(r, g) + 10 {
                color = (61, 41, 60)
                weight = min(100, (b - max(r, g) - 10) * 4, min(r, g) * 4)
                shade = (g - 35) / 2
            } else if r > max(g, b) && 2 * r > 3 * g {
                color = (128, 76, 95)
                weight = min(100, (r - max(g, b)) * 2, (2 * r - 3 * g) * 2)
                shade = (r - 151) / 2
            } else { continue }
            // Preserve the source alpha and soften the transition into the outline.
            func mix(_ component: Int, _ target: Int) -> UInt8 {
                let tone = max(0, target + shade) * alpha / 255
                return UInt8(min(alpha, (component * (100 - weight) + tone * weight) / 100))
            }
            pixels[i] = mix(r, color.0)
            pixels[i+1] = mix(g, color.1)
            pixels[i+2] = mix(b, color.2)
        }
        return canvas.makeImage()
    }
}
