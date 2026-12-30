import AppKit

import Combine

enum Language: String, CaseIterable {
    case english = "English"
    case traditional = "正體中文"
}

final class LanguageStore: ObservableObject {
    static let shared = LanguageStore()
    private let key = "DeskNest.language"
    var onChange: (() -> Void)?
    @Published var choice: Language {
        didSet {
            if !CommandLine.arguments.contains("--smoke-test") {
                UserDefaults.standard.set(choice.rawValue, forKey: key)
            }
            onChange?()
        }
    }
    private init() {
        let first = Locale.preferredLanguages.first?.hasPrefix("zh") == true
        choice = Language(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? (first ? .traditional : .english)
    }
}
func tr(_ en: String, _ zh: String, language: Language = LanguageStore.shared.choice) -> String {
    language == .traditional ? zh : en
}

struct MotionProfile {
    let enter: (Int) -> Cell
    let exit, lead, trail: Cell
    let tilts: [Cell]
    let leadTime, trailTime: Double
    let pause: ClosedRange<Double>
}

// Stable names are also the keys in DeskNest preferences and the PNG folders.
enum Pet: String, CaseIterable, Codable, Identifiable {
    case sanko = "Sanko", yaya = "Yaya", hoshi = "Hoshi"
    var id: String { rawValue }
    var eyeOffset: CGFloat {
        switch self { case .sanko, .hoshi: return 3; case .yaya: return 44 }
    }
    var motion: MotionProfile {
        switch self {
        case .sanko, .hoshi:
            return MotionProfile(enter: { _ in Cell(8, 1) }, exit: Cell(8, 3),
                lead: Cell(8, 1), trail: Cell(8, 3), tilts: [Cell(8, 2)],
                leadTime: 0.12, trailTime: 0.13, pause: 0.24...0.49)
        case .yaya:
            return MotionProfile(enter: { Cell(8, $0 > 0 ? 4 : 1) }, exit: Cell(8, 0),
                lead: Cell(8, 0), trail: Cell(8, 0), tilts: [Cell(8, 1), Cell(8, 4)],
                leadTime: 0.10, trailTime: 0.11, pause: 0.28...0.53)
        }
    }
    // New birds only need the rows used by the desktop animation.
    var cells: Set<Cell> {
        var keys = Set<Cell>()
        for (row, count) in Cell.counts.enumerated() {
            if self == .hoshi && (5...8).contains(row) { continue }
            for col in 0..<count { keys.insert(Cell(row, col)) }
        }
        if self == .hoshi { keys.formUnion([motion.lead, motion.trail] + motion.tilts) }
        return keys
    }
    func load(from root: URL, originals: SankoBook.Originals? = nil) -> SpriteBook? {
        let path = root.appendingPathComponent("Pets/\(id)/Poses")
        switch self {
        case .sanko:
            guard let base = originals ?? SankoBook.originals(from: root) else { return nil }
            return SankoBook(originals: base)
        case .yaya: return YayaBook(url: path)
        case .hoshi:
            guard let base = originals ?? SankoBook.originals(from: root) else { return nil }
            return HoshiBook(url: path, originals: base)
        }
    }
}

extension Mode {
    var label: String {
        switch self {
        case .observe: return tr(rawValue, "觀察")
        case .follow: return tr(rawValue, "跟隨")
        case .relax: return tr(rawValue, "放鬆")
        }
    }
}
extension PetSize {
    var label: String {
        switch self {
        case .small: return tr(rawValue, "小型")
        case .medium: return tr(rawValue, "中型")
        case .large: return tr(rawValue, "大型")
        }
    }
}
