// Renders the actual three desktop layers and a timed, single-pet Relax demo.
// No running app, settings, login registration or window server is required.
import AppKit
import ImageIO
import UniformTypeIdentifiers

@main struct Preview {
    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1])
        let dest = URL(fileURLWithPath: CommandLine.arguments[2])
        let display = CGRect(x:0, y:0, width:1200, height:800)
        let pets = try Pet.catalog(in: root)
        let nest = Nest(preferences: nil, pets: pets, screens: [display], now: 0)
        func load(_ file: String) -> CGImage {
            let src = CGImageSourceCreateWithURL(root.appendingPathComponent(file) as CFURL,nil)!
            return CGImageSourceCreateImageAtIndex(src,0,nil)!
        }
        let back = load("Home.png"), front = load("HomeFront.png")
        let height=410
        let colors = CGColorSpaceCreateDeviceRGB()
        func render(_ sprite: SpriteBook.Sprite, _ size: CGSize) -> CGImage {
            // Keep the same scale and leave room on both sides for the long tail.
            let width = sprite.tail != nil && size == PetSize.large.dimensions ? 480 : 356
            let c = CGContext(data:nil, width:width, height:height, bitsPerComponent:8, bytesPerRow:0,
                              space:colors, bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.interpolationQuality = .high
            let gradient = CGGradient(colorsSpace:colors,colors:[CGColor(red:0.815,green:0.939,blue:0.942,alpha:1),
                CGColor(red:1,green:0.955,blue:0.852,alpha:1)] as CFArray,locations:nil)!
            c.drawLinearGradient(gradient,start:CGPoint(x:110, y:410), end:CGPoint(x:170,y:0),options:[.drawsBeforeStartLocation, .drawsAfterEndLocation])
            c.scaleBy(x:2,y:2)
            c.translateBy(x:CGFloat(width)/4 - nest.homeFrame.midX, y:12)
            let point = nest.model!.center
            let frame = CGRect(x:(point.x-size.width/2).rounded(),y:(point.y-size.height/2).rounded(),
                               width:size.width,height:size.height)
            c.draw(back,in:nest.homeFrame)
            sprite.draw(in: frame, on: c)
            c.draw(front,in:nest.homeFrame)
            return c.makeImage()!
        }
        var samples: [(Int,CGImage)] = []
        for (index,pet) in pets.enumerated() {
            let b = try pet.load(from: root)
            try ReadmeMedia.write(pet: pet, book: b, nest: (back, front), to: dest)
            let t = Double(index)*35
            nest.select(pet, now:t)
            for size in PetSize.allCases {
                nest.resize(size, now:t)
                let img=render(b[.neutral], size.dimensions)
                let file=dest.appendingPathComponent(pet.id+"-"+size.rawValue+".png")
                try NSBitmapImageRep(cgImage:img).representation(using:.png,properties:[:])!.write(to:file)
            }
            nest.resize(.medium, now:t)
            nest.setMode(.relax,now:t)
            // Show seven seconds around a real wave at the normal Relax frame rate.
            let frames = (0..<(35 * 30)).map { i -> Cell in
                nest.tick(now:t+Double(i)/30,cursor:.zero)
                return nest.model!.cell
            }
            guard let wave = frames.firstIndex(of: Cell(3, 0)) else {
                fatalError("No Relax wave for \(pet.id)")
            }
            func resting(_ cell: Cell) -> Bool { cell.row == 0 && cell.col >= 4 }
            let start = (0...(frames.count-210)).first { i in
                (30...150).contains(wave-i) && resting(frames[i]) && resting(frames[i+209])
            } ?? max(0, min(wave-90, frames.count-210))
            var previous:Cell?
            for (i, cell) in frames[start..<(start+210)].enumerated() {
                if cell != previous {
                    samples.append((index*210+i,render(b[cell],nest.size.dimensions)))
                    previous=cell
                }
            }
        }
        writeGIF(samples, totalTicks: 210 * pets.count, to: dest.appendingPathComponent("DeskNest.gif"))
    }

    // Each sample starts at its 30 Hz tick. Round cumulative time to GIF centiseconds.
    static func writeGIF(_ samples: [(Int, CGImage)], totalTicks: Int, to url: URL) {
        let out=CGImageDestinationCreateWithURL(url as CFURL,UTType.gif.identifier as CFString,samples.count,nil)!
        CGImageDestinationSetProperties(out,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
        let ticks = samples.map { $0.0 } + [totalTicks]
        for i in 0..<samples.count {
            let delay = (round(Double(ticks[i+1])*100/30)-round(Double(ticks[i])*100/30))/100
            CGImageDestinationAddImage(out,samples[i].1,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:delay]] as CFDictionary)
        }
        precondition(CGImageDestinationFinalize(out))
    }
}
