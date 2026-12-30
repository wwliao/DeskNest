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
            check(image.width == 800 && image.height == 364 &&
                  readme.contains("src=\"\(path)\" width=\"400\""), "\(pet.id) uses the shared README scale")

            let canvas = SpriteBook.context(width: image.width, height: image.height)!
            canvas.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            let pixels = canvas.data!.assumingMemoryBound(to: UInt8.self)
            withExtendedLifetime(canvas) {
                // Sample dark outlines against the pale background, away from both tails.
                func ink(_ x: Int, _ y: Int) -> Bool { pixels[y * canvas.bytesPerRow + x * 4 + 1] < 128 }
                let rows = (0..<image.height).filter { y in (170..<350).contains { ink($0, y) } }
                check(abs((rows.first ?? 0) - 57) <= 2 && abs((rows.last ?? 0) - 327) <= 2,
                      "\(pet.id) stands at the shared height and baseline")
                // The leading and trailing feet are farther apart mid-stride than in a head turn.
                let feet = (400..<650).filter { x in (306..<322).contains { ink(x, $0) } }
                check((feet.last ?? 0) - (feet.first ?? 0) > 120, "\(pet.id) runs in the right preview")
            }
        }
    }
}
