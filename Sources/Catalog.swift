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

extension Mode {
    var label: String {
        switch self {
        case .observe: return tr(rawValue, "觀察")
        case .follow: return tr(rawValue, "跟隨")
        case .relax: return tr(rawValue, "放鬆")
        case .wander: return tr(rawValue, "漫遊")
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
