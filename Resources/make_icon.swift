import Cocoa

// 1. App Icon (1024x1024)
func writeAppIcon(to path: String) throws {
    let size: CGFloat = 1024
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(size),
        pixelsHigh: Int(size),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let rect = NSRect(x: 40, y: 40, width: size - 80, height: size - 80)
    let pathObj = NSBezierPath(roundedRect: rect, xRadius: 210, yRadius: 210)
    let gradient = NSGradient(
        starting: NSColor(calibratedRed: 0.11, green: 0.14, blue: 0.24, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.22, green: 0.27, blue: 0.44, alpha: 1.0)
    )!
    gradient.draw(in: pathObj, angle: -45)

    if let symbol = NSImage(systemSymbolName: "bird.fill", accessibilityDescription: nil) {
        let config = NSImage.SymbolConfiguration(pointSize: 450, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [NSColor(calibratedRed: 0.94, green: 0.96, blue: 1.0, alpha: 1.0)]))
        let configured = symbol.withSymbolConfiguration(config) ?? symbol
        let sSize = configured.size
        let drawRect = NSRect(x: (size - sSize.width) / 2, y: (size - sSize.height) / 2, width: sSize.width, height: sSize.height)
        configured.draw(in: drawRect)
    }

    NSGraphicsContext.restoreGraphicsState()
    if let png = rep.representation(using: .png, properties: [:]) {
        try png.write(to: URL(fileURLWithPath: path))
    }
}

// 2. PopClip Template Icon (256x256 black silhouette)
func writePopClipIcon(to path: String) throws {
    let size: CGFloat = 256
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(size),
        pixelsHigh: Int(size),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    if let symbol = NSImage(systemSymbolName: "bird.fill", accessibilityDescription: nil) {
        let config = NSImage.SymbolConfiguration(pointSize: 165, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.black]))
        let configured = symbol.withSymbolConfiguration(config) ?? symbol
        let sSize = configured.size
        let drawRect = NSRect(x: (size - sSize.width) / 2, y: (size - sSize.height) / 2, width: sSize.width, height: sSize.height)
        configured.draw(in: drawRect)
    }

    NSGraphicsContext.restoreGraphicsState()
    if let png = rep.representation(using: .png, properties: [:]) {
        try png.write(to: URL(fileURLWithPath: path))
    }
}

let args = CommandLine.arguments
let appIconOut = args.count > 1 ? args[1] : "/tmp/kkamagwi_icon_1024.png"
let popIconOut = args.count > 2 ? args[2] : "/tmp/kkamagwi_popclip.png"
try writeAppIcon(to: appIconOut)
try writePopClipIcon(to: popIconOut)
