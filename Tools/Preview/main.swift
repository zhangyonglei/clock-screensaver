import AppKit

final class PreviewAppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private var clockView: FlipClockView!
    private var tickTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let frame = NSRect(x: 0, y: 0, width: 1280, height: 720)

        window = NSWindow(contentRect: frame,
                          styleMask: [.titled, .closable, .resizable],
                          backing: .buffered,
                          defer: false)
        window.title = "翻页时钟预览"
        window.backgroundColor = .black
        window.isReleasedWhenClosed = false
        window.sharingType = .readOnly

        clockView = FlipClockView(frame: frame)
        clockView.autoresizingMask = [.width, .height]
        clockView.preferences = ClockPreferences(showSeconds: true,
                                                 use24Hour: true,
                                                 showMeridiem: false,
                                                 flipAnimation: true)

        let content = NSView(frame: frame)
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor.black.cgColor
        content.addSubview(clockView)
        window.contentView = content

        window.setFrameOrigin(NSPoint(x: 120, y: 200))
        window.makeKeyAndOrderFront(nil)
        print("WINDOW_ID \(window.windowNumber)")
        print("WINDOW_FRAME \(window.frame)")
        NSApp.activate(ignoringOtherApps: true)
        clockView.start()

        tickTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.clockView.tick()
        }

    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

let application = NSApplication.shared
let delegate = PreviewAppDelegate()
application.delegate = delegate
application.setActivationPolicy(.regular)
application.run()
