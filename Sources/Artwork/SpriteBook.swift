import AppKit
import ImageIO

final class SpriteBook {
    struct Sprite {
        let picture: CGImage
        let mask: [UInt8]
        let tail: Tail?
        // Convert the unflipped view coordinates to top-down mask pixels.
        func contains(_ p: CGPoint, size: CGSize) -> Bool {
            guard p.x >= 0, p.y >= 0, p.x < size.width, p.y < size.height else { return false }
            let x = min(191, Int(192 * p.x / size.width))
            let y = 207 - min(207, Int(208 * p.y / size.height))
            // A little forgiveness around thin feathers and feet.
            for j in max(0, y-4)...min(207, y+4) {
                for i in max(0, x-4)...min(191, x+4) where mask[j*192+i] > 40 { return true }
            }
            return false
        }
    }
    let frames: [Cell: Sprite]
    let hops: [Cell: Sprite]
    let sway: [Sprite]
    subscript(_ cell: Cell) -> Sprite {
        if cell.jumpTail != nil { return hops[cell]! }
        return cell.row == Cell.swayRow ? sway[cell.col] : frames[cell]!
    }

    let menuBarIcon: NSImage

    // Render for the largest Retina window at native resolution. No source
    // frame needs to be enlarged and there is no resampling during a turn.
    static let density: CGFloat = 1.75
    static let width = 336, height = 364
    static func context(width: Int, height: Int) -> CGContext? {
        CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    // Each row is already aligned to the body. Neutral aliases the first idle frame.
    static let strips: [(name: String, row: Int, count: Int)] = [
        ("idle", 0, 6), ("running-right", 1, 8), ("running-left", 2, 8), ("waving", 3, 4),
        ("jumping", 4, 5), ("tilt", 8, 3), ("look-row-9", 9, 8), ("look-row-10", 10, 8)
    ]

    init(pet: Pet, folder: URL) throws {
        let faceURL = folder.appendingPathComponent("portrait.png")
        let face = try Self.png(faceURL)
        guard face.width == face.height, face.width >= 40 else {
            throw ArtworkError(faceURL, "Expected a square portrait at least 40 pixels wide")
        }
        _ = try Self.alpha(face, width: face.width, height: face.height, url: faceURL)
        let size = NSSize(width: 20, height: 20)
        let bitmap = NSBitmapImageRep(cgImage: face)
        bitmap.size = size
        menuBarIcon = NSImage(size: size)
        menuBarIcon.addRepresentation(bitmap)
        menuBarIcon.isTemplate = false
        menuBarIcon.accessibilityDescription = pet.name

        let tails = try pet.tail?.load(in: folder) ?? [:]
        var poses = [Cell: Sprite]()
        var strips = Self.strips
        if pet.motion.verticalRun == true {
            strips.append(("running-front", Cell.frontRunRow, 8))
        }
        for strip in strips {
            let url = folder.appendingPathComponent("Poses/\(strip.name).png")
            let sheet = try Self.png(url)
            guard sheet.width == strip.count * Self.width, sheet.height == Self.height else {
                throw ArtworkError(url, "Expected \(strip.count) frames of \(Self.width) × \(Self.height)")
            }
            for col in 0..<strip.count {
                let cell = Cell(strip.row, col)
                let picture = try Self.frame(sheet, column: col, count: strip.count, url: url)
                let mask = try Self.alpha(picture, width: 192, height: 208, url: url)
                poses[cell] = Sprite(picture: picture, mask: mask, tail: tails[cell])
            }
        }
        poses[.neutral] = poses[Cell(0, 0)]
        frames = poses
        var variants = [Cell: Sprite]()
        for variant in pet.tail?.jumpTails ?? [] {
            for col in variant.columns {
                let body = poses[Cell(4, col)]!
                let key = Cell(4, col, jumpTail: variant)
                variants[key] = Sprite(picture: body.picture, mask: body.mask, tail: tails[key])
            }
        }
        hops = variants
        // The tail-only strip reuses the neutral body and its hit mask.
        let front = poses[.neutral]!
        sway = pet.tail?.hasSway == true ? (0...(2 * Cell.swayRadius)).map {
            Sprite(picture: front.picture, mask: front.mask, tail: tails[Cell(Cell.swayRow, $0)])
        } : []
    }

    static func png(_ url: URL) throws -> CGImage {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              CGImageSourceGetType(source) as String? == "public.png",
              CGImageSourceGetCount(source) == 1,
              let image = CGImageSourceCreateImageAtIndex(source, 0,
                  [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
              [.first, .last, .premultipliedFirst, .premultipliedLast].contains(image.alphaInfo) else {
            throw ArtworkError(url, "Expected a PNG with transparency")
        }
        return image
    }

    // Materialize each tile at native resolution so filtering never samples a neighbor.
    static func frame(_ image: CGImage, column: Int, count: Int, url: URL) throws -> CGImage {
        let w = image.width / count, h = image.height
        let rect = CGRect(x: w * column, y: 0, width: w, height: h)
        guard let tile = image.cropping(to: rect), let c = context(width: w, height: h) else {
            throw ArtworkError(url, "Cannot read frame \(column)")
        }
        c.interpolationQuality = .none
        c.draw(tile, in: CGRect(origin: .zero, size: rect.size))
        guard let result = c.makeImage() else { throw ArtworkError(url, "Cannot decode frame \(column)") }
        return result
    }

    static func alpha(_ image: CGImage, width: Int, height: Int, url: URL) throws -> [UInt8] {
        guard let c = context(width: width, height: height),
              let data = c.data?.assumingMemoryBound(to: UInt8.self) else {
            throw ArtworkError(url, "Cannot create hit mask")
        }
        c.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let mask = withExtendedLifetime(c) {
            stride(from: 3, to: width * height * 4, by: 4).map { data[$0] }
        }
        guard mask.contains(where: { $0 >= 128 }), mask.contains(0) else {
            throw ArtworkError(url, "Empty frame or opaque background")
        }
        return mask
    }
}
