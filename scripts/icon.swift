// Run with xcrun swift scripts/icon.swift <output.iconset>, then use iconutil.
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
func draw() {
    box(100, 100, 824, 824, 186, [0xffad54, 0xff5926, 0xb51c08], 20)
    box(106, 110, 812, 808, 181, [0xff8734, 0xfa421a, 0xc02109])
    box(365, 638, 294, 174, 55, [0x55483e, 0x231f1a], 10)
    box(413, 675, 198, 89, 18, [0xc8330c, 0xf7561b])
    box(188, 274, 648, 423, 67, [0xffb16a, 0xe13e0a, 0x871506], 28)
    box(200, 294, 624, 387, 56, [0x57120b, 0x1f1611])
    NSGraphicsContext.saveGraphicsState()
    let transform = NSAffineTransform()
    transform.translateX(by: 512, yBy: 560)
    transform.rotate(byDegrees: -10)
    transform.concat()
    box(-218, -165, 436, 343, 32, [0xfffef8, 0xffe2bf], 13)
    box(-190, -113, 380, 264, 16, [0xffab34, 0xffde67, 0xfff3c9])
    color(0xfffbea).setFill()
    NSBezierPath(ovalIn: NSRect(x: -133, y: 35, width: 79, height: 79)).fill()
    let hills = NSBezierPath()
    hills.move(to: NSPoint(x: -190, y: -43))
    for (x, y) in [(-89, 22), (-22, -19), (70, 79), (190, -16), (190, -116), (-190, -116)] {
        hills.line(to: NSPoint(x: x, y: y))
    }
    hills.close()
    NSGradient(colors: [color(0x6e4438), color(0x261e20)])!.draw(in: hills, angle: -90)
    NSGraphicsContext.restoreGraphicsState()
    box(188, 225, 648, 302, 62, [0xffb445, 0xf55513, 0x921407], 21)
    box(194, 235, 636, 282, 57, [0xff8524, 0xf7460e, 0xc62808])
    box(179, 437, 666, 89, 31, [0xffc666, 0xff7a1a, 0xe63708], 10)
    box(431, 351, 162, 184, 32, [0x48251f, 0x130f0e], 9)
    box(444, 366, 136, 162, 22, [0xfff9db, 0x9d8e78, 0xfffaf0, 0xc7b9a8])
    box(464, 392, 96, 43, 12, [0x231c17, 0x593527])
}
for n in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let width = n * factor
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: width, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let scale = CGFloat(width) / 1024
        NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
        draw()
        let name = "icon_\(n)x\(n)" + (factor == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(
            to: URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(name))
    }
}
