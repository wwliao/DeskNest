import CoreGraphics

// The app and the icon generator use the same colors sampled from Sanko's
// painted front and side views. Apply them after alignment, once at load time.
enum SankoPalette {
    private typealias RGB = SIMD3<Double>
    private static let head = RGB(64, 55, 70)
    private static let wing = RGB(143, 79, 56)
    private static let tail = RGB(104, 57, 48)
    private static let belly = RGB(245, 237, 227)

    enum Pose {
        case portrait  // Icon sources end above the tail.
        case front(lift: Int)
        case stride(facingLeft: Bool)

        // The original crest and tail are both indigo. Separate them in the
        // aligned 336 × 364 bitmap, following the rump during travel and jumps.
        fileprivate var featherRows: Int {
            switch self {
            case .portrait: return .max
            case .front(let lift): return 329 - lift
            case .stride: return 311
            }
        }

        fileprivate func isTail(x: Int, y: Int) -> Bool {
            switch self {
            case .portrait: return false
            case .front(let lift): return y + lift >= 306
            case .stride(let left):
                let rear = left ? x : 335 - x
                return y > 253 && rear > 175 && (y < 299 || rear > 240)
            }
        }
    }

    private static func unit(_ value: Double) -> Double { min(1, max(0, value)) }

    static func paint(_ image: CGImage, pose: Pose) -> CGImage? {
        let w = image.width, h = image.height
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let pixels = c.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        c.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        let profile: Bool
        if case .stride = pose { profile = true } else { profile = false }
        let wingRed = profile ? 146.0 : 158.0
        let cream = profile ? RGB(252, 236, 213) : RGB(253, 233, 203)
        // Stop above the toes, including when they lift off the ground.
        let rows = min(h, pose.featherRows)
        for offset in stride(from: 0, to: w * rows * 4, by: 4) {
            let alpha = Double(pixels[offset + 3]) / 255
            guard alpha >= 0.1 else { continue }
            let source = RGB(Double(pixels[offset]), Double(pixels[offset+1]), Double(pixels[offset+2])) / alpha
            let r = source.x, g = source.y, b = source.z
            // Leave the black ink, pupils, catchlights and neutral feet alone.
            guard max(r, g, b) > 34, min(r, g, b) <= 235 else { continue }
            let tint: RGB, weight: Double
            if min(g, b) > max(30, r * 1.45) {
                // Soften the cyan of the eye rings and bill without changing their edges.
                tint = RGB(52 * unit(max(g, b) / 245) + r * 0.7, g * 0.93, b * 0.97)
                weight = unit((min(g, b) - r) / 160)
            } else if b - max(r, g) >= 18 && min(r, g) > 5 {
                let index = offset / 4
                let feather = pose.isTail(x: index % w, y: index / w)
                let ink = unit(b / (profile && !feather ? 79 : 83))
                let light = 0.3 * r + 0.6 * g + 0.1 * b
                let shade = (light - (profile ? 36 : 40) * ink) * 0.65
                tint = (feather ? tail : head) * ink + RGB(repeating: shade)
                weight = unit((b - max(r, g) - 8) / 22)
            } else if r > g * 1.4 && r > b * 1.5 {
                let ink = unit(r / (wingRed * 0.98))
                tint = wing * ink + RGB(repeating: (r - wingRed * ink) * 0.65)
                weight = unit((r - max(g, b)) / 43)
            } else if g > 0.76 * r && r > b && b > 0.5 * r && r > 75 {
                let ink = unit(r / 245)
                tint = belly * ink + (source - cream * ink) * 0.58
                weight = unit((r - b) / 15) * unit((r - 75) / 80)
            } else { continue }
            let result = source + (tint - source) * weight
            for channel in 0..<3 {
                let value = alpha * min(255, max(0, result[channel]))
                pixels[offset + channel] = UInt8(value.rounded())
            }
        }
        return c.makeImage()
    }
}
