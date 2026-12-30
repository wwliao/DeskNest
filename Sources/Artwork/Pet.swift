import Foundation

struct Pet: Decodable, Identifiable, Hashable {
    enum Tint: String, Decodable { case indigo, green, purple, orange, blue, pink, teal }
    let id: String
    let name: String
    let order: Int
    let eyeOffset: CGFloat
    let tint: Tint
    let cardOffset: CGFloat
    let motion: MotionProfile
    let tail: TailPlan?

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    // The bundle is the only catalog. Preferences keep the stable folder ID.
    static func catalog(in root: URL) throws -> [Pet] {
        let directory = root.appendingPathComponent("Pets")
        let folders = try FileManager.default.contentsOfDirectory(at: directory,
            includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles)
        var pets = [Pet](), ids = Set<String>()
        for folder in folders where try folder.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true {
            let url = folder.appendingPathComponent("pet.json")
            let pet: Pet
            do {
                pet = try JSONDecoder().decode(Pet.self, from: Data(contentsOf: url))
            } catch {
                throw ArtworkError(url, String(describing: error))
            }
            guard pet.id == folder.lastPathComponent,
                  pet.id.range(of: "^[A-Za-z][A-Za-z0-9_-]*$", options: .regularExpression) != nil,
                  ids.insert(pet.id.lowercased()).inserted,
                  !pet.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  abs(pet.eyeOffset) <= 104, abs(pet.cardOffset) <= 72,
                  pet.motion.valid else { throw ArtworkError(url, "Invalid pet ID, layout or motion") }
            pets.append(pet)
        }
        guard !pets.isEmpty else { throw ArtworkError(directory, "No bundled pets") }
        return pets.sorted { ($0.order, $0.id) < ($1.order, $1.id) }
    }

    func load(from root: URL) throws -> SpriteBook {
        try SpriteBook(pet: self, folder: root.appendingPathComponent("Pets").appendingPathComponent(id))
    }
}

struct MotionProfile: Decodable {
    let verticalRun: Bool
    let enterLeft, enterRight, exit, lead, trail: Int
    let peaks: [Int]
    let leadTime, trailTime, minPause, maxPause: Double

    private enum CodingKeys: CodingKey {
        case verticalRun, enterLeft, enterRight, exit, lead, trail, peaks, leadTime, trailTime, minPause, maxPause
    }

    // The standard tilt strip is ordered lead, peak, trail. Only missing keys inherit defaults.
    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        func value<T: Decodable>(_ key: CodingKeys, _ fallback: T) throws -> T {
            try fields.contains(key) ? fields.decode(T.self, forKey: key) : fallback
        }
        verticalRun = try value(.verticalRun, false)
        enterLeft = try value(.enterLeft, 0)
        enterRight = try value(.enterRight, 0)
        exit = try value(.exit, 2)
        lead = try value(.lead, 0)
        trail = try value(.trail, 2)
        peaks = try value(.peaks, [1])
        leadTime = try value(.leadTime, 0.12)
        trailTime = try value(.trailTime, 0.13)
        minPause = try value(.minPause, 0.24)
        maxPause = try value(.maxPause, 0.49)
    }

    var valid: Bool {
        !peaks.isEmpty && ([enterLeft, enterRight, exit, lead, trail] + peaks).allSatisfy { (0..<3).contains($0) }
            && leadTime > 0 && trailTime > 0 && minPause > 0 && minPause <= maxPause
    }
}

struct ArtworkError: Error, CustomStringConvertible {
    let description: String
    init(_ url: URL, _ message: String) { description = "\(url.path) — \(message)" }
}
