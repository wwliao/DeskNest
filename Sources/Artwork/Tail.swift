import CoreGraphics

// Coordinates are relative to the body, in the same 192 × 208 units as the
// pose strips. The tail can extend beyond that canvas without changing the
// bird's size, hit mask, perch, pointer bearing or Follow distances.
struct Tail {
    let picture: CGImage
    var placement: CGRect = .zero
    private let mask: [UInt8]
    private static let width = 144, height = 84

    static let restingSize = CGSize(width: 114, height: 71)
    let reach: CGFloat
    let rootInset: CGFloat

    init?(image: CGImage, mirrored: Bool, dipDegrees: CGFloat = 0) {
        let w = Self.width * 2, h = Self.height * 2
        guard image.width >= w, image.height >= h,
              let canvas = SpriteBook.context(width: w, height: h) else { return nil }
        if mirrored {
            canvas.translateBy(x: CGFloat(w), y: 0)
            canvas.scaleBy(x: -1, y: 1)
        }
        // Rotate the pair as one rigid layer around its root. Allow the
        // tips to extend sideways as they lower. The mask follows the turn.
        let size = Self.restingSize
        let dip = dipDegrees * .pi / 180
        reach = ceil(size.width * cos(dip) + size.height * sin(dip))
        // Both tips must stay inside the bitmap even near horizontal.
        rootInset = ceil(72 * sin(dip))
        canvas.scaleBy(x: CGFloat(w) / reach, y: CGFloat(h) / size.height)
        canvas.translateBy(x: 0, y: rootInset)
        canvas.rotate(by: -dip)
        canvas.interpolationQuality = .high
        canvas.draw(image, in: CGRect(origin: .zero, size: size))
        guard let rendered = canvas.makeImage() else { return nil }
        picture = rendered
        guard let c = SpriteBook.context(width: Self.width, height: Self.height),
              let data = c.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        c.draw(rendered, in: CGRect(x: 0, y: 0, width: Self.width, height: Self.height))
        mask = withExtendedLifetime(c) {
            stride(from: 3, to: Self.width * Self.height * 4, by: 4).map { data[$0] }
        }
        guard mask.contains(where: { $0 >= 128 }) else { return nil }
    }

    // Foreshorten the feathers against a display edge. Keep the root fixed.
    func frame(in body: CGRect, screen: CGRect = .infinite) -> CGRect {
        let scale = body.height / 208
        let rect = placement.applying(CGAffineTransform(scaleX: scale, y: scale))
            .offsetBy(dx: body.minX, dy: body.minY)
        return rect.intersection(screen)
    }

    func contains(_ point: CGPoint, in rect: CGRect) -> Bool {
        guard rect.contains(point) else { return false }
        let x = min(Self.width - 1, Int((point.x - rect.minX) * CGFloat(Self.width) / rect.width))
        let y = min(Self.height - 1, Int((point.y - rect.minY) * CGFloat(Self.height) / rect.height))
        return mask[(Self.height - 1 - y) * Self.width + x] > 40
    }
}

extension SpriteBook.Sprite {
    // Keep the panel centered on the body so dragging never shifts the feet.
    func panelFrame(for body: CGRect) -> CGRect {
        guard tail != nil else { return body }
        return body.insetBy(dx: -body.width / 3, dy: 0)
    }

    func draw(in body: CGRect, on c: CGContext) {
        if let tail {
            c.draw(tail.picture, in: tail.frame(in: body))
        }
        c.draw(picture, in: body)
    }
}
