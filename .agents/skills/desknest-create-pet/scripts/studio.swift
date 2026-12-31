// Read-only planning and PNG checks. All output goes to stdout or stderr.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data(("ERROR  " + message + "\n").utf8))
    exit(1)
}

func report(_ value: Any) {
    do {
        let data = try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys])
        print(String(decoding: data, as: UTF8.self))
    } catch { fail(error.localizedDescription) }
}

let usage = """
Usage: xcrun swift studio.swift plan PET_ID [--both-tilts] [--mirror-left] [--tail] [--vertical-run] [--dozing]
       xcrun swift studio.swift source FILE.png [...]
       xcrun swift studio.swift inventory REVISION
       xcrun swift studio.swift measure DIRECTORY [--prototype]
"""

func stripFrames(bothTilts: Bool, mirrorLeft: Bool, verticalRun: Bool, dozing: Bool) -> [String: Int] {
    var strips = ["idle.png": 6, "running-right.png": 8, "waving.png": 4,
                  "jumping.png": 5, "tilt.png": bothTilts ? 6 : 3,
                  "look-row-9.png": 8, "look-row-10.png": 8]
    if !mirrorLeft { strips["running-left.png"] = 8 }
    if verticalRun { strips["running-front.png"] = 8 }
    if dozing { strips["dozing.png"] = 7 }
    return strips
}

func plan(_ id: String, _ flags: Set<String>) {
    guard id.range(of: #"^[A-Za-z][A-Za-z0-9_-]*\z"#, options: .regularExpression) != nil,
          flags.isSubset(of: ["--both-tilts", "--mirror-left", "--tail", "--vertical-run", "--dozing"]) else { fail(usage) }
    let mirrorLeft = flags.contains("--mirror-left")
    let verticalRun = flags.contains("--vertical-run")
    let dozing = flags.contains("--dozing")
    let strips = stripFrames(bothTilts: flags.contains("--both-tilts"),
                             mirrorLeft: mirrorLeft, verticalRun: verticalRun, dozing: dozing)
    var spec: [String: Any] = [
        "id": id, "displayName": id, "species": "", "personality": "", "references": [String](),
        "identity": ["palette": "", "markings": "", "expression": "", "asymmetry": ""],
        "target": ["centerX": 96, "floorY": 197, "visibleHeight": 162],
        "eyeLineY": NSNull(), "portraitCrop": NSNull(),
        "stripFrames": strips, "mirrorLeft": mirrorLeft,
        "layers": flags.contains("--tail") ? ["tail.png"] : [],
        "approval": ["appearance": NSNull(), "motion": NSNull()]
    ]
    if verticalRun { spec["verticalRun"] = true }
    if dozing { spec["dozing"] = true }
    report(spec)
}

struct Footprint {
    let width, height, area, bottom: Int
}

func inspect(_ url: URL, mask: Bool) -> Footprint {
    func invalid(_ reason: String) -> Never { fail("\(url.path) - \(reason)") }
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          CGImageSourceGetType(src) as String? == UTType.png.identifier,
          CGImageSourceGetCount(src) == 1,
          let image = CGImageSourceCreateImageAtIndex(src, 0, nil),
          CGImageSourceGetStatusAtIndex(src, 0) == .statusComplete else {
        invalid("expected a complete, single-image PNG")
    }
    let w = image.width, h = image.height
    if mask && (w != 192 || h != 208) { invalid("expected a registered 192 x 208 check frame") }
    guard [.first, .last, .premultipliedFirst, .premultipliedLast].contains(image.alphaInfo) else {
        invalid("missing alpha channel")
    }
    let format = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
    guard let canvas = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8,
                                 bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: format),
          let data = canvas.data else { invalid("cannot read alpha") }
    canvas.setBlendMode(.copy)
    canvas.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    let rgba = data.assumingMemoryBound(to: UInt8.self)
    return withExtendedLifetime(canvas) {
        let last = w * h - 1
        guard [0, w - 1, last - w + 1, last].allSatisfy({ rgba[$0 * 4 + 3] <= 16 }) else {
            invalid("inspect the background and corners")
        }
        var area = 0, bottom = 0, clear = false
        for i in 0...last {
            let alpha = rgba[i * 4 + 3]
            if alpha == 0 { clear = true }
            if alpha >= 128 { area += 1; bottom = i / w }
        }
        guard clear && area > 0 else { invalid("expected clear background and visible foreground") }
        return Footprint(width: w, height: h, area: area, bottom: bottom)
    }
}

func inventory(_ root: URL) -> [String] {
    struct Plan: Decodable {
        let stripFrames: [String: Int]
        let mirrorLeft: Bool
        let verticalRun: Bool?
        let dozing: Bool?
        let layers: [String]
    }
    let poses = root.appendingPathComponent("Poses")
    do {
        let data = try Data(contentsOf: root.appendingPathComponent("character.json"))
        let spec = try JSONDecoder().decode(Plan.self, from: data)
        let expected = stripFrames(bothTilts: spec.stripFrames["tilt.png"] == 6,
                                   mirrorLeft: spec.mirrorLeft, verticalRun: spec.verticalRun == true,
                                   dozing: spec.dozing == true)
        guard spec.stripFrames == expected, spec.layers.isEmpty || spec.layers == ["tail.png"] else {
            fail("Check stripFrames, mirrorLeft, verticalRun, dozing and layers against the original DeskNest plan.")
        }
        let required = Set(expected.keys).union(spec.layers)
        let actual = Set(try FileManager.default.contentsOfDirectory(atPath: poses.path)).subtracting([".DS_Store"])
        guard actual == required else {
            fail("Missing \(required.subtracting(actual).sorted())  Unexpected \(actual.subtracting(required).sorted())")
        }
        return required.sorted().map { poses.appendingPathComponent($0).path }
    } catch { fail("\(root.path) - \(error)") }
}

func measure(_ root: URL, prototype: Bool) {
    func frame(_ row: String, _ n: Int) -> Footprint {
        let file = root.appendingPathComponent(row).appendingPathComponent(String(format: "%02d.png", n))
        return inspect(file, mask: true)
    }
    let base = frame("frames/idle", 0)
    var errors: [String] = [], review: [String] = []
    var gaze: [[String: Any]] = []
    for i in stride(from: 0, to: 16, by: prototype ? 4 : 1) {
        let pose = frame("look", i)
        let delta = abs(pose.area - base.area)
        gaze.append(["index": i, "degrees": Double(i) * 22.5, "bottom": pose.bottom,
                     "areaChangePercent": 100 * Double(delta) / Double(base.area)])
        if delta * 100 >= base.area { errors.append("Gaze \(i) changes body area by at least 1%.") }
        if pose.bottom != base.bottom { errors.append("Gaze \(i) shifts the floor.") }
    }
    let jump = (0..<5).map { frame("frames/jumping", $0) }
    for i in [0, 4] {
        if jump[i].bottom != base.bottom { errors.append("Jump \(i) misses the resting floor.") }
        if abs(jump[i].area - base.area) * 100 >= base.area * 4 {
            errors.append("Jump \(i) changes body area by at least 4%.")
        }
    }
    let lift = base.bottom - jump[2].bottom
    if lift < 16 { errors.append("Jump apex lifts less than 16 logical pixels.") }
    let wave = (0..<4).map { frame("frames/waving", $0).bottom - base.bottom }
    if wave.contains(where: { $0 != 0 }) { review.append("Inspect waving feet against idle. Check the floor offsets.") }
    report(["scope": prototype ? "cardinals" : "all directions",
            "neutralArea": base.area, "floorY": base.bottom, "gaze": gaze,
            "jumpLift": lift, "waveFloorOffsets": wave, "errors": errors, "review": review] as [String: Any])
    if !errors.isEmpty { exit(1) }
}

let args = Array(CommandLine.arguments.dropFirst())
guard args.count >= 2 else { fail(usage) }
switch args[0] {
case "plan": plan(args[1], Set(args.dropFirst(2)))
case "source", "inventory":
    guard args[0] == "source" || args.count == 2 else { fail(usage) }
    let files = args[0] == "source" ? Array(args.dropFirst()) : inventory(URL(fileURLWithPath: args[1]))
    let results = files.map { file -> [String: Any] in
        let info = inspect(URL(fileURLWithPath: file), mask: false)
        return ["path": file, "width": info.width, "height": info.height, "visiblePixels": info.area]
    }
    report(results)
case "measure":
    guard args.count == 2 || (args.count == 3 && args[2] == "--prototype") else { fail(usage) }
    measure(URL(fileURLWithPath: args[1]), prototype: args.count == 3)
default: fail(usage)
}
