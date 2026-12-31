import Foundation
import CoreGraphics

struct PetOptions: Codable, Equatable {
    var mode = Mode.observe
    var size = PetSize.medium
    var clickThrough = false
    var autoRelax = true
    // No stored point means the pet is perched on the nest.
    var center: CGPoint?
}

struct Preferences: Codable, Equatable {
    static let key = "DeskNest.preferences.v1"
    static let delayRange = 0.5...120.0
    var delay = 5.5
    var nestVisible = true
    // Shared by all pets. Older profiles have no point and use the main display.
    var nestCenter: CGPoint?
    var selected: String?
    var pets: [String: PetOptions] = [:]

    static func load(from defaults: UserDefaults) -> Preferences? {
        guard let data = defaults.data(forKey: key),
              let prefs = try? JSONDecoder().decode(Self.self, from: data),
              delayRange.contains(prefs.delay), prefs.selected != nil else { return nil }
        return prefs
    }
    func save(to defaults: UserDefaults) {
        guard selected != nil, let data = try? JSONEncoder().encode(self) else { return }
        defaults.set(data, forKey: Self.key)
    }
}

struct Home {
    let screen: CGRect
    let frame: CGRect
    private static let footOffset: CGFloat = 0.45
    private static let size = CGSize(width: ceil(NestGeometry.canvas.width * 0.41),
                                     height: ceil(NestGeometry.canvas.height * 0.41))
    private static let seat = NestGeometry.seat.applying(
        NestGeometry.transform(in: CGRect(origin: .zero, size: size)))

    init(on screen: CGRect, center: CGPoint? = nil) {
        self.screen = screen
        let size = Self.size
        let target = center ?? CGPoint(x: screen.maxX - 88, y: screen.minY + 9 + size.height / 2)
        // Leave room for a Large bird so resizing never moves the nest during a return.
        let bird = PetSize.large.dimensions
        let margin = min(screen.width / 2, max(size.width, bird.width) / 2)
        let height = max(size.height, ceil(Self.seat.y + bird.height * (0.5 + Self.footOffset)))
        let x = min(max(target.x, screen.minX + margin), screen.maxX - margin)
        let y = max(screen.minY, min(target.y - size.height / 2, screen.maxY - height))
        frame = CGRect(x: (x - size.width / 2).rounded(), y: y.rounded(), width: size.width, height: size.height)
    }

    func perch(size: CGSize) -> CGPoint {
        let point = CGPoint(x: frame.minX + Self.seat.x, y: frame.minY + Self.seat.y + size.height * Self.footOffset)
        return Workspace.clamp(point, size: size, in: screen)
    }

    func acceptsDrop(center: CGPoint, size: CGSize, cursor: CGPoint) -> Bool {
        // A bird held by its head can have its feet in the nest while the pointer is above it.
        guard screen.contains(cursor) else { return false }
        var landingArea = frame
        landingArea.size.height += size.height * Self.footOffset
        return frame.contains(cursor) || landingArea.contains(center)
    }

    func containsFeet(center: CGPoint, size: CGSize) -> Bool {
        // The pointer is on the rim during a nest drag. Check the bird's foot position instead.
        frame.contains(CGPoint(x: center.x, y: center.y - size.height * Self.footOffset))
    }
}

// Exactly one active pet. Each pet keeps a separate snapshot while off the desktop.
final class Nest {
    private(set) var screens: [CGRect]
    private var storage: Preferences
    private(set) var model: Behavior?
    private(set) var hidden = false
    private(set) var atHome = true
    private(set) var size = PetSize.medium
    var clickThrough = false
    var nestVisible: Bool {
        get { storage.nestVisible }
        set { storage.nestVisible = newValue }
    }
    var delay: Double { storage.delay }
    var selected: Pet? { model?.pet }
    var autoRelax: Bool { model?.autoRelaxDelay != nil }
    private var home: Home {
        if let center = storage.nestCenter, let screen = screens.first(where: { $0.contains(center) }) {
            return Home(on: screen, center: center)
        }
        return Home(on: screens[0])
    }
    var homeFrame: CGRect { home.frame }
    private var perch: CGPoint { home.perch(size: size.dimensions) }
    var canMoveNest: Bool { nestVisible && !clickThrough && model?.isReturning == false }
    var rate: Int {
        guard let model, !hidden else { return 0 }
        let resting = model.activeMode == .relax || model.mode == .wander
        return resting && !model.isTraveling && !model.isJumping ? 30 : 60
    }
    var preferences: Preferences {
        var snapshot = storage
        if let model {
            snapshot.selected = model.pet.id
            // Remember the perch even if the user quits or switches pets mid-run.
            snapshot.pets[model.pet.id] = PetOptions(mode: model.mode, size: size, clickThrough: clickThrough,
                autoRelax: autoRelax, center: atHome || model.isReturning ? nil : model.center)
        }
        return snapshot
    }

    init(preferences: Preferences?, pets: [Pet], screens: [CGRect], now: Double) {
        precondition(!screens.isEmpty)
        self.screens = screens
        storage = preferences ?? Preferences()
        if let pet = pets.first(where: { $0.id == storage.selected }) { select(pet, now: now) }
    }
    func select(_ pet: Pet, now: Double, random: any RandomNumberGenerator = SystemRandomNumberGenerator()) {
        if selected == pet { show(true, now: now); return }
        storage = preferences
        storage.selected = pet.id
        let options = storage.pets[pet.id] ?? PetOptions()
        hidden = false
        size = options.size
        clickThrough = options.clickThrough
        var center = perch
        atHome = true
        if let saved = options.center, let screen = screens.first(where: { $0.contains(saved) }) {
            center = Workspace.clamp(saved, size: size.dimensions, in: screen)
            atHome = false
        }
        model = Behavior(pet: pet, mode: options.mode, center: center, size: size.dimensions,
                         now: now, delay: options.autoRelax ? delay : nil, random: random)
        if atHome { model?.stayUntilPointerMoves() }
    }
    func setMode(_ mode: Mode, now: Double) { model?.setMode(mode, now: now) }
    func setAutoRelax(_ value: Bool, now: Double) { model?.setDelay(value ? delay : nil, now: now) }
    func setDelay(_ seconds: Double, now: Double) {
        guard Preferences.delayRange.contains(seconds) else { return }
        storage.delay = seconds
        if autoRelax { model?.setDelay(seconds, now: now) }
    }
    func changeScreens(_ frames: [CGRect], now: Double) {
        guard !frames.isEmpty else { return }
        screens = frames
        guard let p = model?.center else { return }
        if atHome || !screens.contains(where: { $0.contains(p) }) {
            dock(now: now)
        } else {
            reposition(at: p, in: Workspace.nearest(p, in: frames), now: now)
        }
    }
    func reset(now: Double) {
        let pet = selected
        storage = Preferences()
        model = nil
        if let pet { select(pet, now: now) }
    }
    func resize(_ newSize: PetSize, now: Double) {
        guard let p = model?.center else { return }
        let bottom = p.y - size.dimensions.height / 2
        size = newSize
        if atHome { dock(now: now); return }
        let point = CGPoint(x: p.x, y: bottom + size.dimensions.height / 2)
        reposition(at: point, in: Workspace.nearest(p, in: screens), now: now)
    }
    private func reposition(at point: CGPoint, in screen: CGRect, now: Double) {
        let returning = model?.isReturning == true
        let automatic = model?.automaticReturn == true
        model?.place(at: point, size: size.dimensions, in: screen, now: now)
        if returning { runHome(now: now, automatic: automatic) }
    }
    func show(_ visible: Bool, now: Double) {
        guard let mode = model?.mode, visible == hidden else { return }
        hidden = !visible
        if hidden && model?.isReturning == true { dock(now: now); return }
        model?.setMode(mode, now: now)
        if atHome { model?.stayUntilPointerMoves() }
    }
    func drag(to point: CGPoint, cursor: CGPoint, now: Double, released: Bool = false) {
        guard model != nil, !hidden, !clickThrough else { return }
        if released && nestVisible && home.acceptsDrop(center: point, size: size.dimensions, cursor: cursor) {
            land(cursor: cursor, now: now)
        } else {
            atHome = false
            model?.place(at: point, size: size.dimensions, in: Workspace.nearest(cursor, in: screens), now: now)
        }
    }
    func moveNest(to point: CGPoint, cursor: CGPoint, now: Double, released: Bool = false) {
        guard canMoveNest else { return }
        let destination = Home(on: Workspace.nearest(cursor, in: screens), center: point)
        storage.nestCenter = CGPoint(x: destination.frame.midX, y: destination.frame.midY)
        if atHome {
            dock(now: now)
        } else if released, !hidden, let bird = model, destination.containsFeet(center: bird.center, size: bird.size) {
            land(cursor: cursor, now: now)
        }
    }
    private func land(cursor: CGPoint, now: Double) {
        atHome = true
        model?.land(at: perch, cursor: cursor, now: now)
    }
    func clickBird(now: Double) { model?.clickBird(now: now) }
    private func dock(now: Double) {
        atHome = true
        model?.place(at: perch, size: size.dimensions, in: home.screen, now: now)
        model?.stayUntilPointerMoves()
    }
    func returnToNest(now: Double) {
        nestVisible = true
        hidden = false
        if model?.isReturning != true { runHome(now: now) }
        model?.requestLongRest(now: now)
    }
    private func runHome(now: Double, automatic: Bool = false) {
        guard let position = model?.center else { return }
        if position.distance(to: perch) < 1 { dock(now: now); return }
        atHome = false
        model?.runHome(to: perch, now: now, automatic: automatic)
    }
    func tick(now: Double, cursor: CGPoint) {
        guard !hidden, let previous = model?.center else { return }
        if !nestVisible && model?.automaticReturn == true { model?.setMode(.wander, now: now) }
        let returning = model?.isReturning == true
        let visiblePerch = nestVisible && model?.mode == .wander ? perch : nil
        model?.tick(now: now, cursor: cursor, screens: screens, perch: visiblePerch, inNest: atHome && nestVisible)
        if returning { atHome = model?.isReturning == false }
        else if model?.center != previous { atHome = false }
    }
}
