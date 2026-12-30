import CoreGraphics
import Foundation

extension Checks {
    static func checkSankoColors(_ book: SpriteBook, root: URL) {
        // Native top-down pixels from the approved front and left-facing poses.
        func sample(_ cell: Cell, _ x: Int, _ y: Int, _ expected: (Int, Int, Int), _ label: String) {
            let image = book[cell].picture
            let pixels = image.dataProvider!.data! as Data
            let i = y * image.bytesPerRow + x * 4
            let error = max(abs(Int(pixels[i]) - expected.0), abs(Int(pixels[i+1]) - expected.1),
                            abs(Int(pixels[i+2]) - expected.2))
            check(pixels[i+3] > 240 && error < 14, "Sanko \(label) in \(cell)")
        }
        sample(.neutral, 162, 134, (64,55,70), "matte crest")
        sample(.neutral, 103, 237, (143,79,56), "chestnut wing")
        sample(.neutral, 173, 295, (245,237,227), "ivory belly")
        sample(.neutral, 117, 177, (51,225,241), "turquoise ring")
        sample(.neutral, 168, 190, (52,227,242), "turquoise bill")
        sample(.neutral, 132, 320, (104,57,48), "short tail")
        sample(Cell(2,0), 263, 296, (104,57,48), "left stride tail")
        sample(Cell(1,0), 72, 296, (104,57,48), "right stride tail")

        let originals = SankoBook.originals(from: root)!
        for (cell, sprite) in book.frames {
            let original = originals.frames[cell]!
            check(sprite.mask == original.mask, "Sanko hit mask \(cell)")
            let before = original.picture.dataProvider!.data! as Data
            let after = sprite.picture.dataProvider!.data! as Data
            check(before.count == after.count, "Sanko bitmap size \(cell)")
            let lastRow = sprite.mask.lastIndex(where: { $0 > 128 })! / 192
            let toes = Int(CGFloat(lastRow - 5) * SpriteBook.density) * sprite.picture.bytesPerRow
            var intact = true, feet = true, head = 0, wing = 0, belly = 0, cyan = 0
            for i in stride(from: 0, to: before.count, by: 4) {
                if before[i+3] != after[i+3] { intact = false }
                // RGB is undefined where the resampled PNG is fully transparent.
                if i >= toes && before[i+3] > 0 && before[i..<(i+3)] != after[i..<(i+3)] { feet = false }
                if before[i+3] < 245 { continue }
                let r = Int(before[i]), g = Int(before[i+1]), b = Int(before[i+2])
                if max(r,g,b) < 32 || min(r,g,b) > 235 {
                    if before[i] != after[i] || before[i+1] != after[i+1] || before[i+2] != after[i+2] {
                        intact = false
                    }
                }
                let red = Int(after[i]), green = Int(after[i+1]), blue = Int(after[i+2])
                if abs(red-64) < 12 && abs(green-55) < 12 && abs(blue-70) < 12 { head += 1 }
                if abs(red-143) < 18 && abs(green-79) < 18 && abs(blue-56) < 18 { wing += 1 }
                if abs(red-245) < 12 && abs(green-237) < 12 && abs(blue-227) < 12 { belly += 1 }
                if red > 30 && red < 80 && green > 170 && blue > 190 { cyan += 1 }
            }
            check(feet, "Sanko toes stay unchanged \(cell)")
            check(intact, "Sanko silhouette, ink and catchlights \(cell)")
            check(head > 1000 && wing > 100 && belly > 100 && cyan > 25, "Sanko palette \(cell)")
        }
        print("PASS  Sanko colors, silhouette and eye highlights across all poses")
    }
}
