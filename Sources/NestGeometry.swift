import CoreGraphics

// Illustration coordinates, not physical measurements. Origin at the top left.
// Both PNG layers and the desktop placement use this one geometry.
enum NestGeometry {
    static let canvas = CGSize(width: 320, height: 148)
    static let lip = CGPoint(x: 160, y: 83)
    static let seat = CGPoint(x: 160, y: 98)
    static let leftJoin = CGPoint(x: 27, y: 58)
    static let rightJoin = CGPoint(x: 293, y: 58)
    static let sprig = CGPoint(x: 267, y: 61)
    static func transform(in rect: CGRect) -> CGAffineTransform {
        let scale = min(rect.width / canvas.width, rect.height / canvas.height)
        return CGAffineTransform(a: scale, b: 0, c: 0, d: -scale,
                                 tx: rect.midX - scale * canvas.width/2,
                                 ty: rect.midY + scale * canvas.height/2)
    }
}
