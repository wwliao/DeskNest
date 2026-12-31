import Foundation

extension Checks {
    private static func checkNestPosition(_ screen: CGRect, external: CGRect) {
        let screens = [screen, external]
        let suite = "DeskNest.Tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let saved = """
        {"delay":8,"nestVisible":true,"selected":"Tsuki","pets":{
            "Tsuki":{"mode":"Relax","size":"Small","clickThrough":false,"autoRelax":false}
        }}
        """
        defaults.set(Data(saved.utf8), forKey: Preferences.key)
        let nest = Nest(preferences: Preferences.load(from: defaults), pets: pets, screens: screens, now: 0)
        let original = nest.homeFrame
        check(original.midX == screen.maxX - 88 && nest.size == .small && !nest.autoRelax &&
              nest.delay == 8 && nest.model?.mode == .relax, "load preferences without a nest position")
        let target = CGPoint(x: -780, y: 390.5)
        nest.moveNest(to: target, cursor: target, now: 1)
        check(nest.homeFrame.midX == -780 && nest.homeFrame.midY == 390.5,
              "move the shared nest to a second display")
        let moved = nest.homeFrame
        let seat = NestGeometry.seat.applying(NestGeometry.transform(in: moved))
        for pet in pets {
            nest.select(pet, now: 2)
            for size in PetSize.allCases {
                nest.resize(size, now: 3)
                let bird = nest.model!
                check(nest.atHome && nest.homeFrame == moved && bird.center.x == seat.x &&
                      abs(bird.center.y - size.dimensions.height * 0.45 - seat.y) < 0.01,
                      "a perched bird moves with the nest and keeps its footing across sizes and pets")
            }
        }
        nest.preferences.save(to: defaults)
        let restored = Nest(preferences: Preferences.load(from: defaults), pets: pets, screens: screens, now: 4)
        check(restored.homeFrame == moved && restored.model?.center == nest.model?.center,
              "restore the nest and bird on the saved display")
        restored.changeScreens([screen], now: 5)
        check(restored.homeFrame == original && screen.contains(restored.model!.center), "recover after display removal")
        nest.clickThrough = true
        nest.moveNest(to: .zero, cursor: .zero, now: 6)
        check(!nest.canMoveNest && nest.homeFrame == moved, "Click Through disables nest dragging")
        nest.clickThrough = false
        nest.nestVisible = false
        nest.moveNest(to: .zero, cursor: .zero, now: 7)
        check(!nest.canMoveNest && nest.homeFrame == moved, "hidden nest keeps its position")
        nest.nestVisible = true
        nest.show(false, now: 8)
        let corner = CGPoint(x: screen.minX, y: screen.maxY)
        nest.moveNest(to: corner, cursor: corner, now: 9)
        nest.show(true, now: 10)
        let bird = nest.model!
        let bounds = CGRect(x: bird.center.x - bird.size.width / 2, y: bird.center.y - bird.size.height / 2,
                            width: bird.size.width, height: bird.size.height)
        check(screen.contains(nest.homeFrame) && screen.contains(bounds) && nest.homeFrame.midX == bird.center.x,
              "keep the nest and returning bird visible at the edge")
        nest.reset(now: 11)
        check(nest.homeFrame == original && nest.preferences.nestCenter == nil, "reset the nest to the lower right")
    }

    private static func checkBirdDrop(_ screen: CGRect, external: CGRect) {
        let screens = [screen, external]
        let away = CGPoint(x: 320, y: 420)
        let target = CGPoint(x: -840, y: 350)
        for pet in pets {
            for size in PetSize.allCases {
                for mode in Mode.allCases {
                    let nest = Nest(preferences: nil, pets: pets, screens: screens, now: 0)
                    nest.select(pet, now: 0)
                    nest.resize(size, now: 0)
                    nest.setMode(mode, now: 0)
                    nest.moveNest(to: target, cursor: target, now: 1)
                    let perch = nest.model!.center
                    let home = nest.homeFrame
                    let near = CGPoint(x: perch.x + 12, y: perch.y + 8)
                    let grip = CGPoint(x: near.x, y: near.y + size.dimensions.height * 0.2)
                    nest.drag(to: near, cursor: grip, now: 2)
                    check(!nest.atHome && nest.model!.center == near, "cross the nest without snapping")
                    nest.drag(to: away, cursor: away, now: 3, released: true)
                    check(!nest.atHome && nest.preferences.pets[pet.id]?.center == away, "release away from the nest")
                    nest.drag(to: near, cursor: grip, now: 4, released: true)
                    check(nest.atHome && nest.model!.center == perch && !nest.model!.isTraveling,
                          "drop with feet in the nest and the pointer above the rim")
                    check(nest.homeFrame == home && nest.model!.mode == mode && nest.preferences.pets[pet.id]?.center == nil,
                          "keep the nest and mode and save the perched state")
                    let restored = Nest(preferences: nest.preferences, pets: pets, screens: screens, now: 5)
                    check(restored.atHome && restored.model!.center == perch, "restore after a manual drop")
                    nest.tick(now: 5, cursor: grip)
                    check(nest.atHome && nest.model!.center == perch, "stay perched while the pointer rests")
                    nest.moveNest(to: away, cursor: away, now: 6)
                    check(nest.atHome && nest.model!.center.x == away.x && nest.model!.center != perch,
                          "a manually perched bird moves with the nest")
                }
            }
        }

        let nest = Nest(preferences: nil, pets: pets, screens: screens, now: 0)
        nest.select(.tsuki, now: 0)
        nest.setMode(.follow, now: 0)
        let perch = nest.model!.center
        let rim = CGPoint(x: nest.homeFrame.midX, y: nest.homeFrame.midY)
        nest.nestVisible = false
        nest.drag(to: perch, cursor: perch, now: 1, released: true)
        check(!nest.atHome && !nest.nestVisible, "ignore a hidden nest")
        nest.nestVisible = true
        nest.moveNest(to: rim, cursor: rim, now: 2)
        check(!nest.atHome, "keep the bird free until the nest is released")
        let beside = CGPoint(x: nest.homeFrame.minX - 10, y: perch.y)
        nest.drag(to: beside, cursor: beside, now: 3, released: true)
        check(!nest.atHome && nest.model!.center == beside, "a wing overlapping the nest is not a drop")
        nest.clickThrough = true
        nest.drag(to: perch, cursor: perch, now: 3.1, released: true)
        check(!nest.atHome && nest.model!.center == beside, "Click Through ignores a drop")
        nest.clickThrough = false
        nest.drag(to: away, cursor: away, now: 4)
        nest.returnToNest(now: 5)
        nest.drag(to: away, cursor: away, now: 5.1)
        nest.drag(to: CGPoint(x: rim.x, y: rim.y - 10), cursor: rim, now: 5.2, released: true)
        check(nest.atHome && nest.canMoveNest && nest.model!.center == perch, "release over the rim after cancelling a run")
        nest.tick(now: 6.2, cursor: away)
        nest.tick(now: 6.4, cursor: away)
        check(!nest.atHome && nest.model!.center != perch, "Follow notices the first pointer move after release")
        nest.drag(to: perch, cursor: perch, now: 7, released: true)
        nest.tick(now: 13, cursor: perch)
        check(nest.atHome && nest.model!.activeMode == .relax, "a manual landing still allows Auto Relax")
        print("PASS  Drop onto the nest, missed drops, relaunch, moving the nest and Follow")
    }

    private static func checkNestDrop(_ screen: CGRect, external: CGRect) {
        let screens = [screen, external]
        let target = CGPoint(x: -850, y: 210.5)
        let home = Home(on: external, center: target)
        // Hold the rim away from the bird. Only the position of its feet should matter.
        let grip = CGPoint(x: target.x + 42, y: target.y - 4)
        let away = CGPoint(x: 450, y: 330.5)
        for pet in pets {
            for size in PetSize.allCases {
                for mode in Mode.allCases {
                    let nest = Nest(preferences: nil, pets: pets, screens: screens, now: 0)
                    nest.select(pet, now: 0)
                    nest.resize(size, now: 0)
                    nest.setMode(mode, now: 0)
                    let perch = home.perch(size: size.dimensions)
                    let standing = CGPoint(x: perch.x - 16, y: perch.y + 8)
                    nest.drag(to: standing, cursor: standing, now: 1, released: true)
                    nest.moveNest(to: target, cursor: grip, now: 2)
                    check(!nest.atHome && nest.model!.center == standing, "pass under the bird without picking it up")
                    nest.moveNest(to: away, cursor: away, now: 3, released: true)
                    check(!nest.atHome && nest.model!.center == standing, "release elsewhere after passing under the feet")
                    nest.moveNest(to: target, cursor: grip, now: 4, released: true)
                    check(nest.atHome && nest.homeFrame == home.frame && nest.model!.center == perch,
                          "release an empty nest under the bird's feet to perch it")
                    check(!nest.model!.isTraveling && nest.model!.mode == mode && nest.preferences.pets[pet.id]?.center == nil,
                          "land immediately and preserve the selected mode")
                    let restored = Nest(preferences: nest.preferences, pets: pets, screens: screens, now: 5)
                    check(restored.atHome && restored.model!.center == perch, "relaunch after dropping the nest")
                    nest.tick(now: 5, cursor: grip)
                    check(nest.atHome, "stay seated at the release pointer")
                    nest.moveNest(to: away, cursor: away, now: 6)
                    check(nest.atHome && nest.model!.center.x == away.x, "carry the bird on the next drag")
                }
            }
        }

        let nest = Nest(preferences: nil, pets: pets, screens: screens, now: 0)
        nest.select(.yaya, now: 0)
        nest.setMode(.follow, now: 0)
        let bird = home.perch(size: nest.size.dimensions)
        nest.drag(to: bird, cursor: bird, now: 1, released: true)
        nest.moveNest(to: bird, cursor: bird, now: 2, released: true)
        check(!nest.atHome && nest.model!.center == bird, "a nest over the torso misses the feet")
        nest.show(false, now: 3)
        nest.moveNest(to: target, cursor: grip, now: 4, released: true)
        nest.show(true, now: 5)
        check(!nest.atHome && nest.homeFrame == home.frame, "move the nest without collecting a hidden bird")
        nest.moveNest(to: away, cursor: away, now: 6, released: true)
        nest.clickThrough = true
        nest.moveNest(to: target, cursor: grip, now: 7, released: true)
        check(!nest.atHome && nest.homeFrame.midX == away.x, "Click Through blocks a nest drop")
        nest.clickThrough = false
        nest.moveNest(to: target, cursor: grip, now: 8, released: true)
        nest.tick(now: 8.1, cursor: CGPoint(x: -360, y: 460))
        nest.tick(now: 8.3, cursor: CGPoint(x: -360, y: 460))
        check(!nest.atHome && nest.model!.center != bird, "Follow resumes on movement after dropping the nest")
        print("PASS  Drop the nest under a bird, pass through, miss, visibility and Follow")
    }

    private static func checkNestLock(_ screen: CGRect, external: CGRect) {
        let start = CGPoint(x: 710, y: 300)
        let destination = CGPoint(x: -940, y: 510.5)
        let other = CGPoint(x: 252, y: 240.5)
        for pet in pets {
            for mode in Mode.allCases {
                let nest = Nest(preferences: nil, pets: pets, screens: [screen, external], now: 0)
                nest.select(pet, now: 0)
                nest.setMode(mode, now: 0)
                nest.drag(to: start, cursor: start, now: 1)
                nest.moveNest(to: destination, cursor: destination, now: 2)
                let frame = nest.homeFrame
                check(nest.model?.center == start && !nest.atHome, "moving an empty nest leaves the bird in place")
                nest.returnToNest(now: 3)
                var sawHop = false
                for step in 0...240 {
                    let t = 3 + Double(step) / 60
                    check(!nest.canMoveNest, "lock starts with the command and lasts through the hop")
                    nest.moveNest(to: other, cursor: other, now: t, released: true)
                    check(nest.homeFrame == frame && nest.preferences.nestCenter == destination, "ignore a locked drag")
                    if step == 24 { nest.resize(.large, now: t) }
                    nest.tick(now: t, cursor: other)
                    if nest.model!.cell.row == 4 { sawHop = true }
                    if nest.atHome { break }
                }
                check(sawHop && nest.atHome && nest.canMoveNest && nest.model!.center.x == destination.x &&
                      nest.homeFrame == frame, "land at the locked destination and immediately unlock")
                nest.moveNest(to: other, cursor: other, now: 8)
                check(nest.homeFrame.midX == other.x && nest.model!.center.x == other.x, "move again after landing")
                nest.drag(to: start, cursor: start, now: 9)
                nest.returnToNest(now: 9)
                nest.drag(to: start, cursor: start, now: 9.1)
                check(nest.canMoveNest && !nest.atHome, "cancelling a return by dragging the bird releases the lock")
            }
        }
        print("PASS  Movable nest, saved position, display changes and return lock")
    }

    private static func checkReturnClicks(_ screen: CGRect) {
        let start = CGPoint(x: 260, y: 450)
        for pet in pets {
            for size in PetSize.allCases {
                for mode in Mode.allCases {
                    let nest = Nest(preferences: nil, pets: pets, screens: [screen], now: 0)
                    nest.select(pet, now: 0)
                    nest.resize(size, now: 0)
                    nest.setMode(mode, now: 0)
                    let perch = nest.model!.center
                    let home = nest.homeFrame
                    nest.drag(to: start, cursor: start, now: 1, released: true)
                    nest.returnToNest(now: 2)
                    var clickedDuringHop = false
                    for step in 1...240 {
                        let t = 2 + Double(step) / 60
                        nest.tick(now: t, cursor: start)
                        if nest.atHome { break }
                        let bird = nest.model!
                        let hopping = bird.cell.row == 4
                        if step == 30 || (hopping && !clickedDuringHop) {
                            nest.clickBird(now: t)
                            check(nest.model!.isReturning && !nest.model!.isJumping && !nest.canMoveNest,
                                  "a click must preserve the return and nest lock")
                            check(nest.model!.center == bird.center && nest.model!.cell == bird.cell,
                                  "a click must preserve the current position and pose")
                            nest.moveNest(to: start, cursor: start, now: t, released: true)
                            check(nest.homeFrame == home, "the nest stays locked after a click")
                            if hopping { clickedDuringHop = true }
                        }
                    }
                    check(clickedDuringHop && nest.atHome && nest.model!.center == perch && nest.canMoveNest,
                          "finish the hop at the original perch and unlock the nest")
                    nest.clickBird(now: 6)
                    check(nest.model!.isJumping, "a click can trigger a jump again after landing")
                    nest.drag(to: start, cursor: start, now: 7, released: true)
                    nest.returnToNest(now: 8)
                    nest.clickBird(now: 8.1)
                    nest.drag(to: start, cursor: start, now: 8.2, released: true)
                    check(!nest.model!.isReturning && !nest.atHome && nest.canMoveNest,
                          "dragging the bird still cancels a return after an ignored click")
                }
            }
        }
        print("PASS  Ignore clicks during the run and hop, allow drag cancellation and jump after landing")
    }

    private static func checkReturnControls(_ screen: CGRect, external: CGRect) {
        let nest = Nest(preferences: nil, pets: pets, screens: [screen, external], now: 0)
        nest.select(.yaya, now: 0)
        nest.returnToNest(now: 0)
        check(nest.atHome && !nest.model!.isTraveling, "no extra run when already perched")
        let start = CGPoint(x: 260, y: 450)
        nest.drag(to: start, cursor: start, now: 1)
        nest.show(false, now: 1)
        nest.nestVisible = false
        nest.returnToNest(now: 2)
        check(nest.nestVisible && !nest.hidden && nest.model!.center == start, "reveal both before running")
        nest.tick(now: 2.3, cursor: start)
        let midway = nest.model!.center
        nest.returnToNest(now: 2.3)
        check(nest.model!.center == midway && !nest.atHome, "repeat return without moving the bird")
        let restored = Nest(preferences: nest.preferences, pets: pets, screens: [screen], now: 3)
        check(restored.atHome && restored.selected == .yaya, "restore at the destination after quitting mid-run")
        nest.resize(.large, now: 3)
        nest.setMode(.relax, now: 3)
        check(nest.model!.isReturning && nest.rate == 60, "continue after resize and mode change")
        nest.tick(now: 7, cursor: start)
        check(nest.atHome && nest.rate == 30 && nest.model!.center == Home(on: screen).perch(size: nest.size.dimensions),
              "land at the new size and resume Relax")

        nest.drag(to: start, cursor: start, now: 8)
        nest.returnToNest(now: 8)
        nest.changeScreens([external, screen], now: 8.1)
        nest.tick(now: 8.3, cursor: start)
        check(nest.model!.cell.row == 2 && nest.model!.center.x < start.x, "run left toward the new main display")
        nest.tick(now: 12, cursor: start)
        check(nest.atHome && nest.model!.center == Home(on: external).perch(size: nest.size.dimensions),
              "land on the new main display")
        nest.drag(to: start, cursor: start, now: 13)
        nest.returnToNest(now: 13)
        nest.tick(now: 13.1, cursor: start)
        nest.drag(to: start, cursor: start, now: 13.2)
        nest.tick(now: 18, cursor: start)
        check(!nest.atHome && !nest.model!.isTraveling && nest.model!.center == start, "drag cancels return")

        nest.returnToNest(now: 19)
        nest.show(false, now: 19.1)
        nest.show(true, now: 20)
        check(nest.atHome && !nest.model!.isTraveling, "finish a hidden return at the perch")
        nest.drag(to: start, cursor: start, now: 21)
        nest.returnToNest(now: 21)
        nest.select(.tsuki, now: 21.1)
        nest.select(.yaya, now: 21.2)
        check(nest.atHome && nest.model!.mode == .relax && nest.size == .large,
              "switching during a return restores the bird at home with its own settings")
    }

    static func checkNest() {
        let screen = CGRect(x: 0, y: 80, width: 1512, height: 865)
        let external = CGRect(x: -1680, y: -130, width: 1680, height: 982)
        let screens = [screen, external]
        checkNestPosition(screen, external: external)
        checkBirdDrop(screen, external: external)
        checkNestDrop(screen, external: external)
        checkNestLock(screen, external: external)
        checkReturnClicks(screen)
        checkReturnControls(screen, external: external)
        let n = Nest(preferences: nil, pets: pets, screens: screens, now: 0)
        check(n.selected == nil && n.rate == 0, "chooser precedes first pet")
        n.select(.tsuki, now: 1)
        let home = n.homeFrame
        check(n.selected == .tsuki && n.model?.mode == .observe && n.size == .medium, "single pet startup")
        check(n.nestVisible && !n.clickThrough && n.atHome && n.autoRelax && n.delay == 5.5, "default settings")
        check(screen.contains(home) && home.midX == screen.maxX - 88 && home.minY == screen.minY + 9, "lower-right nest")
        for size in PetSize.allCases {
            n.resize(size, now: 2)
            let p = n.model!.center
            check(p.x == home.midX && home.contains(CGPoint(x: p.x, y: p.y - size.dimensions.height * 0.45)), "feet inside nest")
        }
        let p = n.model!.center
        n.nestVisible = false
        check(n.model?.center == p && !n.hidden, "toggling nest does not move or hide bird")
        let pt = CGPoint(x: -730, y: 300)
        n.drag(to: pt, cursor: pt, now: 3)
        n.clickThrough = true
        n.setMode(.follow, now: 4)
        n.setAutoRelax(false, now: 4)
        n.setDelay(8, now: 4)
        n.select(.yaya, now: 5)
        check(n.model?.pet == .yaya && n.selected == .yaya && n.atHome, "replaces previous pet")
        check(n.size == .medium && !n.clickThrough && n.autoRelax && n.delay == 8, "independent settings")
        check(!n.nestVisible, "global nest visibility")
        n.setMode(.relax, now: 6)
        n.resize(.small, now: 6)
        n.tick(now: 7, cursor: pt)
        check(n.rate == 30 && n.model?.activeMode == .relax, "manual Relax")
        n.show(false, now: 8)
        check(n.rate == 0 && n.hidden, "stop hidden timers")
        n.select(.hoshi, now: 8.1)
        check(n.atHome && n.size == .medium && n.model?.mode == .observe && n.autoRelax &&
              !n.hidden && !n.clickThrough, "Hoshi starts with his own defaults")
        let hoshiPoint = CGPoint(x: 450, y: 320)
        n.drag(to: hoshiPoint, cursor: hoshiPoint, now: 8.2)
        n.setMode(.relax, now: 8.3)
        n.setAutoRelax(false, now: 8.4)
        n.select(.tsuki, now: 9)
        check(n.model?.center == pt && n.clickThrough && n.size == .large && !n.autoRelax, "independent state")
        check(n.model?.mode == .follow && !n.hidden && n.rate == 60, "resume Follow")
        let data = try! JSONEncoder().encode(n.preferences)
        let copy = try! JSONDecoder().decode(Preferences.self, from: data)
        let restored = Nest(preferences: copy, pets: pets, screens: screens, now: 10)
        check(restored.preferences == n.preferences && !restored.nestVisible, "relaunch with nest hidden")
        restored.returnToNest(now: 11)
        check(restored.nestVisible && !restored.atHome && restored.model?.center == pt,
              "return reveals the nest and starts at the bird's current position")
        let cursor = CGPoint(x: 60, y: 800)
        var ranOnMain = false, ranOnExternal = false
        for i in 1...300 {
            restored.tick(now: 11 + Double(i)/60, cursor: cursor)
            let bird = restored.model!
            let display = Workspace.nearest(bird.center, in: screens)
            check(Workspace.clamp(bird.center, size: bird.size, in: display) == bird.center,
                  "return stays visible between displays")
            if bird.cell.row == 1 {
                if display == screen { ranOnMain = true } else { ranOnExternal = true }
            }
        }
        check(ranOnMain && ranOnExternal && restored.atHome && restored.model?.center == p,
              "run from the external display to the main perch")
        for i in 301...720 {
            restored.tick(now: 11 + Double(i)/60, cursor: cursor)
            check(restored.model?.center == p && restored.model?.activeMode == .follow, "park until cursor moves")
        }
        restored.tick(now: 24, cursor: CGPoint(x:100,y:790))
        restored.tick(now: 24.2, cursor: CGPoint(x:100,y:790))
        check(!restored.atHome && restored.model!.center != p, "Follow leaves nest")
        restored.setAutoRelax(true, now: 25)
        restored.tick(now: 32.99, cursor: CGPoint(x:100,y:790))
        check(restored.rate == 60, "custom idle delay before deadline")
        restored.tick(now: 33, cursor: CGPoint(x:100,y:790))
        check(restored.rate == 30 && restored.model?.mode == .follow, "auto relax does not replace Follow")
        restored.tick(now: 33.1, cursor: cursor)
        check(restored.rate == 60, "resume immediately")
        restored.select(.hoshi, now: 33.5)
        check(restored.selected == .hoshi && restored.model?.center == hoshiPoint &&
              restored.size == .medium && restored.model?.mode == .relax && !restored.autoRelax,
              "restore Hoshi independently after switching away and relaunching")
        restored.select(.yaya, now: 34)
        check(restored.model?.mode == .relax && restored.size == .small, "second pet restored")
        restored.changeScreens([external], now: 35)
        check(external.contains(restored.homeFrame) && external.contains(restored.model!.center), "monitor change")
        restored.reset(now: 36)
        check(restored.delay == 5.5 && restored.nestVisible && restored.selected == .yaya && restored.size == .medium, "reset settings")
        restored.select(.tsuki, now: 37)
        check(restored.autoRelax && restored.size == .medium && restored.atHome && !restored.clickThrough, "reset inactive profile")
        print("PASS  Single selection, nest, all profiles, visibility, custom idle time, display changes and reset")
    }
}
