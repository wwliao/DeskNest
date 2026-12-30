import Foundation
import CoreGraphics

enum Mode: String, Codable, CaseIterable {
    case observe = "Observe", follow = "Follow", relax = "Relax"

    var hint: String {
        switch self {
        case .observe: return "Stay put and watch the pointer"
        case .follow: return "Take little runs and hops toward it"
        case .relax: return "Blink, look around and occasionally wave without following the pointer"
        }
    }
    var symbol: String {
        switch self {
        case .observe: return "eye"
        case .follow: return "cursorarrow.motionlines"
        case .relax: return "leaf"
        }
    }
}

enum PetSize: String, Codable, CaseIterable {
    case small = "Small", medium = "Medium", large = "Large"
    var dimensions: CGSize {
        let unit: CGFloat
        switch self {
        case .small: unit = 7
        case .medium: unit = 10
        case .large: unit = 14
        }
        return CGSize(width: unit * 12, height: unit * 13)
    }
}

struct Cell: Equatable, Hashable {
    let row: Int, col: Int
    // Traveling hops can reuse the jump body with a different tail.
    enum JumpTail: String, CaseIterable {
        case left = "landing-left", right = "landing-right", follow = "follow-hop"
        var columns: ClosedRange<Int> { self == .follow ? 0...4 : 1...3 }
    }
    let jumpTail: JumpTail?
    init(_ row: Int, _ col: Int, jumpTail: JumpTail? = nil) {
        self.row = row
        self.col = col
        self.jumpTail = jumpTail
    }
    static let neutral = Cell(0, 6)
    static let swayRow = 11
    static let frontRunRow = 12
    static let swayRadius = 10
    // Tail-only variants reuse an existing body and its hit mask.
    var body: Cell {
        if row == Self.swayRow { return Cell(0, 0) }
        return jumpTail == nil ? self : Cell(row, col)
    }
    static func gaze(_ heading: Int) -> Cell {
        let i = (heading % 16 + 16) % 16
        return Cell(9 + i / 8, i % 8)
    }
}

extension CGPoint {
    func distance(to p: CGPoint) -> CGFloat { hypot(x - p.x, y - p.y) }
    func toward(_ p: CGPoint, by f: CGFloat) -> CGPoint {
        CGPoint(x: x + (p.x - x) * f, y: y + (p.y - y) * f)
    }
}

enum Workspace {
    // AppKit screen coordinates are in points and grow upward.
    static func nearest(_ p: CGPoint, in screens: [CGRect]) -> CGRect {
        precondition(!screens.isEmpty)
        if let screen = screens.first(where: { $0.contains(p) }) { return screen }
        return screens.min {
            clamp(p, size: .zero, in: $0).distance(to: p) < clamp(p, size: .zero, in: $1).distance(to: p)
        }!
    }
    static func clamp(_ p: CGPoint, size: CGSize, in screen: CGRect) -> CGPoint {
        let dx = min(screen.width / 2, size.width / 2)
        let dy = min(screen.height / 2, size.height / 2)
        return CGPoint(x: min(max(p.x, screen.minX + dx), screen.maxX - dx),
                       y: min(max(p.y, screen.minY + dy), screen.maxY - dy))
    }
    static func rest(in screen: CGRect, size: CGSize) -> CGPoint {
        clamp(CGPoint(x: screen.maxX - size.width * 0.85,
                      y: screen.minY + size.height * 0.5 + 22), size: size, in: screen)
    }
}

// Pick the timing once per gesture so a different frame rate cannot change it.
private struct RelaxMotion {
    // Allow repeatable sequences in motion tests without changing app randomness.
    private struct Source: RandomNumberGenerator {
        var generator: any RandomNumberGenerator
        mutating func next() -> UInt64 { generator.next() }
    }
    private var random: Source
    private var blinkAt = 0.0
    private var glanceAt = 0.0
    private var tiltAt = 0.0
    private var waveAt = 0.0
    private var swayAt = Double.infinity
    private let canSway: Bool
    private var readyAt = 0.0
    private var lastTick = 0.0
    private var poses: [(cell: Cell, until: Double)] = []
    private var resting = Cell.neutral

    private let profile: MotionProfile
    init(profile: MotionProfile, canSway: Bool, random: any RandomNumberGenerator) {
        self.profile = profile
        self.canSway = canSway
        self.random = Source(generator: random)
    }

    mutating func reset(at now: Double) {
        poses.removeAll(keepingCapacity: true)
        resting = .neutral
        lastTick = now
        readyAt = now
        blinkAt = now + Double.random(in: 1.1...2.3, using: &random)
        glanceAt = now + Double.random(in: 2.8...5.2, using: &random)
        tiltAt = now + Double.random(in: 7...15, using: &random)
        waveAt = now + Double.random(in: 15...25, using: &random)
        if canSway { swayAt = now + Double.random(in: 6...12, using: &random) }
    }

    private mutating func hold(_ cell: Cell, for duration: Double) {
        readyAt += duration
        poses.append((cell, readyAt))
    }

    private mutating func blink() {
        hold(Cell(0, 1), for: 0.07)
        hold(Cell(0, 2), for: Double.random(in: 0.08...0.14, using: &random))
        hold(Cell(0, 3), for: 0.08)
        if Int.random(in: 0..<6, using: &random) == 0 {
            // Fully reopen before a shorter second blink.
            hold(Cell(0, 4), for: Double.random(in: 0.14...0.24, using: &random))
            hold(Cell(0, 1), for: 0.06)
            hold(Cell(0, 2), for: 0.08)
            hold(Cell(0, 3), for: 0.07)
        }
        hold(Cell(0, 4), for: 0.45)
        resting = Cell(0, 5)
    }

    private mutating func glance() {
        let side = Bool.random(using: &random) ? 1 : -1
        let heading = side * Int.random(in: 2...6, using: &random)
        hold(Cell(8, side > 0 ? profile.enterRight : profile.enterLeft), for: 0.15)
        hold(.gaze(heading + side), for: 0.18)
        hold(.gaze(heading), for: Double.random(in: 0.55...1.65, using: &random))
        hold(.gaze(heading - side), for: 0.21)
        hold(Cell(8, profile.exit), for: 0.16)
        resting = .neutral
    }

    private mutating func tilt() {
        let peak = profile.peaks.randomElement(using: &random)!
        hold(Cell(8, profile.lead), for: profile.leadTime)
        hold(Cell(8, peak), for: Double.random(in: profile.minPause...profile.maxPause, using: &random))
        hold(Cell(8, profile.trail), for: profile.trailTime)
        resting = .neutral
    }

    private mutating func sway() {
        // One sine cycle slows at the tips and passes smoothly behind the body.
        let direction = Bool.random(using: &random) ? 1.0 : -1.0
        let ticks = 84
        for tick in 0..<ticks {
            let phase = Double(tick) * 2 * .pi / Double(ticks)
            let offset = Int((direction * Double(Cell.swayRadius) * sin(phase)).rounded())
            hold(Cell(Cell.swayRow, Cell.swayRadius + offset), for: 1.0 / 30)
        }
        resting = .neutral
    }

    private mutating func wave() {
        // Wave strips start and end with the wing down. Sweep twice before settling.
        let beat = Double.random(in: 0.12...0.15, using: &random)
        hold(.neutral, for: 0.12)
        hold(Cell(3, 0), for: beat)
        for _ in 0..<2 {
            hold(Cell(3, 1), for: beat)
            hold(Cell(3, 2), for: beat * 1.5)
        }
        hold(Cell(3, 1), for: beat)
        hold(Cell(3, 3), for: beat)
        resting = .neutral
    }

    mutating func frame(at now: Double) -> Cell {
        // Start quietly after a long pause instead of playing missed gestures.
        if now - lastTick > 2 { reset(at: now) }
        lastTick = now
        if let pose = poses.first(where: { now < $0.until }) { return pose.cell }
        let due = min(blinkAt, glanceAt, tiltAt, waveAt, swayAt)
        guard now >= readyAt, now >= due else { return resting }

        // Let the oldest pending gesture go first. Never interrupt one in progress.
        poses.removeAll(keepingCapacity: true)
        readyAt = now
        if due == blinkAt {
            blinkAt = now + Double.random(in: 2.7...6.4, using: &random)
            blink()
        } else if due == glanceAt {
            glanceAt = now + Double.random(in: 5.5...10, using: &random)
            glance()
        } else if due == tiltAt {
            tiltAt = now + Double.random(in: 12...24, using: &random)
            tilt()
        } else if due == swayAt {
            swayAt = now + Double.random(in: 16...28, using: &random)
            sway()
        } else {
            waveAt = now + Double.random(in: 35...65, using: &random)
            wave()
        }
        readyAt += Double.random(in: 0.35...0.70, using: &random)
        return poses[0].cell
    }
}

struct Behavior {
    let pet: Pet
    private(set) var autoRelaxDelay: Double?
    // Keep the user's choice for the menu and preferences during temporary Relax.
    private(set) var mode: Mode
    private var autoRelaxing = false
    var activeMode: Mode { autoRelaxing ? .relax : mode }
    private(set) var center: CGPoint
    private(set) var size: CGSize
    private(set) var cell: Cell = .neutral
    var eyes: CGPoint { CGPoint(x: center.x, y: center.y + size.height * (pet.eyeOffset / 208)) }
    var bodyFrame: CGRect {
        CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2, width: size.width, height: size.height)
    }
    var alignedBodyFrame: CGRect {
        let frame = bodyFrame
        return CGRect(x: frame.minX.rounded(), y: frame.minY.rounded(), width: size.width, height: size.height)
    }
    private var pointer: CGPoint?
    private var parked = false
    // Returning home in Follow should not immediately chase the menu click.
    mutating func stayUntilPointerMoves() { parked = true }
    private var heading: Int?
    private var lastPointerMove: Double = 0
    private var jumpStart: Double?
    private var nextStep: Double = 0
    private var relaxed: RelaxMotion
    private var remoteScreen: (rect: CGRect, since: Double)?
    private var trip: Trip?
    var isTraveling: Bool { trip != nil }
    var isReturning: Bool { trip?.kind == .home }
    var isJumping: Bool { jumpStart != nil }
    var isLooking: Bool { cell.row == 9 || cell.row == 10 }

    private struct Trip {
        enum Kind { case run, hop, home }
        let from: CGPoint, to: CGPoint
        let start: Double, duration: Double
        let kind: Kind

        enum Approach { case side, vertical, directHop }
        var approach: Approach = .side

        func verticalStride(at now: Double) -> Cell {
            // Finish whole strides so both feet push off before the hop.
            let runningTime = duration - Behavior.landingTime
            let cycles = max(1, (runningTime / 0.52).rounded())
            let frame = Int(max(0, now - start) * cycles * 8 / runningTime)
            return Cell(Cell.frontRunRow, frame % 8)
        }

        func runFrame(at now: Double) -> Cell {
            switch approach {
            case .side: return Cell(to.x >= from.x ? 1 : 2, Int(max(0, now - start) / 0.105) % 8)
            case .vertical: return verticalStride(at: now)
            case .directHop: return Cell(4, 0)
            }
        }
    }

    init(pet: Pet, mode: Mode, center: CGPoint, size: CGSize, now: Double,
         delay: Double? = 5.5, random: any RandomNumberGenerator = SystemRandomNumberGenerator()) {
        self.pet = pet
        self.autoRelaxDelay = delay
        self.relaxed = RelaxMotion(profile: pet.motion, canSway: pet.tail?.hasSway == true, random: random)
        self.mode = mode
        self.center = center
        self.size = size
        reset(now)
    }

    private mutating func reset(_ now: Double) {
        trip = nil
        jumpStart = nil
        heading = nil
        pointer = nil
        parked = false
        if mode == .relax { relaxed.reset(at: now) }
        remoteScreen = nil
        lastPointerMove = now
        autoRelaxing = false
        nextStep = now + 0.7
        cell = .neutral
    }
    mutating func setDelay(_ delay: Double?, now: Double) {
        guard autoRelaxDelay != delay else { return }
        autoRelaxDelay = delay
        if mode != .relax {
            lastPointerMove = now
            autoRelaxing = false
            heading = nil
        }
    }
    mutating func setMode(_ new: Mode, now: Double) {
        mode = new
        if !isReturning { reset(now) }
    }
    mutating func place(at p: CGPoint, size: CGSize, in screen: CGRect, now: Double) {
        self.size = size
        center = Workspace.clamp(p, size: size, in: screen)
        reset(now)
    }
    mutating func jump(now: Double) {
        guard !isReturning else { return }
        reset(now)
        jumpStart = now
        nextStep = now + 1.15
        cell = Cell(4, 0)
    }

    private func hopFrame(_ col: Int, _ variant: Cell.JumpTail) -> Cell {
        let available = pet.tail?.hasJumpTail(variant) == true
        return Cell(4, col, jumpTail: available ? variant : nil)
    }

    // A return has a fixed destination. Only Follow stops short of its target.
    private static let landingTime = 0.36
    mutating func runHome(to perch: CGPoint, now: Double) {
        reset(now)
        // Pick the approach from the full route, not the last few points of travel.
        let distance = center.distance(to: perch)
        let approach: Trip.Approach
        if abs(perch.x - center.x) > distance * 0.5 {
            approach = .side
        } else if pet.motion.verticalRun && distance > size.height * 0.75 {
            approach = .vertical
        } else {
            approach = .directHop
        }
        let minimum = approach == .vertical ? 0.5 + Self.landingTime : 0.68
        let duration = min(3.5, max(minimum, distance / 500 + Self.landingTime / 2))
        let run = Trip(from: center, to: perch, start: now, duration: duration, kind: .home, approach: approach)
        trip = run
        cell = run.runFrame(at: now)
    }

    // Both a drop and a completed run park Follow at the landing pointer.
    mutating func land(at perch: CGPoint, cursor: CGPoint, now: Double) {
        center = perch
        reset(now)
        pointer = cursor
        nextStep = now
        stayUntilPointerMoves()
    }

    private mutating func advanceHome(_ run: Trip, now: Double, cursor: CGPoint, screens: [CGRect]) {
        let elapsed = max(0, now - run.start)
        let remaining = run.duration - elapsed
        guard remaining > 0 else {
            land(at: run.to, cursor: cursor, now: now)
            return
        }

        // Run at a steady pace, then slow to a stop over the three airborne poses.
        // The sprites already include the vertical motion of the hop.
        let landing = Self.landingTime
        let travelTime = run.duration - landing / 2
        let progress: Double
        if run.approach == .directHop {
            // Short returns and pets without vertical strides use one hop.
            let t = elapsed / run.duration
            progress = t * t * (3 - 2 * t)
            let edge = min(elapsed, remaining)
            let pose = edge < 0.06 ? 0 : (edge < 0.18 ? 1 : 2)
            cell = Cell(4, elapsed < remaining ? pose : 4 - pose)
        } else if remaining > landing {
            progress = elapsed / travelTime
            cell = run.runFrame(at: now)
        } else {
            let phase = 1 - remaining / landing
            progress = 1 - remaining * remaining / (2 * landing * travelTime)
            let col = 1 + min(2, Int(phase * 3))
            cell = run.approach == .vertical ? Cell(4, col) : hopFrame(col, run.to.x < run.from.x ? .left : .right)
        }
        let point = run.from.toward(run.to, by: progress)
        center = Workspace.clamp(point, size: size, in: Workspace.nearest(point, in: screens))
    }

    // Zero is straight up. 16 sectors clockwise, with a small overlap to
    // prevent flicker when the pointer is near the border between two poses.
    static func bearing(from origin: CGPoint, to p: CGPoint, previous: Int? = nil) -> Int? {
        let dx = p.x - origin.x, dy = p.y - origin.y
        if hypot(dx, dy) < 6 { return nil }
        let raw = atan2(dx, dy) * 8 / .pi
        if let previous = previous {
            let separation = abs((raw - CGFloat(previous)).remainder(dividingBy: 16))
            if separation < 0.61 { return previous }
        }
        return (Int(raw.rounded()) + 16) % 16
    }

    private mutating func advance(_ now: Double, toward cursor: CGPoint, in screens: [CGRect]) -> Cell? {
        let home = Workspace.nearest(center, in: screens)
        let target = Workspace.nearest(cursor, in: screens)
        // A quick visit to a neighboring display shouldn't pull the pet away.
        if home != target {
            trip = nil
            if remoteScreen?.rect != target { remoteScreen = (target, now) }
            if let pending = remoteScreen, now - pending.since >= 1.0, now >= nextStep {
                let entry = Workspace.clamp(center, size: size, in: target)
                center = entry.distance(to: cursor) > size.width ? entry : Workspace.rest(in: target, size: size)
                remoteScreen = nil
                nextStep = now + 0.45
            }
            return nil
        }
        remoteScreen = nil
        let buffer = max(85, size.width * 0.95)
        if let t = trip {
            let fraction = min(1, max(0, (now - t.start) / t.duration))
            let approach = t.from.toward(t.to, by: fraction * fraction * (3 - 2 * fraction))
            // Stop early if the pointer doubles back into the flight path.
            let before = center.distance(to: cursor)
            if before <= buffer * 0.89 || approach.distance(to: cursor) > before + 1.0 {
                trip = nil
                nextStep = now + 0.45
                return nil
            }
            center = approach
            if fraction >= 1 {
                trip = nil
                nextStep = now + 0.38
                return nil
            }
            if t.kind == .hop { return hopFrame(min(4, Int(fraction * 5)), .follow) }
            return t.runFrame(at: now)
        }
        guard now >= nextStep else { return nil }
        let distance = center.distance(to: cursor)
        guard distance > buffer + max(42, size.width * 0.46) else { return nil }
        let wanted = cursor.toward(center, by: buffer / distance)
        let goal = Workspace.clamp(wanted, size: size, in: home)
        let gap = center.distance(to: goal)
        guard gap > 24 else { return nil }
        let hop = gap < size.width * 1.4 || abs(goal.x - center.x) < gap * 0.45
        let length = min(gap, hop ? 205 : 390)
        let destination = center.toward(goal, by: length / gap)
        let duration = hop ? 0.64 : max(0.62, length / 390)
        let step = Trip(from: center, to: destination, start: now, duration: duration, kind: hop ? .hop : .run)
        trip = step
        return hop ? hopFrame(0, .follow) : step.runFrame(at: now)
    }

    mutating func tick(now: Double, cursor: CGPoint, screens: [CGRect]) {
        guard !screens.isEmpty else { return }
        if let trip, trip.kind == .home {
            advanceHome(trip, now: now, cursor: cursor, screens: screens)
            return
        }
        if let start = jumpStart {
            let elapsed = max(0, now - start)
            if elapsed < 0.84 {
                cell = Cell(4, min(4, Int(elapsed / 0.14)))
                return
            }
            jumpStart = nil
        }
        if mode != .relax {
            if pointer != cursor {
                if pointer != nil { parked = false }
                pointer = cursor
                lastPointerMove = now
                autoRelaxing = false
            } else if let delay = autoRelaxDelay, !autoRelaxing, now - lastPointerMove >= delay {
                // The bird's own movement must not extend the pointer's idle time.
                autoRelaxing = true
                trip = nil
                remoteScreen = nil
                heading = nil
                nextStep = now
                relaxed.reset(at: now)
            }
        }
        if activeMode == .relax {
            cell = relaxed.frame(at: now)
            return
        }
        if mode == .follow, !parked, let moving = advance(now, toward: cursor, in: screens) {
            heading = nil
            cell = moving
            return
        }
        heading = Self.bearing(from: eyes, to: cursor, previous: heading)
        cell = heading.map(Cell.gaze) ?? .neutral
    }
}
