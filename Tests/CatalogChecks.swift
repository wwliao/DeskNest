import Foundation

// These fixtures refer to specific approved drawings. The app discovers the catalog itself.
extension Pet {
    static var tsuki: Pet { Checks.pets.first { $0.id == "Tsuki" }! }
    static var hoshi: Pet { Checks.pets.first { $0.id == "Hoshi" }! }
    static var yaya: Pet { Checks.pets.first { $0.id == "Yaya" }! }
}

extension Checks {
    static let pets = try! Pet.catalog(in: URL(fileURLWithPath: CommandLine.arguments[1]))

    static func checkCatalog(_ root: URL) throws {
        let pickerOrder = ["Hoshi", "Tsuki", "Yaya"]
        check(pets.map(\.id).filter(pickerOrder.contains) == pickerOrder,
              "picker shows Hoshi, Tsuki and Yaya from left to right")
        check(pets.contains { $0.id == "Tsuki" && $0.name == "Tsuki" },
              "Tsuki uses her new name in the catalog and picker")
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let folder = tmp.appendingPathComponent("Pets")
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tmp) }
        check((try? Pet.catalog(in: tmp)) == nil, "empty catalog rejected")
        for pet in pets {
            let isolated = folder.appendingPathComponent(pet.id)
            try fm.copyItem(at: root.appendingPathComponent("Pets/" + pet.id), to: isolated)
            let only = try Pet.catalog(in: tmp)
            check(only == [pet], "discover one pet")
            let book = try only[0].load(from: tmp)
            check(book.frames.count == (pet.motion.verticalRun == true ? 59 : 51), "\(pet.id) loads without sibling assets")
            try fm.removeItem(at: isolated)
        }
        let extra = folder.appendingPathComponent("TestBird")
        try fm.copyItem(at: root.appendingPathComponent("Pets/Hoshi"), to: extra)
        let file = extra.appendingPathComponent("pet.json")
        var spec = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as! [String: Any]
        func save() throws { try JSONSerialization.data(withJSONObject: spec).write(to: file) }
        check((try? Pet.catalog(in: tmp)) == nil, "mismatched ID rejected")
        spec["id"] = "TestBird"
        spec["name"] = "Test Bird"
        try save()
        let newPet = try Pet.catalog(in: tmp)[0]
        let book = try newPet.load(from: tmp)
        check(newPet.id == "TestBird" && book[.gaze(4)].tail != nil, "new ID and optional layer")
        let screen = CGRect(x: 0, y: 0, width: 1280, height: 720)
        spec["name"] = "Renamed Bird"
        try save()
        let renamed = try Pet.catalog(in: tmp)[0]
        let roster = pets + [renamed]
        let nest = Nest(preferences: nil, pets: roster, screens: [screen], now: 0)
        nest.select(newPet, now: 0)
        let restored = Nest(preferences: nest.preferences, pets: roster, screens: [screen], now: 1)
        check(restored.selected == newPet && restored.selected?.name == "Renamed Bird",
              "the stable ID restores the current definition after a display name change")
        let removed = Nest(preferences: nest.preferences, pets: pets, screens: [screen], now: 1)
        check(removed.selected == nil, "missing ID returns to picker")
        removed.select(.tsuki, now: 2)
        check(removed.preferences.selected == "Tsuki" && removed.preferences.pets["Tsuki"] != nil,
              "choosing Tsuki after a missing ID saves her own profile")
        let motion = spec["motion"] as! [String: Any]
        let stride = extra.appendingPathComponent("Poses/running-front.png")
        try fm.removeItem(at: stride)
        check((try? renamed.load(from: tmp)) == nil, "declared front run needs its strip")
        spec["motion"] = motion.filter { $0.key != "verticalRun" }
        try save()
        let legacy = try Pet.catalog(in: tmp)[0]
        let legacyBook = try legacy.load(from: tmp)
        check(legacyBook.frames.count == 51, "older pet folders still load without a front run")
        try fm.copyItem(at: root.appendingPathComponent("Pets/Hoshi/Poses/running-front.png"), to: stride)
        spec["motion"] = motion.merging(["peaks": [3]]) { _, new in new }
        try save()
        check((try? Pet.catalog(in: tmp)) == nil, "invalid tilt column rejected")
        spec["motion"] = motion
        var plan = spec["tail"] as! [String: Any]
        plan["rest"] = ["image": 99]
        spec["tail"] = plan
        try save()
        let broken = try Pet.catalog(in: tmp)[0]
        check((try? broken.load(from: tmp)) == nil, "out-of-bounds tail index rejected")
        let tail = extra.appendingPathComponent("tail.png")
        let backup = tmp.appendingPathComponent("backup.png")
        try fm.moveItem(at: tail, to: backup)
        check((try? newPet.load(from: tmp)) == nil, "missing declared tail rejected")
        try fm.moveItem(at: backup, to: tail)
        try fm.removeItem(at: extra.appendingPathComponent("Poses/idle.png"))
        check((try? newPet.load(from: tmp)) == nil, "missing required poses rejected")
        print("PASS  Independent assets, fourth pet, catalog validation and saved IDs")
    }
}
