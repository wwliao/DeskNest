import Foundation

// Decide where to go only after settling. The actual run, hop or return
// belongs to Behavior, so dragging and mode changes can cancel it normally.
struct WanderMotion {
    struct Plan {
        let target: CGPoint
        let home: Bool
        let leaveAt: Double
    }

    var plan: Plan?
    private(set) var departAt = 0.0
    private var curiousUntil = 0.0
    private var curiousAgain = 0.0
    private var nearby = false
    private var awaySince = 0.0
    private var perched: Bool?
    private var stops = 0
    private var previousSpot: CGPoint?
    private var random: MotionRandom

    init(random: any RandomNumberGenerator) { self.random = MotionRandom(generator: random) }

    mutating func reset(at now: Double) {
        plan = nil
        perched = nil
        stops = 0
        previousSpot = nil
        nearby = false
        curiousUntil = 0
        curiousAgain = now + 2
        awaySince = now
    }

    mutating func settle(at now: Double, inNest: Bool, manualReturn: Bool = false) {
        if perched == true && !inNest { awaySince = now }
        plan = nil
        perched = inNest
        if inNest {
            stops = 0
            previousSpot = nil
            departAt = now + Double.random(in: manualReturn ? 120...180 : 45...105, using: &random)
        } else {
            departAt = now + Double.random(in: 15...60, using: &random)
        }
    }

    // A canceled plan or an intermediate hop does not expand the range.
    mutating func arrived(at now: Double, from origin: CGPoint) {
        stops = min(stops + 1, 5)
        previousSpot = origin
        settle(at: now, inNest: false)
    }

    mutating func update(at now: Double, inNest: Bool) {
        if perched != inNest {
            settle(at: now, inNest: inNest)
        }
    }

    mutating func notice(at now: Double, close: Bool, idle: Bool) -> Bool {
        defer { nearby = close }
        if idle && close && !nearby && now >= curiousAgain && now + 2 < departAt {
            curiousAgain = now + 12
            if Bool.random(using: &random) { curiousUntil = now + 0.9 }
        }
        return now < curiousUntil
    }

    mutating func choose(at now: Double, from center: CGPoint, size: CGSize, screen: CGRect,
                         cursor: CGPoint, perch: CGPoint?) {
        let departure = now + Double.random(in: 0.55...0.95, using: &random)
        let tired = min(1, max(0, now - awaySince - 105) / 360)
        if let perch, perched == false, (stops >= 2 || tired >= 1), center.distance(to: perch) >= 1,
           Double.random(in: 0...1, using: &random) < 0.15 + 0.85 * tired {
            plan = Plan(target: perch, home: true, leaveAt: departure)
            return
        }

        // Sample a circle around the current stop. Even a late trip stays
        // local. Distant parts of the desktop take several stops to reach.
        let reach = size.width * (1.5 + 0.35 * CGFloat(stops))
        let radius = min(reach, screen.width * 0.28)
        let minimum = size.width * 0.6
        guard radius >= minimum else { departAt = now + 15; return }
        let edge = Double.random(in: 0...1, using: &random) < 0.72
        let phase = CGFloat.random(in: 0..<(2 * .pi), using: &random)
        var best = -CGFloat.infinity
        for i in 0..<32 {
            let angle = phase + CGFloat(i) * .pi / 16
            let length = CGFloat.random(in: minimum...radius, using: &random)
            let candidate = CGPoint(x: center.x + length * cos(angle), y: center.y + length * sin(angle))
            let p = Workspace.clamp(candidate, size: size, in: screen)
            let distance = center.distance(to: p)
            guard distance >= minimum, p.distance(to: cursor) >= size.width * 1.3,
                  perch.map({ p.distance(to: $0) > size.width }) ?? true else { continue }
            let margin = min(p.x - screen.minX, screen.maxX - p.x, p.y - screen.minY, screen.maxY - p.y)
            let backtrack = previousSpot.map { max(0, size.width - p.distance(to: $0)) } ?? 0
            let score = (edge ? -margin : margin) - backtrack + CGFloat.random(in: 0...size.width, using: &random)
            if score > best {
                best = score
                plan = Plan(target: p, home: false, leaveAt: departure)
            }
        }
        if plan == nil { departAt = now + 15 }
    }
}
