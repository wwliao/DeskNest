import Foundation
import CoreGraphics

// A strip may override the resting layer. A null entry hides it for that frame.
struct TailPlan: Decodable {
    struct Placement: Decodable {
        let image: Int
        let rect: [CGFloat]?
    }
    let count: Int
    let rest: Placement?
    let strips: [String: [Placement?]]

    func hasJumpTail(_ variant: Cell.JumpTail) -> Bool { strips[variant.rawValue] != nil }
    var hasSway: Bool { strips["sway"] != nil }

    func apply(to frames: inout [Cell: SpriteBook.Sprite], in folder: URL) throws {
        let url = folder.appendingPathComponent("tail.png")
        let sheet = try SpriteBook.png(url)
        var layout = SpriteBook.strips.map { strip in
            (name: strip.name, cells: (0..<strip.count).map { Cell(strip.row, $0) })
        }
        for variant in Cell.JumpTail.allCases where hasJumpTail(variant) {
            layout.append((variant.rawValue, variant.columns.map { Cell(4, $0, jumpTail: variant) }))
        }
        if hasSway {
            layout.append(("sway", (0...(2 * Cell.swayRadius)).map { Cell(Cell.swayRow, $0) }))
        }
        guard count > 0, count <= layout.reduce(0, { $0 + $1.cells.count }), sheet.width % count == 0,
              Set(strips.keys).isSubset(of: layout.map(\.name)) else {
            throw ArtworkError(url, "Invalid tail strip or frame count")
        }
        let images = try (0..<count).map { index -> (CGImage, [UInt8]) in
            let tile = try SpriteBook.frame(sheet, column: index, count: count, url: url)
            let mask = try SpriteBook.alpha(tile, width: tile.width, height: tile.height, url: url)
            return (tile, mask)
        }
        func layer(_ placement: Placement, strip: String, column: Int) throws -> Tail {
            let box = placement.rect ?? [0, 0, 192, 208]
            guard box.count == 4, images.indices.contains(placement.image) else {
                throw ArtworkError(url, "Invalid tail reference in \(strip) column \(column)")
            }
            let rect = CGRect(x: box[0], y: box[1], width: box[2], height: box[3])
            let (picture, mask) = images[placement.image]
            let body = CGRect(x: 0, y: 0, width: 192, height: 208)
            guard box[2] > 0, box[3] > 0, body.intersects(rect),
                  body.insetBy(dx: -64, dy: 0).contains(rect),
                  CGFloat(picture.width) >= rect.width * SpriteBook.density,
                  CGFloat(picture.height) >= rect.height * SpriteBook.density else {
                throw ArtworkError(url, "Unreachable or undersized tail in \(strip) column \(column)")
            }
            return Tail(picture: picture, placement: rect, mask: mask)
        }

        for strip in layout {
            var placements = strips[strip.name] ?? Array(repeating: rest, count: strip.cells.count)
            // The two steps of a side run can share the same tail cycle.
            if (strip.name == "running-left" || strip.name == "running-right") && placements.count == 4 {
                placements += placements
            }
            guard placements.count == strip.cells.count else {
                throw ArtworkError(url, "Wrong number of placements for \(strip.name)")
            }
            for (column, cell) in strip.cells.enumerated() {
                let body = frames[cell.body]!
                let tail = try placements[column].map { try layer($0, strip: strip.name, column: column) }
                frames[cell] = SpriteBook.Sprite(picture: body.picture, mask: body.mask, tail: tail)
            }
        }
    }
}

struct Tail {
    let picture: CGImage
    let placement: CGRect
    let mask: [UInt8]

    // Foreshorten the feathers against a display edge. Keep the root fixed.
    func frame(in body: CGRect, screen: CGRect = .infinite) -> CGRect {
        let scale = body.height / 208
        let rect = placement.applying(CGAffineTransform(scaleX: scale, y: scale))
            .offsetBy(dx: body.minX, dy: body.minY)
        return rect.intersection(screen)
    }

    func contains(_ point: CGPoint, in rect: CGRect) -> Bool {
        guard rect.contains(point) else { return false }
        let x = min(picture.width - 1, Int((point.x - rect.minX) * CGFloat(picture.width) / rect.width))
        let y = min(picture.height - 1, Int((point.y - rect.minY) * CGFloat(picture.height) / rect.height))
        return mask[(picture.height - 1 - y) * picture.width + x] > 40
    }
}

extension SpriteBook.Sprite {
    // Keep the panel centered on the body so dragging never shifts the feet.
    func panelFrame(for body: CGRect) -> CGRect {
        guard let tail, tail.placement.minX < 0 || tail.placement.maxX > 192 else { return body }
        return body.insetBy(dx: -body.width / 3, dy: 0)
    }

    func draw(in body: CGRect, on c: CGContext, screen: CGRect = .infinite) {
        if let tail {
            c.draw(tail.picture, in: tail.frame(in: body, screen: screen))
        }
        c.draw(picture, in: body)
    }
}
