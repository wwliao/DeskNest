import Foundation
import CoreGraphics

enum Mode: String, Codable, CaseIterable {
    case observe = "Observe", follow = "Follow", relax = "Relax", wander = "Wander"

    var hint: String {
        switch self {
        case .observe: return "Stay put and watch the pointer"
        case .follow: return "Take little runs and hops toward it"
        case .relax: return "Look around, wave and doze in place"
        case .wander: return "Explore the desktop, pause and return to the nest for naps"
        }
    }
    var symbol: String {
        switch self {
        case .observe: return "eye"
        case .follow: return "cursorarrow.motionlines"
        case .relax: return "leaf"
        case .wander: return "map"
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
    static let dozeRow = 13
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

struct MotionRandom: RandomNumberGenerator {
    var generator: any RandomNumberGenerator
    mutating func next() -> UInt64 { generator.next() }
}

// Pick the timing once per gesture so a different frame rate cannot change it.
private struct RelaxMotion {
    private var random: MotionRandom
    private var blinkAt = 0.0
    private var glanceAt = 0.0
    private var nextTiltAllowedAt = 0.0
    private var waveAt = 0.0
    private var hopAt: Double?
    private var swayAt = Double.infinity
    private let canSway: Bool
    private var readyAt = 0.0
    private var lastTick = 0.0
    private var started = 0.0
    private var sleepAt: Double?
    private var sleepingInNest = false
    private var awakeAt = -Double.infinity
    // Use the displayed gesture, even if the animation clock paused on mouse-down.
    var dozing: Bool { lastTick < awakeAt }
    private var poses: [(cell: Cell, until: Double)] = []
    private var resting = Cell.neutral

    private let profile: MotionProfile
    init(profile: MotionProfile, canSway: Bool, random: any RandomNumberGenerator) {
        self.profile = profile
        self.canSway = canSway
        self.random = MotionRandom(generator: random)
    }

    mutating func reset(at now: Double) {
        poses.removeAll(keepingCapacity: true)
        resting = .neutral
        lastTick = now
        started = now
        sleepAt = nil
        hopAt = nil
        awakeAt = now
        sleepingInNest = false
        readyAt = now
        blinkAt = now + Double.random(in: 1.1...2.3, using: &random)
        glanceAt = now + Double.random(in: 1.4...3.6, using: &random)
        nextTiltAllowedAt = now + Double.random(in: 21...38, using: &random)
        waveAt = now + Double.random(in: 50...80, using: &random)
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

    // Follow an imagined insect in short flights separated by hovering.
    // Use an unwrapped heading so a flight can pass above or below the bird.
    private mutating func watch(side: Int, flights: Int, mayLinger: Bool = true) {
        var heading = Int.random(in: 2...6, using: &random)
        var direction = flights > 0 && Bool.random(using: &random) ? 1 : -1
        var turnedBack = false
        for stop in 0...flights {
            let last = stop == flights
            let linger = last && mayLinger && Int.random(in: 0..<6, using: &random) == 0
            let duration = linger ? 3.0...5.0 : (last ? 0.60...1.95 : 0.45...1.15)
            hold(.gaze(side * heading), for: Double.random(in: duration, using: &random))
            if last { break }

            // Usually continue in the same direction. Reverse only after a pause.
            if stop > 0 && !turnedBack && Int.random(in: 0..<4, using: &random) == 0 {
                direction = -direction
                turnedBack = true
            }
            let distance = Int.random(in: 1...3, using: &random)
            if distance > 1 {
                let beat = Double.random(in: 0.15...0.21, using: &random)
                for step in 1..<distance {
                    hold(.gaze(side * (heading + step * direction)), for: beat)
                }
            }
            heading += direction * distance
        }
    }

    // Follow a crawling target near the feet. Each step stays below eye level.
    private mutating func watchGround(side: Int) {
        let end = Bool.random(using: &random) ? 8 : 9
        for heading in 7...end {
            let linger = heading == end && Int.random(in: 0..<3, using: &random) == 0
            hold(.gaze(side * heading), for: Double.random(in: linger ? 3...5 : 0.9...1.9, using: &random))
        }
    }

    private mutating func glance() {
        let side = Bool.random(using: &random) ? 1 : -1
        let pattern = Int.random(in: 0..<100, using: &random)
        hold(.neutral, for: Double.random(in: 0.17...0.24, using: &random))
        switch pattern {
        case 0..<23: watch(side: side, flights: 0)
        case 23..<30: hold(.gaze(8), for: Double.random(in: 3...5, using: &random))
        case 30..<51: watch(side: side, flights: 1)
        case 51..<71: watch(side: side, flights: 2)
        case 71..<82: watch(side: side, flights: 3)
        case 82..<95: watchGround(side: side)
        default:
            // Lose sight of the target, then pick it up on the other side.
            watch(side: side, flights: 0, mayLinger: false)
            hold(.neutral, for: Double.random(in: 0.40...0.75, using: &random))
            watch(side: -side, flights: 0)
        }
        // Give a longer look a beat to register before tilting. Most scans
        // end facing forward, and a quick glance never triggers a tilt.
        if pattern >= 30 && readyAt >= nextTiltAllowedAt {
            hold(.neutral, for: Double.random(in: 0.30...0.58, using: &random))
            nextTiltAllowedAt = readyAt + Double.random(in: 40...66, using: &random)
            tilt()
        }
        resting = .neutral
        let quiet = Int.random(in: 0..<3, using: &random) == 0
        glanceAt = readyAt + Double.random(in: quiet ? 4...7 : 0.85...2.45, using: &random)
    }

    private mutating func tilt() {
        let peak = profile.peaks.randomElement(using: &random)!
        hold(Cell(8, profile.lead), for: profile.leadTime)
        hold(Cell(8, peak), for: Double.random(in: profile.minPause...profile.maxPause, using: &random))
        hold(Cell(8, profile.trail), for: profile.trailTime)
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
        // Let the bird face forward after the sweep, even if a scan came due.
        glanceAt = max(glanceAt, readyAt + Double.random(in: 1.5...3.5, using: &random))
    }

    private mutating func hop() {
        // Use the low takeoff and landing poses. Reserve the apex for a click.
        hold(.neutral, for: 0.20)
        hold(Cell(4, 0), for: 0.11)
        hold(Cell(4, 1), for: 0.10)
        hold(Cell(4, 3), for: 0.10)
        hold(Cell(4, 4), for: 0.13)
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

    mutating func wake(from pose: Cell, at now: Double, wandering: Bool) -> Cell {
        reset(at: now)
        if wandering { sleepAt = .infinity }
        if pose.row == Cell.dozeRow {
            for col in [4, 2, 1, 0] where col < pose.col {
                hold(Cell(Cell.dozeRow, col), for: 0.08)
            }
        }
        hold(Cell(0, 3), for: 0.16)
        awakeAt = readyAt
        hold(.neutral, for: 0.6)
        return poses[0].cell
    }

    func available(at now: Double) -> Bool { now >= readyAt }

    // Float back up after a quick drop. A half-open glance is still
    // part of the doze, so clicking during it wakes the bird.
    private mutating func nodOff(until end: Double) {
        var peek = true
        while readyAt < end - 2 {
            let interval = min(end - readyAt - 1.5, Double.random(in: 4.2...6.8, using: &random))
            guard interval >= 3 else {
                hold(Cell(Cell.dozeRow, 0), for: interval)
                break
            }
            let next = readyAt + interval
            hold(Cell(Cell.dozeRow, 1), for: interval * 0.24)
            hold(Cell(Cell.dozeRow, 2), for: 0.48)
            hold(Cell(Cell.dozeRow, 3), for: 0.28)
            hold(Cell(Cell.dozeRow, 2), for: 0.12)
            hold(Cell(Cell.dozeRow, 1), for: 0.12)
            hold(Cell(Cell.dozeRow, 0), for: 0.18)
            if peek { hold(Cell(0, 3), for: 0.75) }
            peek.toggle()
            hold(Cell(Cell.dozeRow, 0), for: next - readyAt)
        }
    }

    private enum Rest { case brief, doze, nap }

    // Time at rest unlocks longer gestures without ruling out a short rest.
    private mutating func chooseRest(elapsed: Double, inNest: Bool, wandering: Bool, remaining: Double) -> Rest {
        guard profile.dozing, remaining >= 17, wandering || elapsed >= 60 else { return .brief }
        let canNap = inNest && remaining >= 32 && (wandering || elapsed >= 180)
        let roll = Double.random(in: 0..<1, using: &random)
        if canNap && roll < (wandering ? 0.55 : 0.22) { return .nap }
        return roll < (wandering && canNap ? 0.80 : 0.50) ? .doze : .brief
    }

    // Sleep uses the same queue as the other gestures. Push pending deadlines
    // out by the nap length so waking never triggers a burst of missed actions.
    private mutating func sleep(at now: Double, inNest: Bool, departure: Double?) {
        let wandering = departure != nil
        let remaining = (departure ?? .infinity) - now
        let rest = chooseRest(elapsed: now - started, inNest: inNest, wandering: wandering, remaining: remaining)
        let duration: ClosedRange<Double>
        switch rest {
        case .brief: duration = 3...8
        case .doze: duration = 15...45
        case .nap: duration = 30...120
        }
        let length = Double.random(in: duration, using: &random)
        let end = now + min(length, remaining - 1)
        hold(Cell(0, 1), for: 0.45)
        if rest == .brief {
            if end - readyAt > 5 && Bool.random(using: &random) {
                hold(Cell(0, 2), for: 2.5)
                hold(Cell(0, 3), for: 0.5)
            }
            hold(Cell(0, 2), for: end - readyAt - 0.5)
        } else {
            hold(Cell(0, 2), for: Double.random(in: 1...2.5, using: &random))
            if rest == .nap {
                // Settle into a low, centered crouch. Only the breathing poses move until wake-up.
                for column in [0, 1, 2, 4] { hold(Cell(Cell.dozeRow, column), for: 0.40) }
                while readyAt < end - 2 {
                    hold(Cell(Cell.dozeRow, 5), for: 1.5)
                    hold(Cell(Cell.dozeRow, 6), for: 1.2)
                }
                for column in [5, 4, 2, 1, 0] { hold(Cell(Cell.dozeRow, column), for: 0.32) }
            } else {
                hold(Cell(Cell.dozeRow, 0), for: 0.45)
                nodOff(until: end)
            }
            hold(Cell(0, 2), for: 0.2)
        }
        hold(Cell(0, 3), for: 0.4)
        awakeAt = readyAt
        hold(.neutral, for: 0.75)
        resting = .neutral
        let pause = readyAt - now
        glanceAt += pause
        waveAt += pause
        if let hopAt { self.hopAt = max(hopAt, readyAt + 8) }
        nextTiltAllowedAt += pause
        swayAt += pause
        blinkAt = readyAt + 3
        sleepAt = wandering ? .infinity : readyAt + Double.random(in: 75...135, using: &random)
    }

    mutating func frame(at now: Double, inNest: Bool, departure: Double? = nil) -> Cell {
        // Start quietly after a long pause instead of playing missed gestures.
        if now - lastTick > 2 || (sleepingInNest && !inNest) { reset(at: now) }
        lastTick = now
        // A sum of 1/30 s steps can fall just past the equivalent clock tick.
        // Allow a microsecond of rounding so the tail never skips a pose.
        if let pose = poses.first(where: { now + 0.000001 < $0.until }) { return pose.cell }
        sleepingInNest = false
        if departure != nil, sleepAt == nil {
            let chance = inNest ? 0.65 : 0.20
            sleepAt = Double.random(in: 0...1, using: &random) < chance
                ? started + Double.random(in: 6...13, using: &random) : .infinity
        }
        // Wander has its own travel hops. Only Relax schedules hops in place.
        if departure == nil && hopAt == nil {
            hopAt = now + Double.random(in: 180...300, using: &random)
        }
        let due = min(blinkAt, glanceAt, waveAt, swayAt, hopAt ?? .infinity)
        guard now >= readyAt, now >= due else { return resting }

        // Let the oldest pending gesture go first. Never interrupt one in progress.
        poses.removeAll(keepingCapacity: true)
        readyAt = now
        if due == blinkAt && now >= (sleepAt ?? started + 32) && (departure ?? .infinity) - now >= 10 {
            sleepingInNest = inNest
            sleep(at: now, inNest: inNest, departure: departure)
        } else if due == blinkAt {
            blinkAt = now + Double.random(in: 2.7...6.4, using: &random)
            blink()
        } else if due == glanceAt {
            glance()
        } else if due == hopAt {
            hopAt = nil
            hop()
        } else if due == swayAt {
            swayAt = now + Double.random(in: 9...17, using: &random)
            sway()
        } else {
            waveAt = now + Double.random(in: 100...160, using: &random)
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
    private var wander: WanderMotion
    private var nextLeg: CGPoint?
    private(set) var automaticReturn = false
    private var remoteScreen: (rect: CGRect, since: Double)?
    private var trip: Trip?
    var isTraveling: Bool { trip != nil }
    var isReturning: Bool { trip?.kind == .home }
    var isJumping: Bool { jumpStart != nil || (activeMode == .relax && !isTraveling && cell.row == 4) }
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
            let runningTime = kind == .home ? duration - Behavior.landingTime : duration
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
        self.wander = WanderMotion(random: random)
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
        nextLeg = nil
        automaticReturn = false
        if mode == .wander { wander.reset(at: now) }
        if mode == .relax || mode == .wander { relaxed.reset(at: now) }
        remoteScreen = nil
        lastPointerMove = now
        autoRelaxing = false
        nextStep = now + 0.7
        cell = .neutral
    }
    mutating func setDelay(_ delay: Double?, now: Double) {
        guard autoRelaxDelay != delay else { return }
        autoRelaxDelay = delay
        if mode == .observe || mode == .follow {
            lastPointerMove = now
            autoRelaxing = false
            heading = nil
        }
    }
    mutating func setMode(_ new: Mode, now: Double) {
        mode = new
        if !isReturning || automaticReturn { reset(now) }
    }
    mutating func place(at p: CGPoint, size: CGSize, in screen: CGRect, now: Double) {
        self.size = size
        center = Workspace.clamp(p, size: size, in: screen)
        reset(now)
    }
    mutating func clickBird(now: Double) {
        guard !isReturning else { return }
        if (activeMode == .relax || mode == .wander) && relaxed.dozing {
            if autoRelaxing {
                reset(now)
                stayUntilPointerMoves()
            } else {
                cell = relaxed.wake(from: cell, at: now, wandering: mode == .wander)
            }
            return
        }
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
    mutating func runHome(to perch: CGPoint, now: Double, automatic: Bool = false) {
        reset(now)
        automaticReturn = automatic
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
            let manual = !automaticReturn
            land(at: run.to, cursor: cursor, now: now)
            if manual { requestLongRest(now: now) }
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

    private func wanderFrame(_ step: Trip, at now: Double, fraction: Double) -> Cell {
        guard step.kind == .hop else { return step.runFrame(at: now) }
        let col = min(4, Int(fraction * 5))
        guard step.approach == .side && (1...3).contains(col) else { return Cell(4, col) }
        return hopFrame(col, step.to.x < step.from.x ? .left : .right)
    }

    private mutating func explore(now: Double, cursor: CGPoint, screens: [CGRect], perch: CGPoint?, inNest: Bool) {
        if let step = trip {
            let t = min(1, max(0, (now - step.start) / step.duration))
            center = step.from.toward(step.to, by: t * t * (3 - 2 * t))
            if t < 1 {
                cell = wanderFrame(step, at: now, fraction: t)
                return
            }
            trip = nil
            if let goal = nextLeg {
                nextLeg = nil
                startWalk(to: goal, now: now, leaving: false)
                return
            }
            wander.arrived(at: now, from: step.from)
            relaxed.reset(at: now)
        }
        wander.update(at: now, inNest: inNest)
        let free = relaxed.available(at: now)
        if free && wander.plan == nil && now >= wander.departAt {
            wander.choose(at: now, from: center, size: size, screen: Workspace.nearest(center, in: screens),
                          cursor: cursor, perch: perch)
        }
        if let plan = wander.plan {
            let obsolete = plan.home ? plan.target != perch : plan.target.distance(to: cursor) < size.width
            if obsolete {
                wander.settle(at: now, inNest: inNest)
                relaxed.reset(at: now)
            } else if now < plan.leaveAt {
                cell = Self.bearing(from: eyes, to: plan.target).map(Cell.gaze) ?? .neutral
                return
            } else if plan.home {
                runHome(to: plan.target, now: now, automatic: true)
                return
            } else {
                wander.plan = nil
                startWalk(to: plan.target, now: now, leaving: inNest)
                return
            }
        }
        if wander.notice(at: now, close: center.distance(to: cursor) < size.width * 1.5, idle: free) {
            cell = Self.bearing(from: eyes, to: cursor).map(Cell.gaze) ?? .neutral
        } else {
            cell = relaxed.frame(at: now, inNest: inNest, departure: wander.departAt)
        }
    }

    private mutating func startWalk(to goal: CGPoint, now: Double, leaving: Bool) {
        let distance = center.distance(to: goal)
        let vertical = abs(goal.x - center.x) < distance * 0.5
        let hop = leaving || distance < size.width * 1.5 || (vertical && !pet.motion.verticalRun)
        var target = goal
        if hop && distance > size.width * 2 {
            target = center.toward(goal, by: size.width * 1.25 / distance)
            nextLeg = goal
        }
        let duration = hop ? 0.78 : min(6, max(1.1, distance / 265))
        let step = Trip(from: center, to: target, start: now, duration: duration, kind: hop ? .hop : .run,
                        approach: vertical ? .vertical : .side)
        trip = step
        cell = wanderFrame(step, at: now, fraction: 0)
    }

    mutating func requestLongRest(now: Double) {
        automaticReturn = false
        if mode == .wander && !isReturning { wander.settle(at: now, inNest: true, manualReturn: true) }
    }

    mutating func tick(now: Double, cursor: CGPoint, screens: [CGRect], perch: CGPoint? = nil, inNest: Bool = false) {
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
        if mode == .observe || mode == .follow {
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
        if mode == .wander {
            explore(now: now, cursor: cursor, screens: screens, perch: perch, inNest: inNest)
            return
        }
        if activeMode == .relax {
            cell = relaxed.frame(at: now, inNest: inNest)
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
