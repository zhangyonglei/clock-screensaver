import AppKit
import ScreenSaver

// Loads a built .saver bundle the same way the system does: through its
// principal class, then exercises the ScreenSaverView lifecycle.

guard CommandLine.arguments.count >= 2 else {
    print("usage: CheckBundle <path/to/Saver.saver>")
    exit(1)
}

let path = CommandLine.arguments[1]
guard let bundle = Bundle(path: path) else {
    print("✗ Cannot open bundle")
    exit(1)
}
guard bundle.load() else {
    print("✗ Bundle failed to load: \(String(describing: bundle.infoDictionary))")
    exit(1)
}
print("✓ Bundle loaded")
print("  identifier: \(bundle.bundleIdentifier ?? "nil")")
print("  version: \(bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") ?? "nil")")
print("  icon: \(bundle.object(forInfoDictionaryKey: "CFBundleIconFile") ?? "nil")")

guard let principal = bundle.principalClass as? ScreenSaverView.Type else {
    print("✗ principalClass is not a ScreenSaverView subclass")
    exit(1)
}
print("✓ principalClass: \(principal)")

let application = NSApplication.shared
application.setActivationPolicy(.prohibited)

let frame = NSRect(x: 0, y: 0, width: 1280, height: 720)
guard let saverView = principal.init(frame: frame, isPreview: false) else {
    print("✗ ScreenSaverView init returned nil")
    exit(1)
}
print("✓ View created: \(type(of: saverView))")

let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
window.contentView = saverView
saverView.startAnimation()
RunLoop.main.run(until: Date().addingTimeInterval(0.6))
saverView.stopAnimation()

print("  subviews: \(saverView.subviews.count)")
if let clock = saverView.subviews.first, let root = clock.layer {
    let cards = root.sublayers ?? []
    let filledCards = cards.filter { card in
        (card.sublayers ?? []).contains { $0.contents != nil }
    }.count
    print("  clock layer sublayers: \(cards.count)")
    print("  clock layer bounds: \(root.bounds)")
    print("  cards with digit images: \(filledCards)")
}

print("  hasConfigureSheet: \(saverView.hasConfigureSheet)")
if let sheet = saverView.configureSheet {
    print("  configure sheet: \"\(sheet.title)\" controls: \(sheet.contentView?.subviews.count ?? -1)")
} else {
    print("✗ configureSheet is nil")
    exit(1)
}

let icon = NSWorkspace.shared.icon(forFile: path)
icon.size = NSSize(width: 512, height: 512)
if let rep = icon.representations.first {
    print("✓ Workspace icon: \(rep.pixelsWide)x\(rep.pixelsHigh)")
}

print("✓ Bundle check complete")
