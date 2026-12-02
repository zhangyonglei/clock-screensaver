import AppKit
import CoreText

// Icon artwork is authored in a 1024x1024 coordinate space and scaled to any output size.

private let cardTop = NSColor(calibratedWhite: 0.205, alpha: 1)
private let cardBottom = NSColor(calibratedWhite: 0.105, alpha: 1)
private let digitColor = NSColor(calibratedWhite: 0.97, alpha: 1)

private func drawDigit(_ digit: String,
                       in context: CGContext,
                       rect: CGRect,
                       fontSize: CGFloat,
                       weight: NSFont.Weight) {
    let font = NSFont.systemFont(ofSize: fontSize, weight: weight)
    let attributes: [NSAttributedString.Key: Any] = [
        .font: font,
        kCTForegroundColorAttributeName as NSAttributedString.Key: digitColor.cgColor,
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: digit, attributes: attributes))
    let bounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)
    context.textPosition = CGPoint(x: rect.midX - bounds.width / 2 - bounds.minX,
                                   y: rect.midY - bounds.height / 2 - bounds.minY + rect.height * 0.018)
    CTLineDraw(line, context)
}

private func drawCard(in context: CGContext, rect: CGRect, digit: String) {
    let radius = rect.width * 0.085
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -rect.height * 0.045),
                      blur: rect.height * 0.105,
                      color: NSColor.black.withAlphaComponent(0.72).cgColor)
    context.addPath(path)
    context.setFillColor(cardBottom.cgColor)
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(path)
    context.clip()

    let colors = [cardTop.cgColor, cardBottom.cgColor] as CFArray
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors,
                                 locations: [0, 1]) {
        context.drawLinearGradient(gradient,
                                   start: CGPoint(x: rect.midX, y: rect.maxY),
                                   end: CGPoint(x: rect.midX, y: rect.minY),
                                   options: [])
    }

    let highlight = [NSColor(calibratedWhite: 1, alpha: 0.075).cgColor,
                     NSColor(calibratedWhite: 1, alpha: 0).cgColor] as CFArray
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: highlight,
                                 locations: [0, 1]) {
        context.drawLinearGradient(gradient,
                                   start: CGPoint(x: rect.midX, y: rect.maxY),
                                   end: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.30),
                                   options: [])
    }

    let innerShadow = [NSColor(calibratedWhite: 0, alpha: 0).cgColor,
                       NSColor(calibratedWhite: 0, alpha: 0.22).cgColor] as CFArray
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: innerShadow,
                                 locations: [0, 1]) {
        context.drawLinearGradient(gradient,
                                   start: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.24),
                                   end: CGPoint(x: rect.midX, y: rect.minY),
                                   options: [])
    }

    drawDigit(digit, in: context, rect: rect, fontSize: rect.height * 0.86, weight: .semibold)

    let seam = rect.height * 0.011
    context.setFillColor(NSColor.black.cgColor)
    context.fill(CGRect(x: rect.minX, y: rect.midY - seam / 2, width: rect.width, height: seam))
    context.setFillColor(NSColor(calibratedWhite: 1, alpha: 0.06).cgColor)
    context.fill(CGRect(x: rect.minX, y: rect.midY - seam / 2 - 1.5, width: rect.width, height: 1.5))

    context.restoreGState()

    context.setStrokeColor(NSColor(calibratedWhite: 1, alpha: 0.055).cgColor)
    context.setLineWidth(1.5)
    context.addPath(CGPath(roundedRect: rect.insetBy(dx: 0.75, dy: 0.75),
                           cornerWidth: radius,
                           cornerHeight: radius,
                           transform: nil))
    context.strokePath()
}

private func drawTile(in context: CGContext) {
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let radius: CGFloat = 185
    let path = CGPath(roundedRect: tile, cornerWidth: radius, cornerHeight: radius, transform: nil)

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -16),
                      blur: 40,
                      color: NSColor.black.withAlphaComponent(0.55).cgColor)
    context.addPath(path)
    context.setFillColor(NSColor(calibratedWhite: 0.05, alpha: 1).cgColor)
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(path)
    context.clip()

    let colors = [NSColor(calibratedWhite: 0.095, alpha: 1).cgColor,
                  NSColor(calibratedWhite: 0.012, alpha: 1).cgColor] as CFArray
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors,
                                 locations: [0, 1]) {
        context.drawLinearGradient(gradient,
                                   start: CGPoint(x: 512, y: 924),
                                   end: CGPoint(x: 512, y: 100),
                                   options: [])
    }

    let glow = [NSColor(calibratedWhite: 1, alpha: 0.06).cgColor,
                NSColor(calibratedWhite: 1, alpha: 0).cgColor] as CFArray
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: glow,
                                 locations: [0, 1]) {
        context.drawRadialGradient(gradient,
                                   startCenter: CGPoint(x: 512, y: 700),
                                   startRadius: 0,
                                   endCenter: CGPoint(x: 512, y: 700),
                                   endRadius: 430,
                                   options: [])
    }

    context.restoreGState()

    context.setStrokeColor(NSColor(calibratedWhite: 1, alpha: 0.08).cgColor)
    context.setLineWidth(2)
    context.addPath(CGPath(roundedRect: tile.insetBy(dx: 1, dy: 1),
                           cornerWidth: radius,
                           cornerHeight: radius,
                           transform: nil))
    context.strokePath()
}

private func drawFourCards(in context: CGContext, digits: [String], colon: Bool) {
    let height: CGFloat = 232
    let width = height * 0.78
    let innerGap: CGFloat = 11
    let groupGap: CGFloat = 52
    let totalWidth = width * 4 + innerGap * 2 + groupGap
    let bottom: CGFloat = 512 - height / 2 + 10

    var x = 512 - totalWidth / 2
    for (index, digit) in digits.enumerated() {
        let rect = CGRect(x: x, y: bottom, width: width, height: height)
        drawCard(in: context, rect: rect, digit: digit)
        x += width + (index == 1 ? groupGap : innerGap)
    }

    if colon {
        let dot = height * 0.058
        let centerX: CGFloat = 512
        let centerY: CGFloat = bottom + height / 2
        context.setFillColor(NSColor(calibratedWhite: 0.93, alpha: 0.92).cgColor)
        for offset in [height * 0.105, -height * 0.105] {
            context.fillEllipse(in: CGRect(x: centerX - dot / 2,
                                           y: centerY + offset - dot / 2,
                                           width: dot,
                                           height: dot))
        }
    }
}

private func drawTwoCards(in context: CGContext, digits: [String]) {
    let height: CGFloat = 360
    let width = height * 0.78
    let gap: CGFloat = 26
    let totalWidth = width * 2 + gap
    let bottom: CGFloat = 512 - height / 2 + 8

    var x = 512 - totalWidth / 2
    for digit in digits {
        drawCard(in: context, rect: CGRect(x: x, y: bottom, width: width, height: height), digit: digit)
        x += width + gap
    }
}

private func drawPremiumTwoCards(in context: CGContext) {
    let height: CGFloat = 420
    let width = height * 0.76
    let gap: CGFloat = 36
    let totalWidth = width * 2 + gap
    let bottom: CGFloat = 512 - height / 2 + 6
    let digits = ["1", "2"]

    var x = 512 - totalWidth / 2
    for digit in digits {
        drawCard(in: context, rect: CGRect(x: x, y: bottom, width: width, height: height), digit: digit)
        x += width + gap
    }
}

private func drawSingleCard(in context: CGContext, digit: String) {
    let height: CGFloat = 640
    let width = height * 0.78
    let rect = CGRect(x: 512 - width / 2, y: 512 - height / 2, width: width, height: height)
    drawCard(in: context, rect: rect, digit: digit)
}

private func renderIcon(variant: String, size: Int) -> CGImage? {
    guard let context = CGContext(data: nil,
                                  width: size,
                                  height: size,
                                  bitsPerComponent: 8,
                                  bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
        return nil
    }
    context.setShouldAntialias(true)
    context.interpolationQuality = .high
    let scale = CGFloat(size) / 1024
    context.scaleBy(x: scale, y: scale)

    drawTile(in: context)
    switch variant {
    case "four": drawFourCards(in: context, digits: ["1", "0", "0", "9"], colon: false)
    case "fourColon": drawFourCards(in: context, digits: ["0", "9", "4", "1"], colon: true)
    case "two12": drawTwoCards(in: context, digits: ["1", "2"])
    case "twoPremium": drawPremiumTwoCards(in: context)
    case "two10": drawTwoCards(in: context, digits: ["1", "0"])
    default: drawSingleCard(in: context, digit: "9")
    }
    return context.makeImage()
}

private func writePNG(_ image: CGImage, to url: URL) {
    let representation = NSBitmapImageRep(cgImage: image)
    guard let data = representation.representation(using: .png, properties: [:]) else { return }
    try? data.write(to: url)
}

let arguments = CommandLine.arguments
guard arguments.count >= 3 else {
    print("usage: IconGen preview <dir> | IconGen iconset <dir> [four|fourColon|two12|two10|one]")
    exit(1)
}

let mode = arguments[1]
let outputDirectory = URL(fileURLWithPath: arguments[2], isDirectory: true)
try? FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

if mode == "preview" {
    for variant in ["fourColon", "twoPremium", "two12", "four", "one"] {
        for size in [512, 128] {
            if let image = renderIcon(variant: variant, size: size) {
                writePNG(image, to: outputDirectory.appendingPathComponent("\(variant)-\(size).png"))
            }
        }
    }
    print("✓ 图标预览已生成: \(outputDirectory.path)")
} else {
    let variant = arguments.count > 3 ? arguments[3] : "two12"
    let sizes: [(String, Int)] = [
        ("icon_16x16", 16),
        ("icon_16x16@2x", 32),
        ("icon_32x32", 32),
        ("icon_32x32@2x", 64),
        ("icon_128x128", 128),
        ("icon_128x128@2x", 256),
        ("icon_256x256", 256),
        ("icon_256x256@2x", 512),
        ("icon_512x512", 512),
        ("icon_512x512@2x", 1024),
    ]
    for (name, size) in sizes {
        guard let image = renderIcon(variant: variant, size: size) else { continue }
        writePNG(image, to: outputDirectory.appendingPathComponent(name + ".png"))
    }
    print("✓ iconset 已生成: \(outputDirectory.path)（\(variant)）")
}
