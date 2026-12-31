import AppKit

final class Perch: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    var pressed: Bool { (contentView as? DragView)?.pressed == true }
    init(title label: String, size: CGSize) {
        super.init(contentRect: CGRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isFloatingPanel = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
        animationBehavior = .none
        isMovable = false
        ignoresMouseEvents = true
        title = label
    }
}

@MainActor class DragView: NSView {
    private var downAt: CGPoint?
    private var startingCenter = CGPoint.zero
    private var dragging = false
    var pressed: Bool { downAt != nil }
    weak var controller: Desktop?
    override var isOpaque: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) { rightMouseDown(with: event); return }
        guard let window else { return }
        downAt = window.convertPoint(toScreen: event.locationInWindow)
        startingCenter = CGPoint(x: window.frame.midX, y: window.frame.midY)
        dragging = false
    }
    private func drag(from start: CGPoint, to cursor: CGPoint, released: Bool) {
        let center = CGPoint(x: startingCenter.x + cursor.x - start.x, y: startingCenter.y + cursor.y - start.y)
        controller?.drag(self, to: center, cursor: cursor, released: released)
    }
    override func mouseDragged(with event: NSEvent) {
        guard let start = downAt, let window else { return }
        let cursor = window.convertPoint(toScreen: event.locationInWindow)
        guard dragging || start.distance(to: cursor) > 3 else { return }
        dragging = true
        drag(from: start, to: cursor, released: false)
    }
    override func mouseUp(with event: NSEvent) {
        guard let start = downAt else { return }
        downAt = nil
        guard dragging else { click(); return }
        dragging = false
        guard let window else { return }
        drag(from: start, to: window.convertPoint(toScreen: event.locationInWindow), released: true)
    }
    override func rightMouseDown(with event: NSEvent) {
        downAt = nil
        dragging = false
        controller?.openMenu(with: event, from: self)
    }
    func click() {}
}

@MainActor final class NestView: DragView {
    let image: NSImage

    init(image: NSImage, size: CGSize) {
        self.image = image
        super.init(frame: CGRect(origin: .zero, size: size))
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ dirtyRect: NSRect) { image.draw(in: bounds) }

    func containsArtwork(at p: CGPoint) -> Bool {
        guard bounds.contains(p) else { return false }
        let pixel = CGRect(x: p.x - 0.5, y: p.y - 0.5, width: 1, height: 1)
        return image.hitTest(pixel, withDestinationRect: bounds, context: nil, hints: nil, flipped: false)
    }
    override func hitTest(_ point: NSPoint) -> NSView? {
        containsArtwork(at: convert(point, from: superview)) ? super.hitTest(point) : nil
    }
}

@MainActor final class BirdView: DragView {
    private weak var displayedBook: SpriteBook?
    private(set) var displayed: Cell?
    override func click() { controller?.clickBird() }

    private let feathers = CALayer()
    private let body = CALayer()

    func show(_ cell: Cell, book: SpriteBook, bodyFrame: CGRect, tail: CGRect?) {
        guard displayed != cell || displayedBook !== book || body.frame != bodyFrame ||
              feathers.frame != (tail ?? .zero) else { return }
        displayedBook = book
        displayed = cell
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if body.superlayer == nil {
            for part in [feathers, body] {
                part.minificationFilter = .trilinear
                layer?.addSublayer(part)
            }
            body.contentsGravity = .resizeAspect
        }
        feathers.frame = tail ?? .zero
        feathers.contents = book[cell].tail?.picture
        body.frame = bodyFrame
        body.contents = book[cell].picture
        CATransaction.commit()
    }
}
