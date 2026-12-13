// Run with xcrun swift scripts/icon.swift <output.iconset> [concept number, 8 for Guava, 0 for Finder], then use iconutil.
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
let styles = [
    ("Sage", 0xb9ccab, 0xfffbed), ("Apricot", 0xf5bd91, 0xac5036), ("Matcha", 0xd4dea3, 0x454a36),
    ("Clay", 0xdea49a, 0xfff2dc), ("Butter", 0xf5e296, 0x423d32), ("Orchid", 0xd8b9d9, 0x67465f),
    ("Paper", 0xf2efe8, 0x99958d), ("Guava", 0xf4a498, 0x873d45), ("Sand", 0xddcbb1, 0x77784f),
    ("Mint", 0xb7deca, 0x315b49),
]
func draw(_ i: Int) {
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
    if i == -1 {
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
    let (_, bg, fg) = styles[i]
    box(100, 100, 824, 824, 186, [bg, bg], 16)
    switch i {
    case 0, 6:
        let tint = i == 0 ? 0x324b39 : fg
        rect(388, 590, 248, 166, 58, tint)
        rect(439, 606, 146, 100, 18, bg)
        rect(224, 280, 576, 368, 72, tint)
        rect(224, 441, 576, 28, 0, bg)
        rect(439, 367, 146, 166, 32, bg)
        rect(466, 397, 92, 108, 18, fg)
        if i == 6 {
            rect(260, 318, 504, 86, 28, bg)
            rect(260, 511, 504, 99, 28, bg)
        }
    case 1:
        for y in [284, 523] {
            rect(241, y, 542, 216, 52, fg)
            rect(431, y + 116, 162, 39, 19, 0xffecd7)
        }
    case 2:
        for x in [258, 528] {
            for y in [258, 528] {
                if x == 528 && y == 528 {
                    rect(565, 565, 214, 214, 108, 0xfffae4)
                } else {
                    rect(x, y, 238, 238, 52, fg)
                }
            }
        }
    case 3:
        line(
            [
                (254, 631), (512, 767), (770, 631), (512, 493), (254, 631), (254, 381), (512, 245), (770, 381),
                (770, 631),
            ], 50, fg)
        line([(512, 493), (512, 245)], 50, fg)
    case 4:
        line([(332, 310), (621, 599), (600, 709), (677, 769)], 124, fg)
        line([(621, 599), (732, 577), (795, 648)], 96, fg)
        rect(300, 278, 64, 64, 32, bg)
    case 5:
        line([(277, 320), (277, 704), (512, 430), (747, 704), (747, 320)], 98, fg)
    case 7:
        for end in [(377, 736), (592, 658), (739, 495)] { line([(322, 320), end], 85, fg) }
        rect(232, 244, 560, 140, 70, 0xffefe5)
        rect(283, 286, 56, 56, 28, fg)
    case 8:
        rect(231, 280, 562, 464, 78, fg)
        rect(278, 327, 181, 370, 43, bg)
        for y in [327, 532] { rect(506, y, 240, 165, 43, 0xfff1d2) }
    default:
        line(
            [
                (440, 720), (285, 720), (285, 293), (440, 293), (440, 519), (586, 519), (586, 720), (739, 720),
                (739, 293), (586, 293),
            ], 74, fg)
    }
}
let canvas = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: 1250, pixelsHigh: 620, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
    isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: canvas)
NSColor(white: 0.96, alpha: 1).setFill()
NSRect(x: 0, y: 0, width: 1250, height: 620).fill()
for i in styles.indices {
    let x = CGFloat(i % 5) * 250
    let y = CGFloat(1 - i / 5) * 300
    for (size, offset) in [(240, 5), (34, 38)] {
        NSGraphicsContext.saveGraphicsState()
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.translateBy(x: x + CGFloat(offset), y: y + (size == 240 ? 50 : 21))
        ctx.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
        draw(i)
        NSGraphicsContext.restoreGraphicsState()
    }
    let title = String(format: "%02d  %@", i + 1, styles[i].0)
    title.draw(
        at: NSPoint(x: x + 80, y: y + 27),
        withAttributes: [.font: NSFont.systemFont(ofSize: 18, weight: .medium), .foregroundColor: NSColor.black])
}
try canvas.representation(using: .png, properties: [:])!.write(
    to: URL(fileURLWithPath: "docs/screenshots/concepts.png"))
let concept = Int(CommandLine.arguments.last!) ?? 8
precondition((0...styles.count).contains(concept))
for n in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let width = n * factor
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: width, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let scale = CGFloat(width) / 1024
        NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
        draw(concept - 1)
        let name = "icon_\(n)x\(n)" + (factor == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(
            to: URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(name))
    }
}
