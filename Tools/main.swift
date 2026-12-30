import AppKit
import ImageIO
import UniformTypeIdentifiers

// Draw the icon and menu artwork in a common 1024-point design space.
let output = URL(fileURLWithPath: CommandLine.arguments[1])
let iconset = URL(fileURLWithPath: CommandLine.arguments[2])
let rgb = CGColorSpaceCreateDeviceRGB()
func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 255)/255, green: CGFloat((hex >> 8) & 255)/255,
            blue: CGFloat(hex & 255)/255, alpha: alpha)
}
func load(_ path: String) -> CGImage {
    let url = URL(fileURLWithPath: path)
    let source = CGImageSourceCreateWithURL(url as CFURL, nil)!
    return CGImageSourceCreateImageAtIndex(source, 0, nil)!
}
let sanko = SankoPalette.paint(load("Tools/Art/Sanko.png"), pose: .portrait)!
let yaya = load("Tools/Art/Yaya.png")
// Use Sanko's first open-eyed pose, centered on her body and cropped above the feet.
let perchedPose = load("Resources/Pets/Sanko/Poses/idle.png")
    .cropping(to: CGRect(x: 4, y: 96, width: 360, height: 448))!
let perchedSanko = SankoPalette.paint(perchedPose, pose: .portrait)!
func bitmap(_ n: Int) -> CGContext {
    CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
              space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
func art(_ kind: String, tiny: Bool = false) -> CGImage {
    let c = bitmap(1024)
    c.interpolationQuality = .high
    c.setLineJoin(.round)
    c.setLineCap(.round)
    let app = kind == "app"
    let gray = kind == "gray"
    func tint(_ hex: Int) -> CGColor {
        color(hex)
    }
    func gradient(_ path: CGPath, _ start: CGPoint, _ end: CGPoint, _ colors: [Int]) {
        c.saveGState()
        c.addPath(path); c.clip()
        let g = CGGradient(colorsSpace: rgb, colors: colors.map(tint) as CFArray, locations: nil)!
        c.drawLinearGradient(g, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        c.restoreGState()
    }
    func stroke(_ path: CGPath, _ width: CGFloat, _ hex: Int) {
        c.setStrokeColor(tint(hex)); c.setLineWidth(width); c.addPath(path); c.strokePath()
    }
    if app {
        let bounds = CGRect(x: 76, y: 76, width: 872, height: 872)
        let tile = CGPath(roundedRect: bounds, cornerWidth: 196, cornerHeight: 196, transform: nil)
        c.saveGState()
        c.setShadow(offset: CGSize(width:0,height:-12), blur:24, color:color(0x133943,0.25))
        c.setFillColor(color(0xffffff)); c.addPath(tile); c.fillPath()
        c.restoreGState()
        gradient(tile, CGPoint(x:512,y:940), CGPoint(x:512,y:120), [0xaeeae5,0xe6fff8,0xfff2d6])
        stroke(tile, 6, 0xe5fff8)
    } else {
        c.translateBy(x: 512, y: 510)
        c.scaleBy(x: 1.19, y: 1.19)
        c.translateBy(x: -512, y: -505)
    }
    let nest = NestDrawing(c: c, tiny: tiny)
    let region = app ? CGRect(x: 144, y: 128, width: 736, height: 340)
                     : CGRect(x: 102, y: 225, width: 820, height: 380)
    let marks = nest.draw(.back, in: region)
    if app {
        let width: CGFloat = 504
        let height = width * CGFloat(perchedSanko.height) / CGFloat(perchedSanko.width)
        c.draw(perchedSanko, in: CGRect(x: marks.seat.x - width / 2, y: marks.seat.y,
                                      width: width, height: height))
    } else {
        let baseline = marks.lip.y - 24
        c.draw(yaya, in: CGRect(x:508,y:baseline+3,width:362,height:362))
        c.draw(sanko, in: CGRect(x:153,y:baseline,width:384,height:384))
    }
    nest.draw(.front, in: region)
    if gray, let p = c.data?.assumingMemoryBound(to: UInt8.self) {
        for i in stride(from: 0, to: c.bytesPerRow * c.height, by: 4) {
            let luma = (Int(p[i])*3 + Int(p[i+1])*6 + Int(p[i+2])) / 10
            let tone = UInt8((2*luma + Int(p[i+3])) / 3)
            p[i] = tone
            p[i+1] = tone
            p[i+2] = tone
        }
    }
    return c.makeImage()!
}

func png(_ image: CGImage, _ url: URL) throws {
    try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: url)
}
func reduced(_ image: CGImage, _ n: Int) -> CGImage {
    let canvas = bitmap(n)
    canvas.interpolationQuality = .high
    canvas.draw(image, in: CGRect(x:0, y:0, width:n, height:n))
    return canvas.makeImage()!
}
func playground(frontOnly: Bool) -> CGImage {
    let scale = 3
    let w = Int(NestGeometry.canvas.width) * scale
    let h = Int(NestGeometry.canvas.height) * scale
    let area = CGRect(x:0,y:0,width:w,height:h)
    let surface = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:rgb,
                            bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    let drawing = NestDrawing(c:surface, tiny:false)
    if !frontOnly { drawing.draw(.back, in:area) }
    drawing.draw(.front, in:area)
    return surface.makeImage()!
}
let main = art("app")
let small = art("app",tiny:true)
try png(playground(frontOnly:true), output.appendingPathComponent("HomeFront.png"))
try png(playground(frontOnly:false), output.appendingPathComponent("Home.png"))
try png(reduced(art("menu",tiny:true),160), output.appendingPathComponent("Nest.png"))
try png(reduced(art("gray",tiny:true),160), output.appendingPathComponent("NestHidden.png"))
// Let ImageIO choose the encoding and masks for each ICNS entry.
// The DPI distinguishes a 16 pt Retina image from a 32 pt 1x image.
let sizes = [16, 32, 128, 256, 512]
let icns = output.appendingPathComponent("DeskNest.icns")
guard let destination = CGImageDestinationCreateWithURL(
    icns as CFURL, UTType.icns.identifier as CFString, sizes.count * 2, nil
) else { fatalError("Unable to create the ICNS file") }
for base in sizes {
    for factor in [1, 2] {
        let px = base * factor
        let surface = bitmap(px)
        surface.interpolationQuality = .high
        surface.draw(base <= 32 ? small : main, in: CGRect(x: 0, y: 0, width: px, height: px))
        let rendered = surface.makeImage()!
        let rep = NSBitmapImageRep(cgImage: rendered)
        let suffix = factor == 1 ? ".png" : "@2x.png"
        let file = "icon_\(base)x\(base)" + suffix
        try rep.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(file))
        let dpi = 72 * factor
        let properties = [kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi] as CFDictionary
        CGImageDestinationAddImage(destination, rendered, properties)
    }
}
guard CGImageDestinationFinalize(destination) else { fatalError("Could not encode the ICNS file") }
