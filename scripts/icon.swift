// Run with xcrun swift scripts/icon.swift <output.iconset> [--finder], then use iconutil.
import AppKit

func color(_ hex: Int) -> NSColor {
    NSColor(
        srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255,
        alpha: 1)
}
func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ colors: [Int], _ shade: CGFloat = 0) {
    NSGraphicsContext.saveGraphicsState()
    let path = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
    if shade > 0 {
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -shade / 2)
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.4)
        shadow.shadowBlurRadius = shade
        shadow.set()
        color(colors.last!).setFill()
        path.fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(colors: colors.map(color))!.draw(in: path, angle: -90)
}
func draw(finder: Bool) {
    func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ r: Int, _ c: Int) {
        box(CGFloat(x), CGFloat(y), CGFloat(w), CGFloat(h), CGFloat(r), [c, c])
    }
    func line(_ points: [(Int, Int)], _ w: CGFloat, _ c: Int) {
        let p = NSBezierPath()
        for (k, v) in points.enumerated() {
            let a = NSPoint(x: v.0, y: v.1)
            if k == 0 { p.move(to: a) } else { p.line(to: a) }
        }
        p.lineCapStyle = .round
        p.lineJoinStyle = .round
        p.lineWidth = w
        color(c).setStroke()
        p.stroke()
    }
    if finder {
        // Finder uses the extension bundle icon on both light and dark menus.
        for (pad, ink) in [(24, 0xffffff), (0, 0x242424)] {
            for end in [(311, 890), (608, 784), (824, 554)] {
                line([(221, 296), end], CGFloat(100 + 2 * pad), ink)
            }
            rect(106 - pad, 176 - pad, 812 + pad * 2, 234 + pad * 2, 117 + pad, ink)
        }
        rect(173, 243, 100, 100, 50, 0xffffff)
        return
    }
    let bg = 0xf4a498
    let fg = 0x873d45
    box(100, 100, 824, 824, 186, [bg, bg], 16)
    for end in [(377, 736), (592, 658), (739, 495)] { line([(322, 320), end], 85, fg) }
    rect(232, 244, 560, 140, 70, 0xffefe5)
    rect(283, 286, 56, 56, 28, fg)
}

let finder = CommandLine.arguments.dropFirst(2).contains("--finder")
for n in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let width = n * factor
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: width, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let scale = CGFloat(width) / 1024
        NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
        draw(finder: finder)
        let name = "icon_\(n)x\(n)" + (factor == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(
            to: URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(name))
    }
}
