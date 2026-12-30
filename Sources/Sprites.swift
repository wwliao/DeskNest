import AppKit

final class Perch: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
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

@MainActor final class BirdView: NSView {
    private var downAt: CGPoint?
    private var startingCenter = CGPoint.zero
    private var dragging = false
    var pressed: Bool { downAt != nil }
    weak var controller: Desktop?
    private weak var displayedBook: SpriteBook?
    private(set) var displayed: Cell?
    override var isOpaque: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    func show(_ cell: Cell, book: SpriteBook) {
        guard displayed != cell || displayedBook !== book else { return }
        displayedBook = book
        displayed = cell
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.contents = book[cell].picture
        layer?.contentsGravity = .resizeAspect
        layer?.magnificationFilter = .linear
        layer?.minificationFilter = .trilinear
        CATransaction.commit()
    }

    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) { rightMouseDown(with: event); return }
        guard let window else { return }
        downAt = NSEvent.mouseLocation
        startingCenter = CGPoint(x: window.frame.midX, y: window.frame.midY)
        dragging = false
    }
    override func mouseDragged(with event: NSEvent) {
        guard let start = downAt else { return }
        let p = NSEvent.mouseLocation
        guard dragging || start.distance(to: p) > 3 else { return }
        dragging = true
        controller?.drag(to: CGPoint(x: startingCenter.x + p.x - start.x, y: startingCenter.y + p.y - start.y), cursor: p)
    }
    override func mouseUp(with event: NSEvent) {
        guard downAt != nil else { return }
        downAt = nil
        if dragging { controller?.endDrag() } else { controller?.jump() }
        dragging = false
    }
    override func rightMouseDown(with event: NSEvent) {
        downAt = nil
        dragging = false
        controller?.openMenu(with: event, from: self)
    }
}
