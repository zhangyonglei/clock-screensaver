import AppKit

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/snapshots"
let outputURL = URL(fileURLWithPath: outputPath, isDirectory: true)
try? FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)

func fixedDate(_ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
    var components = DateComponents()
    components.year = 2026
    components.month = 12
    components.day = 2
    components.hour = hour
    components.minute = minute
    components.second = second
    return Calendar.current.date(from: components)!
}

func writePNG(_ image: CGImage, name: String) {
    let representation = NSBitmapImageRep(cgImage: image)
    guard let data = representation.representation(using: .png, properties: [:]) else {
        print("✗ \(name): PNG encoding failed")
        return
    }
    try? data.write(to: outputURL.appendingPathComponent(name + ".png"))
    print("✓ \(name).png")
}

func makeView(_ preferences: ClockPreferences, size: CGSize) -> FlipClockView {
    let view = FlipClockView(frame: NSRect(origin: .zero, size: size))
    view.renderScaleOverride = 2
    view.preferences = preferences
    return view
}

let preferences24 = ClockPreferences(showSeconds: false, use24Hour: true, showMeridiem: false)
let preferencesSeconds = ClockPreferences(showSeconds: true, use24Hour: true, showMeridiem: false)
let preferences12 = ClockPreferences(showSeconds: false, use24Hour: false, showMeridiem: true)
let preferences12Compact = ClockPreferences(showSeconds: false, use24Hour: false, showMeridiem: false)

let desktop = CGSize(width: 1440, height: 810)
let smallPreview = CGSize(width: 320, height: 190)

let staticCases: [(String, ClockPreferences, Date, CGSize)] = [
    ("01-default", preferences24, fixedDate(9, 41), desktop),
    ("02-seconds", preferencesSeconds, fixedDate(9, 41, 7), desktop),
    ("03-12h", preferences12, fixedDate(21, 41), desktop),
    ("04-12h-compact", preferences12Compact, fixedDate(21, 41), desktop),
    ("05-preview", preferences24, fixedDate(9, 41), smallPreview),
    ("06-portrait", preferences24, fixedDate(9, 41), CGSize(width: 810, height: 1440)),
]

for (name, preferences, date, size) in staticCases {
    let view = makeView(preferences, size: size)
    view.setDisplay(preferences.display(for: date))
    if let image = view.snapshotCGImage() {
        writePNG(image, name: name)
    } else {
        print("✗ \(name): render failed")
    }
}
