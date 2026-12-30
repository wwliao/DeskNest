import AppKit

@main
struct DeskNest {
    @MainActor static func main() {
        if CommandLine.arguments.contains("--check-bundle") {
            guard Bundle.main.bundleIdentifier == "com.wenweiliao.DeskNest",
                  let root = Bundle.main.resourceURL,
                  let info = Bundle.main.infoDictionary,
                  let build = info["CFBundleVersion"] as? String, !build.isEmpty,
                  let english = AboutInfo.versionLabel(in: info, language: .english),
                  let chinese = AboutInfo.versionLabel(in: info, language: .traditional),
                  DeskNestLicense.allCases.allSatisfy({ $0.text() != nil }) else { exit(1) }
            print("PASS  About · \(english) · \(chinese) · bundled licenses")
            for name in ["DeskNest.icns", "Nest.png", "NestHidden.png", "Home.png", "HomeFront.png"] {
                let file = root.appendingPathComponent(name)
                guard let image = CGImageSourceCreateWithURL(file as CFURL, nil),
                      CGImageSourceCreateImageAtIndex(image, 0, nil) != nil else { exit(1) }
            }
            for pet in Pet.allCases {
                guard let book = pet.load(from: root), pet.cells == Set(book.frames.keys),
                      book.menuBarIcon.size == NSSize(width: 20, height: 20) else { exit(1) }
                print("PASS  \(pet.id) · \(book.frames.count) frames and portrait")
            }
            return
        }
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        let delegate = Desktop()
        application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }
}
