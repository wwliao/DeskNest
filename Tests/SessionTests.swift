import Foundation

extension Checks {
    private static func checkReturnControls(_ screen: CGRect, external: CGRect) {
        let nest = Nest(preferences: nil, screens: [screen, external], now: 0)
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
        let restored = Nest(preferences: nest.preferences, screens: [screen], now: 3)
        check(restored.atHome && restored.selected == .yaya, "restore at the destination after quitting mid-run")
        nest.resize(.large, now: 3)
        nest.setMode(.relax, now: 3)
        check(nest.model!.isReturning && nest.rate == 60, "continue after resize and mode change")
        nest.tick(now: 7, cursor: start)
        check(nest.atHome && nest.rate == 30 && nest.model!.center == Home.perch(on: screen, size: nest.size.dimensions),
              "land at the new size and resume Relax")

        nest.drag(to: start, cursor: start, now: 8)
        nest.returnToNest(now: 8)
        nest.changeScreens([external, screen], now: 8.1)
        nest.tick(now: 8.3, cursor: start)
        check(nest.model!.cell.row == 2 && nest.model!.center.x < start.x, "run left toward the new main display")
        nest.tick(now: 12, cursor: start)
        check(nest.atHome && nest.model!.center == Home.perch(on: external, size: nest.size.dimensions),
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
        nest.select(.sanko, now: 21.1)
        nest.select(.yaya, now: 21.2)
        check(nest.atHome && nest.model!.mode == .relax && nest.size == .large,
              "switching during a return restores the bird at home with its own settings")
    }

    static func checkNest() {
        let screen = CGRect(x: 0, y: 80, width: 1512, height: 865)
        let external = CGRect(x: -1680, y: -130, width: 1680, height: 982)
        let screens = [screen, external]
        checkReturnControls(screen, external: external)
        let n = Nest(preferences: nil, screens: screens, now: 0)
        check(n.selected == nil && n.rate == 0, "chooser precedes first pet")
        n.select(.sanko, now: 1)
        let home = n.homeFrame
        check(n.selected == .sanko && n.model?.mode == .observe && n.size == .medium, "single pet startup")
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
        n.select(.sanko, now: 9)
        check(n.model?.center == pt && n.clickThrough && n.size == .large && !n.autoRelax, "independent state")
        check(n.model?.mode == .follow && !n.hidden && n.rate == 60, "resume Follow")
        let data = try! JSONEncoder().encode(n.preferences)
        let copy = try! JSONDecoder().decode(Preferences.self, from: data)
        let restored = Nest(preferences: copy, screens: screens, now: 10)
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
        restored.select(.yaya, now: 34)
        check(restored.model?.mode == .relax && restored.size == .small, "second pet restored")
        restored.changeScreens([external], now: 35)
        check(external.contains(restored.homeFrame) && external.contains(restored.model!.center), "monitor change")
        restored.reset(now: 36)
        check(restored.delay == 5.5 && restored.nestVisible && restored.selected == .yaya && restored.size == .medium, "reset settings")
        restored.select(.sanko, now: 37)
        check(restored.autoRelax && restored.size == .medium && restored.atHome && !restored.clickThrough, "reset inactive profile")
        print("PASS  Single selection, nest, both profiles, visibility, custom idle time, display changes and reset")
    }
}
