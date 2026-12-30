import CoreGraphics
import Foundation

extension Checks {
    // Follow the ivory belly up to the back instead of testing a fixed row.
    // A thin spot in this stroke made the line flicker between strides.
    private static func checkRunningOutline(_ cell: Cell, _ image: CGImage) {
        let pixels = image.dataProvider!.data! as Data
        for x in 115...143 {
            let column = cell.row == 1 ? x : image.width - 1 - x
            func offset(_ y: Int) -> Int { y * image.bytesPerRow + column * 4 }
            let belly = (268...306).first { pixels[offset($0) + 1] > 145 }
            let continuous = belly.map { edge in
                ((edge-5)..<(edge-1)).contains { y in
                    (y...y+1).allSatisfy {
                        let i = offset($0)
                        return pixels[i+3] > 230 && pixels[i] < 32
                    }
                }
            } ?? false
            check(continuous, "Sanko back needs two solid ink pixels at x=\(column) in \(cell)")
        }
    }

    static func checkSankoColors(_ book: SpriteBook) {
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

        // The patch between the wing and belly moves with each stride.
        // Inspect its interior, leaving the dark feather outlines out of the sample.
        for row in 1...2 {
            for col in 0..<8 {
                let cell = Cell(row, col)
                let image = book[cell].picture
                checkRunningOutline(cell, image)
                let pixels = image.dataProvider!.data! as Data
                let raised = col % 2 == 1
                let rows = raised ? 274...278 : (col == 0 ? 289...292 : 295...297)
                let columns = raised ? 106...122 : 108...125
                var missing = 0
                for y in rows {
                    for x in columns {
                        let column = row == 1 ? x : image.width - 1 - x
                        let i = y * image.bytesPerRow + column * 4
                        if pixels[i+3] < 240 || Int(pixels[i]) - Int(pixels[i+2]) < 30 {
                            missing += 1
                        }
                    }
                }
                check(missing == 0, "Sanko back below wing in \(cell) has \(missing) unfilled pixels")
            }
        }

        for (cell, sprite) in book.frames {
            let after = sprite.picture.dataProvider!.data! as Data
            var head = 0, wing = 0, belly = 0, cyan = 0, ink = 0
            for i in stride(from: 0, to: after.count, by: 4) {
                if after[i+3] < 245 { continue }
                let red = Int(after[i]), green = Int(after[i+1]), blue = Int(after[i+2])
                if max(red,green,blue) < 32 { ink += 1 }
                if abs(red-64) < 12 && abs(green-55) < 12 && abs(blue-70) < 12 { head += 1 }
                if abs(red-143) < 18 && abs(green-79) < 18 && abs(blue-56) < 18 { wing += 1 }
                if abs(red-245) < 12 && abs(green-237) < 12 && abs(blue-227) < 12 { belly += 1 }
                if red > 30 && red < 80 && green > 170 && blue > 190 { cyan += 1 }
            }
            check(ink > 100, "dark outlines")
            check(head > 1000 && wing > 100 && belly > 100 && cyan > 25, "Sanko palette \(cell)")
        }
        print("PASS  Sanko colors and outlines across all poses")
    }
}
