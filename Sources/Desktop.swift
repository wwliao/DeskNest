import AppKit
import SwiftUI

@MainActor
final class Desktop: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private(set) var nest: Nest!
    private var pets = [Pet]()
    private(set) var books = [Pet: SpriteBook]()
    private var panel: Perch!
    private var bird: BirdView!
    private var home: Perch!
    private var front: Perch!
    private var status: NSStatusItem!
    private var nestIcon: NSImage!
    private var hiddenIcon: NSImage!
    private var timer: Timer?
    private var rate = 0
    private var asleep = false
    private var tracking = false
    private var chooser: NSWindow?
    private var settings: NSWindow?
    private var about: NSWindow?
    private var licenses: NSWindow?
    private var lastSave = 0.0
    private var saved: Preferences?
    private let testing = CommandLine.arguments.contains("--smoke-test")
    var now: Double { ProcessInfo.processInfo.systemUptime }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let screens = NSScreen.screens.map(\.visibleFrame)
        guard !screens.isEmpty, let root = Bundle.main.resourceURL else { NSApp.terminate(nil); return }
        do {
            pets = try Pet.catalog(in: root)
            for pet in pets {
                books[pet] = try pet.load(from: root)
            }
        } catch {
            NSLog("DeskNest artwork error: %@", String(describing: error))
            artworkError()
            return
        }
        saved = testing ? nil : Preferences.load(from: .standard)
        nest = Nest(preferences: saved, pets: pets, screens: screens, now: now)
        guard let active = NSImage(contentsOf: root.appendingPathComponent("Nest.png")),
              let inactive = NSImage(contentsOf: root.appendingPathComponent("NestHidden.png")),
              let base = NSImage(contentsOf: root.appendingPathComponent("Home.png")),
              let lip = NSImage(contentsOf: root.appendingPathComponent("HomeFront.png")) else {
            artworkError(); return
        }
        for icon in [active, inactive] {
            icon.size = NSSize(width: 20, height: 20)
            icon.isTemplate = false
        }
        nestIcon = active
        hiddenIcon = inactive
        home = nestLayer(base, offset: -1)
        front = nestLayer(lip, offset: 1)
        panel = Perch(title: "DeskNest", size: PetSize.medium.dimensions)
        bird = BirdView(frame: CGRect(origin: .zero, size: panel.frame.size))
        bird.controller = self
        bird.layer = CALayer()
        bird.wantsLayer = true
        bird.setAccessibilityRole(.image)
        panel.contentView = bird
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu(title: "DeskNest")
        menu.autoenablesItems = false
        menu.delegate = self
        status.menu = menu
        LanguageStore.shared.onChange = { [weak self] in
            self?.settings?.title = tr("DeskNest Settings", "DeskNest 設定")
            self?.about?.title = AboutInfo.title
            self?.licenses?.title = AboutInfo.licensesTitle
            self?.sync()
        }
        observeSleep()
        sync()
        buildMenu(menu)
        if nest.selected == nil { showChooser() }
        if testing { smokeTest() }
    }

    private func nestLayer(_ image: NSImage, offset: Int) -> Perch {
        let layer = Perch(title: "DeskNest", size: nest.homeFrame.size)
        layer.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + offset)
        let view = NestView(image: image, size: nest.homeFrame.size)
        view.controller = self
        layer.contentView = view
        return layer
    }
    private func setVisible(_ window: NSWindow, _ show: Bool) {
        if show && !window.isVisible { window.orderFrontRegardless() }
        if !show && window.isVisible { window.orderOut(nil) }
    }
    private func renderNest(_ layer: Perch, visible: Bool, cursor: CGPoint) {
        if layer.frame != nest.homeFrame { layer.setFrame(nest.homeFrame, display: false) }
        let view = layer.contentView as! NestView
        let point = CGPoint(x: cursor.x - layer.frame.minX, y: cursor.y - layer.frame.minY)
        // While the bird is hidden the clock stops. Let the view hit-test the empty nest.
        let acceptsDrag = view.pressed || nest.hidden || view.containsArtwork(at: point)
        let ignore = !visible || !nest.canMoveNest || !acceptsDrag
        if layer.ignoresMouseEvents != ignore { layer.ignoresMouseEvents = ignore }
        setVisible(layer, visible)
    }
    private func render(_ cursor: CGPoint) {
        let showHome = nest.selected != nil && nest.nestVisible
        renderNest(home, visible: showHome, cursor: cursor)
        renderNest(front, visible: showHome && nest.atHome && !nest.hidden, cursor: cursor)
        guard let model = nest.model, let book = books[model.pet], !nest.hidden else {
            setVisible(panel, false)
            return
        }
        let body = model.alignedBodyFrame
        let sprite = book[model.cell]
        let frame = sprite.panelFrame(for: body)
        if panel.frame != frame { panel.setFrame(frame, display: false) }
        let tail = sprite.tail?.frame(in: body, screen: Workspace.nearest(model.center, in: nest.screens))
        bird.show(model.cell, book: book, bodyFrame: body.offsetBy(dx: -frame.minX, dy: -frame.minY),
                  tail: tail?.offsetBy(dx: -frame.minX, dy: -frame.minY))
        if !bird.pressed {
            let local = CGPoint(x: cursor.x - body.minX, y: cursor.y - body.minY)
            let onTail = tail.map { sprite.tail?.contains(cursor, in: $0) == true } ?? false
            let ignore = nest.clickThrough || !(onTail || sprite.contains(local, size: model.size))
            if panel.ignoresMouseEvents != ignore { panel.ignoresMouseEvents = ignore }
        }
        setVisible(panel, true)
    }
    func drag(_ source: DragView, to point: CGPoint, cursor: CGPoint, released: Bool = false) {
        if source === bird {
            nest.drag(to: point, cursor: cursor, now: now, released: released)
        } else {
            nest.moveNest(to: point, cursor: cursor, now: now, released: released)
        }
        if released { sync(save: true) } else { render(cursor) }
    }
    func clickBird() { nest.clickBird(now: now); sync() }
    func openMenu(with event: NSEvent, from view: NSView) {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        buildMenu(menu)
        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }
    private func artworkError() {
        let alert = NSAlert()
        alert.messageText = tr("DeskNest could not load its artwork.", "DeskNest 無法載入圖像。")
        alert.informativeText = tr("Unzip a fresh copy of the app and try again.", "請重新解壓縮完整的 App 再試一次。")
        alert.runModal()
        NSApp.terminate(nil)
    }
    private func observeSleep() {
        let nc = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification] {
            nc.addObserver(self, selector: #selector(sleep), name: name, object: nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification] {
            nc.addObserver(self, selector: #selector(wake), name: name, object: nil)
        }
    }
    @objc private func sleep() { asleep = true; updateClock(); save() }
    @objc private func wake() { asleep = false; screensChanged() }
    func applicationDidChangeScreenParameters(_ notification: Notification) { screensChanged() }
    private func screensChanged() {
        guard nest != nil, status != nil else { return }
        nest.changeScreens(NSScreen.screens.map(\.visibleFrame), now: now)
        sync()
    }
    private func save() {
        guard !testing, let nest, nest.selected != nil else { return }
        let value = nest.preferences
        if saved != value { value.save(to: .standard); saved = value }
        lastSave = now
    }
    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        save()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        if let status { NSStatusBar.system.removeStatusItem(status) }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if status != nil { showChooser() }
        return true
    }
    private func updateClock() {
        let hz = (testing || asleep || tracking) ? 0 : nest.rate
        guard rate != hz else { return }
        timer?.invalidate()
        timer = nil
        rate = hz
        guard hz > 0 else { return }
        let clock = Timer(timeInterval: 1 / Double(hz), target: self, selector: #selector(update), userInfo: nil, repeats: true)
        clock.tolerance = 0.002
        RunLoop.main.add(clock, forMode: .common)
        timer = clock
    }
    @objc private func update() {
        if bird.pressed || home.pressed || front.pressed { return }
        let t = now, cursor = NSEvent.mouseLocation
        nest.tick(now: t, cursor: cursor)
        render(cursor)
        updateClock()
        if t - lastSave > 4, nest.model?.isTraveling == false { save() }
    }
    func sync(save persist: Bool = false) {
        let help = tr("Drag the nest to move it. Drop it under your bird's feet to bring it home.",
                      "拖曳小窩即可移動。把小窩拖到鳥腳下放開，牠就會回巢。")
        home.contentView?.setAccessibilityHelp(help)
        front.contentView?.setAccessibilityHelp(help)
        if let pet = nest.selected {
            panel.title = pet.name
            bird.setAccessibilityLabel(pet.name)
            bird.setAccessibilityHelp(tr(
                "If your pet is asleep, click to wake it. If it’s awake, click to make it jump. " +
                "Drag to move, or drop into the nest. Right-click for the menu.",
                "睡著時，點一下就能喚醒牠。醒著時，點一下就會跳。拖曳可移動，拖到小窩放開即可回巢。按右鍵開啟選單。"))
            status.button?.image = nest.hidden ? hiddenIcon : books[pet]?.menuBarIcon
            status.button?.toolTip = "DeskNest · " + pet.name + (nest.hidden ? tr(" (hidden)", "（已隱藏）") : "")
        } else {
            status.button?.image = nestIcon
            status.button?.toolTip = "DeskNest"
        }
        render(NSEvent.mouseLocation)
        updateClock()
        if persist { save() }
    }
    private func dialog<V: View>(_ title: String, content: V) -> NSWindow {
        let host = NSHostingController(rootView: content)
        let window = NSWindow(contentViewController: host)
        window.styleMask = [.titled, .closable]
        window.title = title
        window.setContentSize(host.view.fittingSize)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 2)
        window.center()
        return window
    }
    private func present(_ window: NSWindow?) {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
    func showChooser() {
        if chooser == nil {
            let first = nest.selected == nil
            let content = ChoiceView(pets: pets, books: books, firstRun: first, apply: { [weak self] pet in
                guard let self else { return }
                self.nest.select(pet, now: self.now)
                self.sync(save: true)
                self.chooser?.close()
            }, dismiss: { [weak self] in self?.chooser?.close() }, selection: nest.selected ?? pets[0])
            chooser = dialog("DeskNest", content: content)
        }
        present(chooser)
    }
    func showSettings() {
        if settings == nil {
            let content = SettingsView(reset: { [weak self] in
                guard let self else { return }
                self.nest.reset(now: self.now)
                self.sync(save: true)
            }, setDelay: { [weak self] seconds in
                guard let self else { return }
                self.nest.setDelay(seconds, now: self.now)
                self.sync(save: true)
            }, seconds: nest.delay)
            settings = dialog(tr("DeskNest Settings", "DeskNest 設定"), content: content)
        }
        present(settings)
    }
    func showAbout() {
        if about == nil {
            let icon = NSApp.applicationIconImage ?? NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
            let content = AboutView(icon: icon) { [weak self] in self?.showLicenses() }
            about = dialog(AboutInfo.title, content: content)
            about?.titleVisibility = .hidden
            about?.titlebarAppearsTransparent = true
        }
        present(about)
    }
    private func showLicenses() {
        if licenses == nil {
            licenses = dialog(AboutInfo.licensesTitle, content: LicensesView())
        }
        present(licenses)
    }
    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === chooser {
            chooser = nil
            if nest.selected == nil { DispatchQueue.main.async { NSApp.terminate(nil) } }
        }
        if window === settings { settings = nil }
        if window === about { about = nil }
        if window === licenses { licenses = nil }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        if menu === status.menu { buildMenu(menu) }
    }
    func menuWillOpen(_ menu: NSMenu) { tracking = true; updateClock() }
    func menuDidClose(_ menu: NSMenu) { tracking = false; updateClock() }

    private func smokeTest() {
        precondition(chooser!.contentView!.bounds.width > 400 && chooser!.contentView!.bounds.height > 320)
        for pet in pets {
            nest.select(pet, now: now)
            sync()
            precondition(panel.isVisible && panel.title == pet.name && home.isVisible && front.isVisible)
            precondition(status.button?.image?.accessibilityDescription == pet.name)
            let body = nest.model!
            let sprite = books[pet]![body.cell]
            let rect = body.alignedBodyFrame
            precondition(panel.frame.size == sprite.panelFrame(for: rect).size)
            render(body.center)
            precondition(!panel.ignoresMouseEvents)
            if let tail = sprite.tail {
                let feathers = tail.frame(in: rect, screen: Workspace.nearest(body.center, in: nest.screens))
                // A tail can point either way or be hidden entirely behind the body.
                var hit: CGPoint?, gap: CGPoint?
                for x in stride(from: feathers.minX, to: feathers.maxX, by: 1) {
                    for y in stride(from: feathers.minY, to: feathers.maxY, by: 1) {
                        let p = CGPoint(x: x, y: y)
                        if rect.contains(p) { continue }
                        if tail.contains(p, in: feathers) { hit = p } else { gap = p }
                        if hit != nil && gap != nil { break }
                    }
                    if hit != nil && gap != nil { break }
                }
                if let p = gap {
                    render(p)
                    precondition(panel.ignoresMouseEvents)
                }
                if let p = hit {
                    render(p)
                    precondition(!panel.ignoresMouseEvents)
                    nest.clickThrough = true
                    render(p)
                    precondition(panel.ignoresMouseEvents)
                    nest.clickThrough = false
                }
            }
            if pet.motion.dozing {
                let start = now
                nest.setMode(.relax, now: start)
                // A nap is optional even after several minutes in the nest.
                // Fast-forward until the first deep breath to test its hit mask.
                for step in 0...(6 * 3600 * 2) {
                    nest.tick(now: start + Double(step) / 2, cursor: body.center)
                    if nest.model?.cell == Cell(Cell.dozeRow, 5) { break }
                }
                precondition(nest.model?.cell == Cell(Cell.dozeRow, 5))
                render(body.center)
                precondition(!panel.ignoresMouseEvents)
                bird.click()
                precondition(nest.model?.isJumping == false && nest.atHome)
                nest.tick(now: now + 0.7, cursor: body.center)
                precondition(nest.model?.cell == .neutral && nest.model?.center == body.center)
                bird.click()
                precondition(nest.model?.isJumping == true)
            }
            nest.show(false, now: now)
            sync()
            precondition(!panel.isVisible && status.button?.image === hiddenIcon)
            nest.show(true, now: now)
            sync()
            precondition(panel.isVisible && status.button?.image?.accessibilityDescription == pet.name)
            let rim = CGPoint(x: nest.homeFrame.midX, y: nest.homeFrame.minY + 11)
            render(rim)
            precondition(!front.ignoresMouseEvents)
            render(nest.homeFrame.origin)
            precondition(home.ignoresMouseEvents && front.ignoresMouseEvents)
            nest.clickThrough = true
            render(rim)
            precondition(home.ignoresMouseEvents && front.ignoresMouseEvents)
            nest.clickThrough = false
        }
        chooser?.close()
        let menu = status.menu!
        buildMenu(menu)
        for mode in Mode.allCases {
            let entry = menu.item(withTitle: mode.label)!
            precondition(NSApp.sendAction(entry.action!, to: entry.target, from: entry))
            precondition(nest.model?.mode == mode)
        }
        showSettings()
        let language = LanguageStore.shared
        let contextMenu = NSMenu()
        for choice in Language.allCases {
            language.choice = choice
            let help = bird.accessibilityHelp() ?? ""
            precondition(help.contains(tr("to wake", "喚醒")) && help.contains(tr("jump", "跳")))
            buildMenu(menu)
            precondition(menu.item(withTitle: tr("Return to Nest", "回巢")) != nil)
            precondition(menu.item(withTitle: tr("Show Nest", "顯示小窩"))?.state == .on)
            buildMenu(contextMenu)
            for source in [menu, contextMenu] {
                nest.setMode(.relax, now: now)
                buildMenu(source)
                let wander = source.item(withTitle: tr("Wander", "漫遊"))!
                precondition(wander.state == .off && wander.image != nil && wander.toolTip != nil)
                precondition(NSApp.sendAction(wander.action!, to: wander.target, from: wander))
                for target in [menu, contextMenu] {
                    buildMenu(target)
                    precondition(target.item(withTitle: Mode.wander.label)?.state == .on)
                    precondition(target.item(withTitle: Mode.relax.label)?.state == .off)
                }
                let entry = source.item(withTitle: tr("About DeskNest", "關於 DeskNest"))!
                let previous = about
                precondition(NSApp.sendAction(entry.action!, to: entry.target, from: entry))
                precondition(about!.isVisible && about!.title == entry.title)
                precondition(previous == nil || previous === about)
            }
            showLicenses()
            precondition(licenses!.isVisible && licenses!.title == tr("DeskNest Licenses", "DeskNest 授權資訊"))
        }
        licenses?.close()
        about?.close()
        precondition(licenses == nil && about == nil)
        print("PASS  About and Licenses in both languages")
        precondition(settings!.isVisible)
        settings?.close()
        let screen = nest.screens[0]
        let point = CGPoint(x: screen.midX, y: screen.midY)
        drag(front.contentView as! NestView, to: point, cursor: point)
        let destination = nest.homeFrame
        precondition(home.frame == destination && front.frame == destination && nest.atHome)
        let away = CGPoint(x: screen.minX + 88, y: screen.minY + 110)
        let perch = nest.model!.center
        drag(bird, to: away, cursor: away, released: true)
        drag(bird, to: perch, cursor: perch)
        precondition(!nest.atHome && !front.isVisible)
        drag(bird, to: perch, cursor: perch, released: true)
        precondition(nest.atHome && front.isVisible && nest.model!.center == perch)
        let rim = CGPoint(x: destination.midX, y: destination.minY + 11)
        drag(front.contentView as! NestView, to: away, cursor: away, released: true)
        drag(bird, to: perch, cursor: perch, released: true)
        drag(home.contentView as! NestView, to: point, cursor: rim)
        precondition(!nest.atHome && !front.isVisible)
        drag(home.contentView as! NestView, to: point, cursor: rim, released: true)
        precondition(nest.atHome && front.isVisible && nest.model!.center == perch)
        drag(bird, to: away, cursor: away)
        render(rim)
        precondition(!home.ignoresMouseEvents && !front.isVisible)
        let start = now
        nest.returnToNest(now: start)
        bird.click()
        precondition(nest.model!.isReturning && !nest.model!.isJumping)
        render(rim)
        precondition(home.ignoresMouseEvents && front.ignoresMouseEvents)
        drag(home.contentView as! NestView, to: away, cursor: away)
        precondition(home.frame == destination)
        nest.tick(now: start + 4, cursor: rim)
        render(rim)
        precondition(nest.atHome && front.isVisible && !front.ignoresMouseEvents)
        nest.nestVisible = false
        sync()
        precondition(!home.isVisible && !front.isVisible && panel.isVisible)
        nest.returnToNest(now: now)
        sync()
        precondition(home.isVisible && front.isVisible)
        print("PASS  Chooser, menus, pet switching, settings and nest layers")
        DispatchQueue.main.async { NSApp.terminate(nil) }
    }
}
