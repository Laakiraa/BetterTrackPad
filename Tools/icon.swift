import AppKit
let img = NSImage(size: .init(width: 1024, height: 1024), flipped: false) { _ in
    let r = NSBezierPath(roundedRect: .init(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: .init(srgbRed: 0.16, green: 0.20, blue: 0.27, alpha: 1), ending: .init(srgbRed: 0.07, green: 0.08, blue: 0.12, alpha: 1))!.draw(in: r, angle: -90)
    NSColor(white: 1, alpha: 0.12).setFill()
    NSBezierPath(roundedRect: .init(x: 220, y: 312, width: 584, height: 400), xRadius: 56, yRadius: 56).fill()
    for (x, fill, c) in [(252.0, 0.45, NSColor.systemYellow), (724.0, 0.75, NSColor.systemTeal)] {
        NSColor(white: 1, alpha: 0.18).setFill()
        NSBezierPath(roundedRect: .init(x: x, y: 352, width: 48, height: 320), xRadius: 24, yRadius: 24).fill()
        c.setFill()
        NSBezierPath(roundedRect: .init(x: x, y: 352, width: 48, height: 320 * fill), xRadius: 24, yRadius: 24).fill()
    }
    return true
}
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
