import Foundation
import ImageIO

extension Checks {
    static func checkPetPreviews(_ project: URL) throws {
        let readme = try String(contentsOf: project.appendingPathComponent("README.md"), encoding: .utf8)
        for pet in pets {
            let path = "docs/images/\(pet.id).png"
            guard pickerOrder.contains(pet.id) || readme.contains(path) else { continue }
            let url = project.appendingPathComponent(path)
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
                throw ArtworkError(url, "Missing README preview")
            }
            let width = 600, height = 273
            check(image.width == width * 2 && image.height == height * 2 &&
                  readme.contains("src=\"\(path)\" width=\"\(width)\""), "\(pet.id) uses the shared README scale")

            // Measure the standing and running poses at the README display size.
            let canvas = SpriteBook.context(width: width, height: height)!
            canvas.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            let pixels = canvas.data!.assumingMemoryBound(to: UInt8.self)
            withExtendedLifetime(canvas) {
                // Sample dark outlines against the pale background, away from both tails.
                func ink(_ x: Int, _ y: Int) -> Bool { pixels[y * canvas.bytesPerRow + x * 4 + 1] < 128 }
                let rows = (0..<height).filter { y in (128..<263).contains { ink($0, y) } }
                check(abs((rows.first ?? 0) - 43) <= 2 && abs((rows.last ?? 0) - 245) <= 2,
                      "\(pet.id) stands at the shared height and baseline")
                // The leading and trailing feet are farther apart mid-stride than in a head turn.
                let feet = (300..<488).filter { x in (230..<242).contains { ink(x, $0) } }
                check((feet.last ?? 0) - (feet.first ?? 0) > 90, "\(pet.id) runs in the right preview")
            }
        }
    }
}
