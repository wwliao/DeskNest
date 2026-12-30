// Read-only check for the extended PNG layout used by DeskNest's reference exports.
// Run with xcrun swift. No workspace files, assets or preferences are written.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data(("ERROR  " + message + "\n").utf8))
    exit(1)
}

guard CommandLine.arguments.count == 2 else {
    fail("Usage: xcrun swift check-sheet.swift <spritesheet-extended.png>")
}
let url = URL(fileURLWithPath: CommandLine.arguments[1])
guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      CGImageSourceGetType(source) as String? == UTType.png.identifier,
      CGImageSourceGetCount(source) == 1 else {
    fail("Provide one readable, single-image PNG.")
}

// The seventh slot in the first row is the neutral look.
let used = [7, 8, 8, 4, 5, 8, 6, 6, 6, 8, 8]
let width = 192, height = 208, columns = 8
guard let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      info[kCGImagePropertyPixelWidth] as? Int == width * columns,
      info[kCGImagePropertyPixelHeight] as? Int == height * used.count else {
    fail("Expected a 1536 x 2288 extended sheet. Inspect the supplied layout before mapping cells.")
}
guard let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil),
      CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else {
    fail("Could not decode the entire image.")
}

func rgba(_ row: Int, _ column: Int) -> [UInt8] {
    let rect = CGRect(x: column * width, y: row * height, width: width, height: height)
    let format = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
    guard let cell = sheet.cropping(to: rect),
          let canvas = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                 bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                 bitmapInfo: format), let data = canvas.data else {
        fail("Could not read cell (\(row), \(column)).")
    }
    canvas.setBlendMode(.copy)
    canvas.draw(cell, in: CGRect(x: 0, y: 0, width: width, height: height))
    return Array(UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self),
                                    count: width * height * 4))
}

var errors: [String] = []
var areas: [Int] = []
var idle: [UInt8] = []
for row in used.indices {
    for col in 0..<columns {
        let pixels = rgba(row, col)
        var ink = 0, area = 0
        for i in stride(from: 3, to: pixels.count, by: 4) {
            if pixels[i] > 0 { ink += 1 }
            if pixels[i] >= 128 { area += 1 }
        }
        let position = "(\(row), \(col))"
        if col >= used[row] {
            if ink != 0 { errors.append("Unexpected artwork in unused cell \(position).") }
            continue
        }
        if area == 0 { errors.append("Missing or faint artwork in cell \(position).") }
        if ink == width * height { errors.append("No transparent background in cell \(position).") }
        if row == 0 && col == 0 { idle = pixels }
        if row == 0 && col == 6 && pixels != idle {
            print("REVIEW  Neutral (0, 6) differs from idle (0, 0). Inspect both before aliasing.")
        }
        if (row == 0 && col == 0) || row >= 9 { areas.append(area) }
    }
}
if !errors.isEmpty { fail(errors.joined(separator: "\nERROR  ")) }
print("PASS  74 occupied and 14 transparent cells. Layout only.")
let delta = areas.dropFirst().map { 100 * Double($0 - areas[0]) / Double(areas[0]) }
print("Visible area change from idle, including tails and other extensions.")
for (heading, value) in delta.enumerated() {
    print(String(format: "%5.1f degrees  %+.2f%%", Double(heading) * 22.5, value))
}
