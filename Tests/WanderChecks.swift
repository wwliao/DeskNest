import Foundation

extension Checks {
    // The folded wings should spread gradually, then stay rounded through both breaths.
    private static func checkSleepingWidth(_ pet: Pet, book: SpriteBook) {
        func span(_ cell: Cell) -> Int {
            let mask = book[cell].mask
            return (100..<196).map { y in
                mask[(y * 192)..<((y + 1) * 192)].filter { $0 >= 128 }.count
            }.max()!
        }
        let standing = span(Cell(0, 2))
        let widths = (0...6).map { span(Cell(Cell.dozeRow, $0)) }
        check(widths[0] < widths[1] && widths[1] < widths[2] && widths[0...3].max()! * 100 <= standing * 110,
              "\(pet.id) keeps an upright silhouette while nodding: \(widths)")
        check(widths[2] < widths[4] && widths[4] < widths[5] && widths[5] * 100 >= standing * 122 &&
              abs(widths[5] - widths[6]) <= 4, "\(pet.id) settles into a wider nap: \(widths)")
    }

    // Count the visible slate and gray foot fills in the bundled drawings.
    // The nest rim would otherwise conceal a standing leg in a crouched pose.
    private static func checkSleepingFeet(_ pet: Pet, book: SpriteBook) {
        let reference = book[Cell(0, 2)]
        let standingPixels = reference.picture.dataProvider!.data! as Data
        let floor = reference.mask.lastIndex { $0 >= 128 }! / 192
        func visibleFoot(_ cell: Cell, left: Bool) -> Int {
            let pose = book[cell]
            check(pose.mask.lastIndex { $0 >= 128 }! / 192 == floor, "toes stay planted in \(cell)")
            let picture = pose.picture
            let bytes = picture.dataProvider!.data! as Data
            var count = 0
            for y in 310..<picture.height {
                for x in (left ? 105..<168 : 168..<230) {
                    let i = y * picture.bytesPerRow + 4 * x
                    // Only sample pixels occupied by toes or ankles in the standing pose.
                    let r = Int(standingPixels[i]), g = Int(standingPixels[i+1]), b = Int(standingPixels[i+2])
                    guard standingPixels[i+3] > 235, (41...129).contains(r),
                          abs(r-g) < 12, abs(r-b) < 18 else { continue }
                    if abs(Int(bytes[i]) - r) < 4 && abs(Int(bytes[i+1]) - g) < 4 &&
                        abs(Int(bytes[i+2]) - b) < 4 && bytes[i+3] > 235 {
                        count += 1
                    }
                }
            }
            return count
        }
        for left in [true, false] {
            let standing = visibleFoot(Cell(0, 2), left: left)
            let feet = (0...6).map { visibleFoot(Cell(Cell.dozeRow, $0), left: left) }
            check(standing > feet[0] && zip(feet, feet.dropFirst()).prefix(5).allSatisfy { $0 > $1 },
                  "\(pet.id) covers each foot as the body lowers: \(standing) -> \(feet)")
            check(feet[3] > standing / 3 && feet[5] < standing / 10 && abs(feet[6] - feet[5]) <= 3,
                  "\(pet.id) tucks toes in a nap and keeps them still while breathing: \(feet)")
        }
    }

    // The bundled birds have cyan or orange bills. Track the bill through
    // the crouch independently of the crest and chest expanding below it.
    private static func checkNapAlignment(_ book: SpriteBook) {
        func billCenter(_ cell: Cell) -> Int {
            let image = book[cell].picture
            let bytes = image.dataProvider!.data! as Data
            var sum = 0, count = 0
            for y in 70..<300 {
                for x in 110...225 {
                    let i = y * image.bytesPerRow + x * 4
                    let r = bytes[i], g = bytes[i+1], b = bytes[i+2]
                    if (r < 100 && g > 160 && b > 160) || (r > 210 && g > 85 && b < 90) {
                        sum += x
                        count += 1
                    }
                }
            }
            check(count > 100, "locate closed-eye bill")
            return sum / count
        }
        let center = billCenter(Cell(0, 2))
        for col in 4...6 {
            check(abs(billCenter(Cell(Cell.dozeRow, col)) - center) <= 2, "keep head centered during nest sleep")
        }
    }

    private static func checkSleepGestures(_ pet: Pet) {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let size = PetSize.medium.dimensions
        let perch = Home(on: screen).perch(size: size)
        // This twenty-minute replay includes a brief rest after a deep nap.
        var bird = Behavior(pet: pet, mode: .relax, center: perch, size: size, now: 0, random: TestRandom(seed: 3))
        var frames = [Cell]()
        for tick in 0..<(1200 * 30) {
            bird.tick(now: Double(tick) / 30, cursor: .zero, screens: [screen], perch: perch, inNest: true)
            frames.append(bird.cell)
        }
        // Exclude blinks and keep half-open peeks inside the same sleep.
        let rests = frames.split { cell in
            cell.row != Cell.dozeRow && !(cell.row == 0 && (1...3).contains(cell.col))
        }.filter { $0.count > 30 && $0.endIndex < frames.endIndex }
        check((7...11).contains(rests.count) && zip(rests, rests.dropFirst()).allSatisfy {
            $1.startIndex - $0.endIndex >= 75 * 30
        }, "spend at least 75 seconds awake between rests")
        var dozed = false, slept = false, briefAfterNap = false
        for rest in rests {
            let gesture = rest.reduce(into: [Cell]()) { if $0.last != $1 { $0.append($1) } }
            let columns = gesture.filter { $0.row == Cell.dozeRow }.map(\.col)
            if columns.isEmpty {
                check((85...240).contains(rest.count), "short rests last about three to eight seconds")
                if slept { briefAfterNap = true }
                continue
            }
            if columns.contains(5) {
                check(!columns.contains(3) && columns.contains(6), "settle directly into breathing without nodding")
                let breaths = gesture[gesture.firstIndex(of: Cell(Cell.dozeRow, 5))!...gesture.lastIndex(of: Cell(Cell.dozeRow, 6))!]
                check(breaths.allSatisfy { $0.row == Cell.dozeRow && $0.col >= 5 }, "no peeking during a nap")
                slept = true
            } else {
                check(columns.max() == 3 && columns.filter { $0 == 3 }.count >= 2,
                      "repeat a clear head dip without curling up")
                check(gesture.dropLast().contains(Cell(0, 3)), "lift the head and peek between nods")
                dozed = true
            }
        }
        check(dozed && slept && briefAfterNap, "a bird can still rest briefly after a deep nap")
    }

    static func checkRestAndWander(_ pet: Pet, book: SpriteBook) {
        let screen = CGRect(x: -1280, y: -120, width: 1280, height: 800)
        let screens = [screen, CGRect(x: 0, y: 0, width: 1440, height: 900)]
        let cursor = CGPoint(x: -640, y: 200)
        let size = PetSize.medium.dimensions
        let perch = Home(on: screen).perch(size: size)
        if pet.motion.dozing {
            if pickerOrder.contains(pet.id) {
                checkSleepingFeet(pet, book: book)
                checkSleepingWidth(pet, book: book)
                checkNapAlignment(book)
            }
            checkSleepGestures(pet)
            // Blink and rest share the closed-eye drawing but respond differently.
            var resting = Behavior(pet: pet, mode: .relax, center: cursor, size: size, now: 0, random: TestRandom())
            var blink = false, rest = false, closed = 0
            for tick in 0...1800 {
                let now = Double(tick) / 30
                resting.tick(now: now, cursor: cursor, screens: screens)
                closed = resting.cell == Cell(0, 2) ? closed + 1 : 0
                if closed == 1 && now < 10 {
                    var clicked = resting
                    clicked.clickBird(now: now)
                    blink = clicked.isJumping
                }
                if closed == 30 {
                    resting.clickBird(now: now)
                    check(!resting.isJumping && resting.cell == Cell(0, 3), "closed-eye rest wakes in place")
                    rest = true
                    break
                }
            }
            check(blink && rest, "distinguish a blink from a long rest")
            for mode in [Mode.relax, .observe, .follow] {
                var bird = Behavior(pet: pet, mode: mode, center: perch, size: size, now: 0, random: TestRandom())
                bird.stayUntilPointerMoves()
                var columns = Set<Int>()
                for tick in 0...(1200 * 10) {
                    let now = Double(tick) / 10
                    bird.tick(now: now, cursor: cursor, screens: screens, perch: perch, inNest: true)
                    guard bird.cell.row == Cell.dozeRow else { continue }
                    let col = bird.cell.col
                    check(now >= 60 && (col < 4 || now >= 180), "settle before nodding and curling up")
                    guard columns.insert(col).inserted else { continue }
                    var waking = bird
                    waking.tick(now: now, cursor: CGPoint(x: cursor.x + 1, y: cursor.y), screens: screens,
                                perch: perch, inNest: true)
                    check(waking.mode == mode && (mode == .relax ? waking.cell == bird.cell :
                        waking.activeMode == mode && (waking.isLooking || waking.isTraveling)), "only Auto Relax wakes on movement")
                    waking = bird
                    waking.clickBird(now: now)
                    check(!waking.isJumping && waking.center == perch && waking.mode == mode,
                          "a sleeping bird wakes without jumping or changing mode")
                    waking.tick(now: now + 0.7, cursor: cursor, screens: screens, perch: perch, inNest: true)
                    check(!waking.isJumping && waking.cell.row != Cell.dozeRow && waking.center == perch,
                          "finish waking on the perch")
                    waking.clickBird(now: now + 0.8)
                    check(waking.isJumping, "the next click while awake jumps")
                    waking = bird
                    waking.tick(now: now + 0.01, cursor: cursor, screens: screens)
                    check(waking.cell == .neutral, "hide nest during nap")
                    if columns.count == 7 { break }
                }
                check(columns == Set(0...6), "complete nod and breathing poses")
            }
        }

        for option in PetSize.allCases {
            let size = option.dimensions
            let home = Home(on: screen).perch(size: size)
            var bird = Behavior(pet: pet, mode: .wander, center: home, size: size, now: 0,
                                delay: 0.5, random: TestRandom(seed: 4))
            var nap = false, left = false, landed = false
            for tick in 0...6000 {
                let now = Double(tick) / 10
                let previous = bird
                bird.tick(now: now, cursor: cursor, screens: screens, perch: home, inNest: previous.center == home)
                check(bird.activeMode == .wander && book.frames[bird.cell] != nil, "Wander uses its own clock and poses")
                check(screen.contains(bird.bodyFrame), "Wander stays on the bird's display")
                if !nap && bird.cell == Cell(Cell.dozeRow, 6) {
                    var waking = bird
                    waking.clickBird(now: now)
                    waking.tick(now: now + 0.7, cursor: cursor, screens: screens, perch: home, inNest: true)
                    check(waking.mode == .wander && waking.cell == .neutral && waking.center == home &&
                          !waking.isJumping, "a click wakes Wander on the perch")
                    nap = true
                }
                if !previous.isTraveling && bird.isTraveling {
                    check(previous.isLooking, "look before leaving")
                    if !left {
                        check(now >= 45 && bird.cell.row == 4, "rest before hopping out")
                        left = true
                    }
                    var stopped = bird
                    stopped.setMode(.relax, now: now)
                    check(!stopped.isTraveling && stopped.cell == .neutral, "mode switch cancels autonomous travel")
                }
                if previous.isTraveling && !bird.isTraveling {
                    if previous.isReturning {
                        landed = bird.center == home
                        break
                    }
                    check(bird.center.distance(to: cursor) >= size.width * 1.3, "choose a spot away from the pointer")
                }
            }
            check(left && landed && (!pet.motion.dozing || nap), "nap, depart and return on a negative display")
        }
        print("PASS  Dozing, waking, exploration and autonomous return for", pet.id)
    }

    private static func checkExplorationRange() {
        let screen = CGRect(x: -1440, y: -100, width: 1440, height: 900)
        let cursor = CGPoint(x: screen.midX, y: screen.midY)
        for option in PetSize.allCases {
            let size = option.dimensions
            let home = Home(on: screen).perch(size: size)
            var expanded = false
            for seed in 1...8 {
                var bird = Behavior(pet: .hoshi, mode: .wander, center: home, size: size,
                                    now: 0, random: TestRandom(seed: UInt64(seed)))
                var origin = home
                var stops = 0
                for tick in 0...3600 {
                    let now = Double(tick) / 5
                    let moving = bird.isTraveling
                    bird.tick(now: now, cursor: cursor, screens: [screen], perch: home, inNest: bird.center == home)
                    guard moving && !bird.isTraveling else { continue }
                    if bird.center == home {
                        check(stops >= 2, "explore nearby before returning")
                        stops = 0
                    } else {
                        let distance = bird.center.distance(to: origin)
                        let limit = min(1.5 + CGFloat(stops) * 0.35, 3.25) * size.width
                        check(distance <= min(limit, screen.width * 0.28) + 0.01,
                              "seed \(seed), stop \(stops + 1) exceeded local range: \(distance)")
                        if distance > 1.8 * size.width { expanded = true }
                        stops += 1
                    }
                    origin = bird.center
                }
            }
            check(expanded, "later stops can venture farther out")
        }
    }

    static func checkWanderSession() {
        checkExplorationRange()
        let screen = CGRect(x: 0, y: 0, width: 1280, height: 800)
        let cursor = CGPoint(x: 250, y: 250)
        let nest = Nest(preferences: nil, pets: pets, screens: [screen], now: 0)
        nest.select(.hoshi, now: 0, random: TestRandom())
        nest.setMode(.wander, now: 0)
        nest.drag(to: cursor, cursor: cursor, now: 0, released: true)
        var schedule = WanderMotion(random: TestRandom())
        schedule.settle(at: 0, inNest: true)
        schedule.settle(at: 600, inNest: false)
        schedule.choose(at: 620, from: cursor, size: PetSize.medium.dimensions, screen: screen,
                        cursor: cursor, perch: Home(on: screen).perch(size: PetSize.medium.dimensions))
        check(schedule.plan?.home == false, "time asleep at home does not count as time exploring")

        let restored = Nest(preferences: nest.preferences, pets: pets, screens: [screen], now: 0)
        check(restored.model?.mode == .wander && restored.model?.center == cursor, "restore a wandering bird")
        nest.nestVisible = false
        for t in 0...500 {
            nest.tick(now: Double(t), cursor: cursor)
            check(!nest.atHome && !nest.model!.isReturning, "no return to a hidden nest")
            if t < 15 { check(nest.model!.center == cursor, "pause where dropped") }
        }
        nest.nestVisible = true
        for t in 501...600 {
            nest.tick(now: Double(t), cursor: cursor)
            if nest.model!.isReturning { break }
        }
        check(nest.model!.automaticReturn && !nest.canMoveNest, "autonomous return locks the nest")
        nest.nestVisible = false
        nest.tick(now: 601, cursor: cursor)
        check(!nest.atHome && !nest.model!.isReturning, "hide nest to cancel the autonomous return")
        nest.returnToNest(now: 602)
        nest.tick(now: 606, cursor: cursor)
        for t in 607...725 {
            nest.tick(now: Double(t), cursor: cursor)
            check(nest.atHome && !nest.model!.isTraveling, "stay at least two minutes after a manual return")
        }
    }
}
