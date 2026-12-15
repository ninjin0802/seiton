// Renders the app icon from the vendored Phosphor broom.svg into an .iconset.
// Usage: swift scripts/make-icon.swift <broom.svg> <out.iconset>
import AppKit

let args = CommandLine.arguments
guard args.count == 3, let broom = NSImage(contentsOf: URL(fileURLWithPath: args[1])) else {
    FileHandle.standardError.write("usage: make-icon.swift <broom.svg> <out.iconset>\n".data(using: .utf8)!)
    exit(1)
}
let out = URL(fileURLWithPath: args[2])
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px) / 1024
    // macOS icon grid: 100 px inset on a 1024 canvas, corner radius 22.5% of 1024.
    let tile = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let path = NSBezierPath(roundedRect: tile, xRadius: 230.4 * s, yRadius: 230.4 * s)
    NSGradient(starting: .systemIndigo, ending: .systemBlue)!.draw(in: path, angle: 90)  // blue on top
    // Broom tinted white: draw the glyph, then fill its alpha with white.
    let g = 1024 * 0.6 * s
    let glyph = NSRect(x: (CGFloat(px) - g) / 2, y: (CGFloat(px) - g) / 2, width: g, height: g)
    let white = NSImage(size: glyph.size, flipped: false) { r in
        broom.draw(in: r)
        NSColor.white.set()
        r.fill(using: .sourceAtop)
        return true
    }
    white.draw(in: glyph)
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
    try render(size).write(to: out.appendingPathComponent("icon_\(size)x\(size).png"))
    try render(size * 2).write(to: out.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
