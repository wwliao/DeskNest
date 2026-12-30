import Accelerate
import AppKit
import ImageIO

class SpriteBook {
    struct Sprite {
        let picture: CGImage
        let mask: [UInt8]
        var tail: Tail?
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
    subscript(_ cell: Cell) -> Sprite { frames[cell]! }

    init(frames: [Cell: Sprite]) { self.frames = frames }
    var menuBarIcon: NSImage { preconditionFailure("Missing portrait renderer") }

    // Render for the largest Retina window at native resolution. No source
    // frame needs to be enlarged and there is no resampling during a turn.
    static let density: CGFloat = 1.75
    static let width = 336, height = 364
    static func context(width: Int, height: Int) -> CGContext? {
        CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    // Resample once in premultiplied RGBA, using Lanczos at launch.
    // Integer placement avoids a second filter on the feather outlines.
    static func place(_ frame: CGImage, in c: CGContext, rect: CGRect, mirrored: Bool) -> Bool {
        let w = Int((rect.width * density).rounded()), h = Int((rect.height * density).rounded())
        guard let src = context(width: frame.width, height: frame.height),
              let dst = context(width: w, height: h),
              let input = src.data, let output = dst.data else { return false }
        src.draw(frame, in: CGRect(x: 0, y: 0, width: frame.width, height: frame.height))
        var source = vImage_Buffer(data: input, height: UInt(frame.height), width: UInt(frame.width), rowBytes: src.bytesPerRow)
        var target = vImage_Buffer(data: output, height: UInt(h), width: UInt(w), rowBytes: dst.bytesPerRow)
        let result = withExtendedLifetime(src) {
            vImageScale_ARGB8888(&source, &target, nil, vImage_Flags(kvImageHighQualityResampling))
        }
        guard result == kvImageNoError, let scaled = dst.makeImage() else { return false }
        c.saveGState()
        defer { c.restoreGState() }
        if mirrored {
            c.translateBy(x: CGFloat(width), y: 0)
            c.scaleBy(x: -1, y: 1)
        }
        let x = (rect.midX * density - CGFloat(w) / 2).rounded()
        let y = (rect.midY * density - CGFloat(h) / 2).rounded()
        c.draw(scaled, in: CGRect(x: x, y: y, width: CGFloat(w), height: CGFloat(h)))
        return true
    }

}
