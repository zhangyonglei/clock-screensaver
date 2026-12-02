import AppKit
import ScreenSaver

@objc(FlipClockSaverView)
final class FlipClockSaverView: ScreenSaverView {
    private let clockView = FlipClockView(frame: .zero)
    private var sheetController: ConfigSheetController?
    private var preferencesObserver: NSObjectProtocol?

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    deinit {
        if let preferencesObserver {
            NotificationCenter.default.removeObserver(preferencesObserver)
        }
    }

    private func commonInit() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        animationTimeInterval = 1.0

        clockView.preferences = .load()
        clockView.frame = bounds
        clockView.autoresizingMask = [.width, .height]
        addSubview(clockView)

        preferencesObserver = NotificationCenter.default.addObserver(
            forName: ClockPreferences.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.clockView.preferences = .load()
            self.clockView.start()
        }
    }

    override func layout() {
        super.layout()
        clockView.frame = bounds
    }

    override func startAnimation() {
        super.startAnimation()
        clockView.preferences = .load()
        clockView.start()
    }

    override func stopAnimation() {
        clockView.stop()
        super.stopAnimation()
    }

    override func animateOneFrame() {
        clockView.tick()
    }

    override var hasConfigureSheet: Bool { true }

    override var configureSheet: NSWindow? {
        if sheetController == nil {
            sheetController = ConfigSheetController()
        }
        return sheetController?.window
    }
}
