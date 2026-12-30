import AppKit

@MainActor
extension Desktop {
    private enum Action {
        case mode(Mode), size(PetSize), through, auto, returnHome, nestVisibility, petVisibility
        case choose, settings, about, quit
    }

    @discardableResult
    private func item(_ menu: NSMenu, _ title: String, _ symbol: String? = nil, _ action: Action? = nil,
                      checked: Bool = false) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action == nil ? nil : #selector(performRequest(_:)), keyEquivalent: "")
        if let action {
            entry.target = self
            entry.representedObject = action
        }
        if let symbol { entry.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
        entry.state = checked ? .on : .off
        menu.addItem(entry)
        return entry
    }

    func buildMenu(_ menu: NSMenu) {
        menu.removeAllItems()
        if let model = nest.model {
            let name = model.pet.id
            let change = item(menu, name + tr("  ·  Switch Pet…", "  ·  切換寵物⋯"), nil, .choose)
            change.image = heads[model.pet]
            menu.addItem(.separator())
            for mode in Mode.allCases {
                let option = item(menu, mode.label, mode.symbol, .mode(mode), checked: model.mode == mode)
                switch mode {
                case .observe: option.toolTip = tr(mode.hint, "站在原地看著游標")
                case .follow: option.toolTip = tr(mode.hint, "跑步或跳躍靠近游標")
                case .relax: option.toolTip = tr(mode.hint, "自在地眨眼、轉頭，偶爾揮揮翅膀，不跟隨游標")
                }
            }
            menu.addItem(.separator())
            let size = item(menu, tr("Size", "大小"), "arrow.up.left.and.arrow.down.right")
            let sizes = NSMenu(title: size.title)
            sizes.autoenablesItems = false
            for s in PetSize.allCases {
                item(sizes, s.label, nil, .size(s), checked: nest.size == s)
            }
            size.submenu = sizes
            let delay = String(format: "%.1f", nest.delay) + tr(" s", " 秒")
            let relax = item(menu, tr("Auto Relax", "自動放鬆") + "  ·  " + delay, "timer", .auto, checked: nest.autoRelax)
            relax.toolTip = tr("Applies to Observe and Follow. Change the delay in Settings.",
                               "適用於觀察與跟隨，可在設定中調整等待時間。")
            let click = item(menu, tr("Click Through", "點擊穿透"), "cursorarrow", .through, checked: nest.clickThrough)
            click.toolTip = tr("Clicks pass through the bird and nest. Turn this off to drag either one.",
                               "點擊會穿透鳥和小窩。關閉後即可拖曳。")
            menu.addItem(.separator())
            let home = item(menu, tr("Return to Nest", "回巢"), "house", .returnHome)
            home.toolTip = tr("The nest stays in place until your bird lands.", "回巢途中，小窩會固定在原位，直到鳥跳進窩裡。")
            item(menu, tr("Show Nest", "顯示小窩"), "leaf", .nestVisibility, checked: nest.nestVisible)
            item(menu, nest.hidden ? tr("Show " + name, "顯示 " + name) : tr("Hide " + name, "隱藏 " + name),
                 nest.hidden ? "eye" : "eye.slash", .petVisibility)
            menu.addItem(.separator())
            item(menu, tr("Settings…", "設定⋯"), "gearshape", .settings)
        } else {
            item(menu, tr("Choose Pet…", "選擇寵物⋯"), "pawprint", .choose)
        }
        item(menu, tr("About DeskNest", "關於 DeskNest"), "info.circle", .about)
        menu.addItem(.separator())
        item(menu, tr("Quit DeskNest", "結束 DeskNest"), "power", .quit)
    }

    @objc private func performRequest(_ sender: NSMenuItem) {
        guard let action = sender.representedObject as? Action else { return }
        switch action {
        case .mode(let mode): nest.setMode(mode, now: now)
        case .size(let size): nest.resize(size, now: now)
        case .through: nest.clickThrough.toggle()
        case .auto: nest.setAutoRelax(!nest.autoRelax, now: now)
        case .petVisibility: nest.show(nest.hidden, now: now)
        case .nestVisibility: nest.nestVisible.toggle()
        case .returnHome: nest.returnToNest(now: now)
        case .choose: showChooser(); return
        case .settings: showSettings(); return
        case .about:
            NSApp.activate(ignoringOtherApps: true)
            NSApp.orderFrontStandardAboutPanel(nil)
            return
        case .quit: NSApp.terminate(nil); return
        }
        sync(save: true)
    }
}
