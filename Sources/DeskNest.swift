import AppKit

@main
struct DeskNest {
    @MainActor static func main() {
        if CommandLine.arguments.contains("--check-bundle") {
            guard Bundle.main.bundleIdentifier == "local.desknest.companions",
                  let root = Bundle.main.resourceURL else { exit(1) }
            for name in ["DeskNest.icns", "Nest.png", "NestHidden.png", "Home.png", "HomeFront.png"] {
                let file = root.appendingPathComponent(name)
                guard let image = CGImageSourceCreateWithURL(file as CFURL, nil),
                      CGImageSourceCreateImageAtIndex(image, 0, nil) != nil else { exit(1) }
            }
            for pet in Pet.allCases {
                guard let book = pet.load(from: root), book.frames.count == 74,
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
