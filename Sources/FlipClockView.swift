import AppKit
import CoreText
import QuartzCore

private func withDisabledLayerActions(_ body: () -> Void) {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    body()
    CATransaction.commit()
}

private func makeSublayer() -> CALayer {
    let layer = CALayer()
    layer.contentsGravity = .resize
    layer.magnificationFilter = .linear
    layer.minificationFilter = .linear
    return layer
}

final class DigitCard {
    let root = makeSublayer()
    let topLayer = makeSublayer()
    let bottomLayer = makeSublayer()
    let flipTop = makeSublayer()
    let flipBottom = makeSublayer()

    var digit = ""

    init() {
        flipTop.isHidden = true
        flipBottom.isHidden = true
        flipTop.isDoubleSided = false
        flipBottom.isDoubleSided = false
        root.addSublayer(topLayer)
        root.addSublayer(bottomLayer)
        root.addSublayer(flipTop)
        root.addSublayer(flipBottom)
    }

    func layout(size: CGSize, scale: CGFloat) {
        let half = size.height / 2

        root.bounds = CGRect(origin: .zero, size: size)
        topLayer.frame = CGRect(x: 0, y: half, width: size.width, height: half)
        bottomLayer.frame = CGRect(x: 0, y: 0, width: size.width, height: half)

        for layer in [topLayer, bottomLayer, flipTop, flipBottom] {
            layer.contentsScale = scale
        }

        flipTop.bounds = CGRect(x: 0, y: 0, width: size.width, height: half)
        flipTop.anchorPoint = CGPoint(x: 0.5, y: 0)
        flipTop.position = CGPoint(x: size.width / 2, y: half)

        flipBottom.bounds = CGRect(x: 0, y: 0, width: size.width, height: half)
        flipBottom.anchorPoint = CGPoint(x: 0.5, y: 1)
        flipBottom.position = CGPoint(x: size.width / 2, y: half)
    }
}

final class FlipClockView: NSView {
    var preferences = ClockPreferences.load() {
        didSet { preferencesDidChange() }
    }

    var renderScaleOverride: CGFloat?

    private(set) var cards: [DigitCard] = []
    private let meridiemLayer = makeSublayer()

    private var cardSize = CGSize.zero
    private var layoutMetrics: LayoutMetrics?
    private var imageCache: [String: CGImage] = [:]
    private var lastDisplay = ClockDisplay()
    private var meridiemText: String?
    private var running = false

    private var transitions: [FlipTransition] = []
    private var flipTimer: Timer?
    private var flipStartTime: CFTimeInterval = 0
    private let flipDuration: CFTimeInterval = 0.52
    private let topPhase: CGFloat = 0.42

    private struct LayoutMetrics {
        let cardSize: CGSize
        let cardsBottom: CGFloat
        let hourGroupFrame: CGRect
    }

    private struct FlipTransition {
        let card: DigitCard
        let target: String
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupLayer()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayer()
    }

    deinit {
        flipTimer?.invalidate()
    }

    private func setupLayer() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        layer?.masksToBounds = true
        layer?.addSublayer(meridiemLayer)
        meridiemLayer.isHidden = true
    }

    override var isOpaque: Bool { true }

    private var displayScale: CGFloat {
        renderScaleOverride ?? window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
    }

    private var digitCount: Int {
        preferences.showSeconds ? 6 : 4
    }

    // MARK: - Lifecycle

    func start() {
        running = true
        refresh(animated: false)
    }

    func stop() {
        running = false
        finishTransitions()
        stopFlipDriver()
    }

    func tick() {
        guard running else { return }
        refresh(animated: true)
    }

    func refresh(animated: Bool) {
        update(to: preferences.display(for: Date()), animated: animated)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        imageCache.removeAll()
        rebuildLayout(force: true)
        refresh(animated: false)
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        imageCache.removeAll()
        rebuildLayout(force: true)
    }

    override func layout() {
        super.layout()
        rebuildLayout(force: false)
    }

    // MARK: - Content

    func update(to display: ClockDisplay, animated: Bool) {
        guard display.digits.count >= 4 else { return }

        rebuildCards(count: display.digits.count)
        rebuildLayout(force: false)

        let animate = animated
            && preferences.flipAnimation
            && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

        if !animate || !transitions.isEmpty {
            finishTransitions()
        }

        for (index, card) in cards.enumerated() where index < display.digits.count {
            let digit = display.digits[index]
            if card.digit.isEmpty {
                setStatic(card, digit: digit)
            } else if card.digit != digit {
                if animate {
                    beginFlip(card, to: digit)
                } else {
                    setStatic(card, digit: digit)
                }
            }
        }

        lastDisplay = display
        updateMeridiem(display.meridiem)
    }

    func setDisplay(_ display: ClockDisplay) {
        update(to: display, animated: false)
    }

    // MARK: - Cards

    private func rebuildCards(count: Int) {
        guard count > 0, cards.count != count else { return }
        finishTransitions()
        for card in cards {
            card.root.removeFromSuperlayer()
        }
        cards = (0..<count).map { _ in
            let card = DigitCard()
            layer?.addSublayer(card.root)
            return card
        }
        cardSize = .zero
        layoutMetrics = nil
        meridiemText = nil
        imageCache.removeAll()
    }

    private func rebuildLayout(force: Bool) {
        let count = cards.count
        guard count >= 4 else { return }

        let size = bounds.size
        guard size.width > 20, size.height > 20 else { return }

        let n = CGFloat(count)
        let widthFactor = n * 0.78 + (n / 2) * 0.034 + (n / 2 - 1) * 0.17
        let cardHeight = min(size.height * 0.62, size.width * 0.82 / widthFactor)
        let cardWidth = cardHeight * 0.78
        let innerGap = cardHeight * 0.034
        let groupGap = cardHeight * 0.17
        let totalWidth = n * cardWidth + (n / 2 - 1) * groupGap + (n / 2) * innerGap

        let showMeridiemLabel = preferences.showMeridiem && !preferences.use24Hour
        let labelHeight = showMeridiemLabel ? cardHeight * 0.10 : 0
        let labelGap = showMeridiemLabel ? cardHeight * 0.03 : 0
        let totalHeight = cardHeight + labelHeight + labelGap
        let originX = (size.width - totalWidth) / 2
        let bottomY = (size.height - totalHeight) / 2
        let cardsBottom = bottomY
        let labelY = bottomY + cardHeight + labelGap

        let newSize = CGSize(width: cardWidth, height: cardHeight)
        let sizeChanged = newSize != cardSize

        if sizeChanged || force {
            if !transitions.isEmpty {
                finishTransitions()
            }
            cardSize = newSize
            imageCache.removeAll()
        }

        withDisabledLayerActions {
            for (index, card) in cards.enumerated() {
                let group = CGFloat(index / 2)
                let slot = CGFloat(index % 2)
                let x = originX + group * (2 * cardWidth + groupGap) + slot * (cardWidth + innerGap)
                card.root.frame = CGRect(x: x, y: cardsBottom, width: cardWidth, height: cardHeight)
                if sizeChanged || force {
                    card.layout(size: newSize, scale: displayScale)
                }
            }
        }

        layoutMetrics = LayoutMetrics(
            cardSize: newSize,
            cardsBottom: cardsBottom,
            hourGroupFrame: CGRect(x: originX, y: labelY, width: cardWidth * 2 + innerGap, height: labelHeight)
        )

        if sizeChanged || force {
            reloadVisibleDigits()
            updateMeridiem(lastDisplay.meridiem, force: true)
        }
    }

    private func reloadVisibleDigits() {
        for card in cards where !card.digit.isEmpty {
            setStatic(card, digit: card.digit)
        }
    }

    private func preferencesDidChange() {
        finishTransitions()
        lastDisplay = ClockDisplay()
        meridiemText = nil
        rebuildCards(count: digitCount)
        needsLayout = true
        layoutSubtreeIfNeeded()
        refresh(animated: false)
    }

    // MARK: - Static rendering

    private func setStatic(_ card: DigitCard, digit: String) {
        guard let top = halfImage(digit, top: true),
              let bottom = halfImage(digit, top: false) else { return }
        withDisabledLayerActions {
            card.topLayer.contents = top
            card.bottomLayer.contents = bottom
            card.flipTop.isHidden = true
            card.flipBottom.isHidden = true
            card.flipTop.transform = CATransform3DIdentity
            card.flipBottom.transform = CATransform3DIdentity
        }
        card.digit = digit
    }

    private func halfImage(_ digit: String, top: Bool) -> CGImage? {
        guard cardSize.width > 0, cardSize.height > 0 else { return nil }
        let key = digit + (top ? "-t" : "-b")
        if let cached = imageCache[key] {
            return cached
        }
        guard let image = renderHalf(digit: digit, top: top) else { return nil }
        imageCache[key] = image
        return image
    }

    private func renderHalf(digit: String, top: Bool) -> CGImage? {
        let scale = displayScale
        let pixelWidth = Int(ceil(cardSize.width * scale))
        let pixelHeight = Int(ceil(cardSize.height * 0.5 * scale))
        guard pixelWidth > 0, pixelHeight > 0,
              let context = CGContext(data: nil,
                                      width: pixelWidth,
                                      height: pixelHeight,
                                      bitsPerComponent: 8,
                                      bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        context.interpolationQuality = .high
        context.scaleBy(x: scale, y: scale)
        if top {
            context.translateBy(x: 0, y: -cardSize.height / 2)
        }
        drawCard(digit: digit, in: context)
        return context.makeImage()
    }

    private func drawCard(digit: String, in context: CGContext) {
        let size = cardSize
        let rect = CGRect(origin: .zero, size: size)
        let radius = size.width * 0.05
        let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

        context.saveGState()
        context.addPath(path)
        context.clip()

        let colors = [
            NSColor(calibratedWhite: 0.145, alpha: 1).cgColor,
            NSColor(calibratedWhite: 0.088, alpha: 1).cgColor,
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: colors,
                                     locations: [0, 1]) {
            context.drawLinearGradient(gradient,
                                       start: CGPoint(x: 0, y: size.height),
                                       end: CGPoint(x: 0, y: 0),
                                       options: [])
        }

        drawDigit(digit, in: context, size: size)

        let seam = max(1, size.height * 0.0035)
        context.setFillColor(NSColor.black.cgColor)
        context.fill(CGRect(x: 0, y: size.height / 2 - seam / 2, width: size.width, height: seam))
        context.setFillColor(NSColor(calibratedWhite: 1, alpha: 0.04).cgColor)
        context.fill(CGRect(x: 0, y: size.height / 2 - seam / 2 - 1, width: size.width, height: 1))

        context.restoreGState()

        context.setStrokeColor(NSColor(calibratedWhite: 1, alpha: 0.05).cgColor)
        context.setLineWidth(1)
        context.addPath(CGPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5),
                               cornerWidth: radius,
                               cornerHeight: radius,
                               transform: nil))
        context.strokePath()
    }

    private func drawDigit(_ digit: String, in context: CGContext, size: CGSize) {
        let fontSize = size.height * 0.86
        let font = NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .medium)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            kCTForegroundColorAttributeName as NSAttributedString.Key: NSColor(calibratedWhite: 0.955, alpha: 1).cgColor,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: digit, attributes: attributes))
        let bounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)
        context.textPosition = CGPoint(x: (size.width - bounds.width) / 2 - bounds.minX,
                                       y: (size.height - bounds.height) / 2 - bounds.minY + size.height * 0.02)
        CTLineDraw(line, context)
    }

    private func makeMeridiemImage(_ text: String, size: CGSize) -> CGImage? {
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = displayScale
        let pixelWidth = Int(ceil(size.width * scale))
        let pixelHeight = Int(ceil(size.height * scale))
        guard let context = CGContext(data: nil,
                                      width: pixelWidth,
                                      height: pixelHeight,
                                      bitsPerComponent: 8,
                                      bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        context.interpolationQuality = .high
        context.scaleBy(x: scale, y: scale)

        let fontSize = size.height * 0.82
        let font = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            kCTForegroundColorAttributeName as NSAttributedString.Key: NSColor(calibratedWhite: 1, alpha: 0.82).cgColor,
            kCTKernAttributeName as NSAttributedString.Key: fontSize * 0.12,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
        let bounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)
        context.textPosition = CGPoint(x: 2 - bounds.minX,
                                       y: (size.height - bounds.height) / 2 - bounds.minY)
        CTLineDraw(line, context)
        return context.makeImage()
    }

    private func updateMeridiem(_ text: String?, force: Bool = false) {
        guard let metrics = layoutMetrics,
              preferences.showMeridiem,
              !preferences.use24Hour,
              let text,
              metrics.hourGroupFrame.height > 0 else {
            meridiemLayer.isHidden = true
            return
        }

        let frame = metrics.hourGroupFrame
        if force || meridiemText != text || meridiemLayer.frame != frame {
            let image = makeMeridiemImage(text, size: frame.size)
            withDisabledLayerActions {
                meridiemLayer.frame = frame
                meridiemLayer.contents = image
                meridiemLayer.contentsScale = displayScale
            }
            meridiemText = text
        }
        meridiemLayer.isHidden = false
    }

    // MARK: - Flip animation

    private func beginFlip(_ card: DigitCard, to target: String) {
        prepareFlip(card, to: target)
        startFlipDriver()
    }

    private func prepareFlip(_ card: DigitCard, to target: String) {
        let old = card.digit
        guard old != target, !old.isEmpty,
              let oldTop = halfImage(old, top: true),
              let newTop = halfImage(target, top: true),
              let oldBottom = halfImage(old, top: false),
              let newBottom = halfImage(target, top: false) else {
            setStatic(card, digit: target)
            return
        }

        withDisabledLayerActions {
            card.topLayer.contents = newTop
            card.bottomLayer.contents = oldBottom
            card.flipTop.contents = oldTop
            card.flipTop.isHidden = false
            card.flipTop.transform = flipTransform(0)
            card.flipBottom.contents = newBottom
            card.flipBottom.isHidden = true
            card.flipBottom.transform = flipTransform(-90)
        }

        transitions.append(FlipTransition(card: card, target: target))
    }

    private func startFlipDriver() {
        guard flipTimer == nil, !transitions.isEmpty else { return }
        flipStartTime = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.stepFlips()
        }
        RunLoop.main.add(timer, forMode: .common)
        flipTimer = timer
        stepFlips()
    }

    private func stepFlips() {
        guard !transitions.isEmpty else {
            stopFlipDriver()
            return
        }
        let elapsed = CACurrentMediaTime() - flipStartTime
        let progress = CGFloat(min(1, max(0, elapsed / flipDuration)))
        applyFlip(progress: progress)
        if progress >= 1 {
            finishTransitions()
        }
    }

    private func applyFlip(progress: CGFloat) {
        guard !transitions.isEmpty else { return }
        withDisabledLayerActions {
            for transition in transitions {
                let card = transition.card
                if progress < topPhase {
                    let q = progress / topPhase
                    card.flipTop.isHidden = false
                    card.flipBottom.isHidden = true
                    card.flipTop.transform = flipTransform(90 * q * q)
                } else {
                    let q = (progress - topPhase) / (1 - topPhase)
                    let eased = 1 - (1 - q) * (1 - q)
                    card.flipTop.isHidden = true
                    card.flipBottom.isHidden = false
                    card.flipBottom.transform = flipTransform(-90 + 90 * eased)
                }
            }
        }
    }

    private func finishTransitions() {
        let active = transitions
        transitions.removeAll()
        for transition in active {
            setStatic(transition.card, digit: transition.target)
        }
        stopFlipDriver()
    }

    private func stopFlipDriver() {
        flipTimer?.invalidate()
        flipTimer = nil
    }

    private func flipTransform(_ degrees: CGFloat) -> CATransform3D {
        var transform = CATransform3DIdentity
        transform.m34 = -1 / max(1, cardSize.height * 1.6)
        return CATransform3DRotate(transform, degrees * .pi / 180, 1, 0, 0)
    }

    // MARK: - Snapshot support

    func snapshotCGImage() -> CGImage? {
        guard let layer, bounds.width > 0, bounds.height > 0 else { return nil }
        let scale = displayScale
        let pixelWidth = Int(ceil(bounds.width * scale))
        let pixelHeight = Int(ceil(bounds.height * scale))
        guard let context = CGContext(data: nil,
                                      width: pixelWidth,
                                      height: pixelHeight,
                                      bitsPerComponent: 8,
                                      bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }
        context.scaleBy(x: scale, y: scale)
        layer.render(in: context)
        return context.makeImage()
    }
}
