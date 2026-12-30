import Foundation

enum AboutInfo {
    static let projectURL = URL(string: "https://github.com/wwliao/DeskNest")!
    static var title: String { tr("About DeskNest", "關於 DeskNest") }
    static var licensesTitle: String { tr("DeskNest Licenses", "DeskNest 授權資訊") }

    static func versionLabel(in info: [String: Any], language: Language) -> String? {
        guard let version = info["CFBundleShortVersionString"] as? String, !version.isEmpty else { return nil }
        return tr("Version " + version, "版本 " + version, language: language)
    }
}

enum DeskNestLicense: String, CaseIterable {
    case code = "MIT"
    case artwork = "CC-BY-NC-SA-4.0"

    var scope: String {
        switch self {
        case .code: return tr("Code and Documentation", "程式碼與文件")
        case .artwork: return tr("Artwork and Animations", "美術素材與動畫")
        }
    }

    var name: String {
        switch self {
        case .code: return tr("MIT License", "MIT 授權")
        case .artwork: return "CC BY-NC-SA 4.0"
        }
    }

    func text(in bundle: Bundle = .main) -> String? {
        guard let url = bundle.url(forResource: rawValue, withExtension: "txt", subdirectory: "Licenses"),
              let text = try? String(contentsOf: url, encoding: .utf8), !text.isEmpty else { return nil }
        return text
    }
}
