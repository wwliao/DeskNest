import CoreGraphics

// Original stylized nest, front view, slightly above the rim. Each section is
// one editable contour. Pairs are lines, four values a quadratic, six a cubic.
struct NestDrawing {
    typealias G = NestGeometry
    enum Layer { case back, front }
    struct Anchors { let seat, lip, sprig: CGPoint; let outer: CGRect }
    let c: CGContext
    let tiny: Bool
    let ink = 0x26140e
    let seam = 0x582815

    func contour(_ origin: CGPoint, _ segments: [[CGFloat]]) -> CGPath {
        let p = CGMutablePath()
        p.move(to: origin)
        for v in segments {
            func pt(_ i: Int) -> CGPoint { CGPoint(x: v[i], y: v[i+1]) }
            switch v.count {
            case 2: p.addLine(to: pt(0))
            case 4: p.addQuadCurve(to: pt(2), control: pt(0))
            case 6: p.addCurve(to: pt(4), control1: pt(0), control2: pt(2))
            default: preconditionFailure("Bad path command")
            }
        }
        return p
    }
    func line(_ x: CGFloat, _ y: CGFloat, _ segments: [[CGFloat]], _ width: CGFloat, _ hex: Int) {
        c.setStrokeColor(color(hex))
        c.setLineWidth(width)
        c.addPath(contour(CGPoint(x:x,y:y), segments))
        c.strokePath()
    }
    func paint(_ path: CGPath, _ top: Int, _ bottom: Int, _ width: CGFloat = 2.2, _ edge: Int = 0x402010) {
        let r = path.boundingBoxOfPath
        c.saveGState()
        c.addPath(path)
        c.closePath()
        c.clip()
        let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [color(top),color(bottom)] as CFArray, locations: nil)!
        c.drawLinearGradient(g, start: CGPoint(x:r.midX,y:r.minY), end: CGPoint(x:r.midX,y:r.maxY), options:[])
        c.restoreGState()
        c.setStrokeColor(color(edge))
        c.setLineWidth(width)
        c.addPath(path)
        c.closePath()
        c.strokePath()
    }
    func leaf(_ base: CGPoint, tip: CGPoint, curve: CGFloat, top: Int, bottom: Int) {
        let dx = tip.x-base.x, dy = tip.y-base.y
        let scale = curve/hypot(dx,dy)
        let nx = -dy*scale, ny = dx*scale
        let blade = contour(base,[
            [base.x+dx*0.24+nx,base.y+dy*0.24+ny,tip.x-dx*0.34+nx,tip.y-dy*0.34+ny,tip.x,tip.y],
            [tip.x-dx*0.26-nx,tip.y-dy*0.26-ny,base.x+dx*0.12-nx,base.y+dy*0.12-ny,base.x,base.y]])
        paint(blade,top,bottom,tiny ? 4 : 2.8,0x172415)
        if !tiny {
            line(base.x,base.y,[[base.x+dx*0.3-nx*0.12,base.y+dy*0.3-ny*0.12,
                                  base.x+dx*0.68,base.y+dy*0.68]],1.8,0x244917)
        }
    }
    func back() {
        // Loose straw ends stay behind the curved rear wall.
        if !tiny {
            line(59,66,[[25,47,12,19]],6,ink)
            line(59,66,[[25,47,12,19]],2.8,0xd98836)
            line(28,42,[[8,38]],5,ink)
            line(28,42,[[8,38]],1.9,0xf6bb54)
            line(225,41,[[242,26,260,24]],4.2,ink)
            leaf(CGPoint(x:50,y:51),tip:CGPoint(x:36,y:13),curve:12,top:0x95db40,bottom:0x409927)
        }
        let farWall = contour(G.leftJoin, [
            [19,41,53,29,79,27],[72,21],[90,23,106,18,120,19],
            [151,10,192,18,210,22],[235,17,269,34,273,39],[296,42,297,54,G.rightJoin.x,G.rightJoin.y],
            [260,100,53,100,27,58]])
        paint(farWall,0xffcc69,0xb35a20,tiny ? 5 : 3.6,ink)
        let hollow = contour(CGPoint(x:44,y:60),[
            [60,32,139,29,158,31],[218,27,260,38,279,61],
            [242,108,81,108,44,60]])
        paint(hollow,0x4d2414,0xb96323,2.5,seam)
        if !tiny {
            line(49,41,[[80,27,106,27]],2.8,0xffdf89)
            line(119,23,[[151,18,190,24]],2.8,0xffe59e)
            line(68,58,[[87,44,120,44]],2.3,0x924019)
            line(203,41,[[243,48,254,61]],2.4,0x8d461d)
            line(85,70,[[128,54,176,62]],2.6,0xd28438)
        }
        leaf(G.sprig,tip:CGPoint(x:289,y:6),curve:17,top:0xa8df38,bottom:0x308821)
        leaf(G.sprig,tip:CGPoint(x:314,y:36),curve:12,top:0x7bcb34,bottom:0x23752b)
    }
    func front() {
        // The upper boundary of the woven front is also the occlusion edge.
        let frontWall = contour(G.leftJoin, [
            [53,75,112,83,G.lip.x,G.lip.y],[218,83,265,75,G.rightJoin.x,G.rightJoin.y],
            [302,57,305,66,294,73],[291,84,283,93,277,97],
            [284,99],[263,106,275,107,254,115],
            [237,130,203,133,187,135],[191,139],[171,136,150,145,122,135],
            [96,135,61,118,55,107],[39,105],[48,99],[26,86,28,76,20,71],
            [13,65,16,58,27,58]])
        paint(frontWall,0xd87e26,0x8a3d19,tiny ? 6 : 3.8,ink)
        if !tiny {
            let lowerStrand = contour(CGPoint(x:64,y:105),[
                [95,113,144,125,193,125],[196,136,161,137,123,132],[91,127,74,115,64,105]])
            paint(lowerStrand,0xf2a848,0xb76825,2,seam)
            let sweep = contour(CGPoint(x:263,y:95),[
                [237,110,192,129,140,128],[166,111,226,89,263,95]])
            paint(sweep,0xffc159,0xc2742c,2.1,seam)
            let blade = contour(CGPoint(x:34,y:77),[
                [81,89,126,105,174,120],[126,121,78,109,47,95],[50,91],[39,88,34,77]])
            paint(blade,0xffca60,0xce7828,2.4,seam)
            line(67,95,[[94,105,114,107]],2.2,0xffd772)
        }
        let crossing = contour(CGPoint(x:291,y:66),[
            [258,80,181,95,100,110],[132,114,182,114,214,102],
            [253,100,284,80,291,66]])
        paint(crossing,0xfaa839,0xbc6123,tiny ? 3.5 : 2.3,seam)
        let rim = contour(G.leftJoin,[
            [52,71,88,78,152,81],[141,78],[176,83,239,78,267,68],
            [275,63,292,52,302,56],[310,65,269,85,237,88],
            [207,95,179,94,139,96],[151,100],[111,99,82,89,60,87],
            [36,80,20,72,15,63],[12,56,21,54,27,58]])
        paint(rim,0xffda78,0xe99436,tiny ? 5 : 3,ink)
        if !tiny {
            line(32,66,[[57,79,92,81]],3.2,0xffea9b)
            line(106,84,[[130,87,155,86]],2.8,0xffdf7e)
            line(199,86,[[251,83,281,68]],3.2,0xffe389)
            line(101,93,[[72,79,50,83]],1.9,0x753014)
            line(168,89,[[194,92,216,88]],2.0,0x873913)
            line(194,103,[[221,96,236,96]],2.1,0xffcb65)
            line(223,116,[[247,111,258,102]],2.5,0xee9c38)
            line(198,121,[[207,120,215,117]],2.4,0xe68b34)
            let straw = contour(CGPoint(x:20,y:96),[
                [46,92,72,92,102,110],[73,105,48,98,20,96]])
            paint(straw,0xffc75a,0xe8a03f,1.8,ink)
        }
    }
    @discardableResult
    func draw(_ layer: Layer, in rect: CGRect) -> Anchors {
        let transform = G.transform(in: rect)
        c.saveGState()
        c.concatenate(transform)
        c.setLineCap(.round)
        c.setLineJoin(.round)
        if layer == .back { back() } else { front() }
        c.restoreGState()
        return Anchors(seat:G.seat.applying(transform),lip:G.lip.applying(transform),
                       sprig:G.sprig.applying(transform),outer:CGRect(origin:.zero,size:G.canvas).applying(transform))
    }
}
