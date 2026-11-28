// Renders the app icon PNGs into an .iconset folder.
// Usage: swift scripts/make_icon.swift <output.iconset>
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments[1])
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px)

    // Rounded-square background (macOS icon grid: ~80% of canvas).
    let inset = s * 0.1
    let rect = NSRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    let bg = NSBezierPath(roundedRect: rect, xRadius: rect.width * 0.225, yRadius: rect.width * 0.225)
    NSGradient(colors: [NSColor(calibratedRed: 0.20, green: 0.22, blue: 0.30, alpha: 1),
                        NSColor(calibratedRed: 0.08, green: 0.09, blue: 0.13, alpha: 1)])!
        .draw(in: bg, angle: -90)

    // Cursor glyph, half faded to suggest "hiding".
    let config = NSImage.SymbolConfiguration(pointSize: s * 0.42, weight: .regular)
        .applying(.init(paletteColors: [.white]))
    if let symbol = NSImage(systemSymbolName: "cursorarrow", accessibilityDescription: nil)?
        .withSymbolConfiguration(config) {
        let size = symbol.size
        let symbolRect = NSRect(x: (s - size.width) / 2 + s * 0.02, y: (s - size.height) / 2,
                                width: size.width, height: size.height)
        // Draw the arrow in its own layer, then erase it progressively toward the tail.
        let cg = NSGraphicsContext.current!.cgContext
        cg.beginTransparencyLayer(auxiliaryInfo: nil)
        symbol.draw(in: symbolRect, from: .zero, operation: .sourceOver, fraction: 1)
        NSGraphicsContext.current?.compositingOperation = .destinationOut
        NSGradient(colors: [NSColor(white: 0, alpha: 0), NSColor(white: 0, alpha: 0.9)])!
            .draw(in: symbolRect, angle: -60)
        cg.endTransparencyLayer()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for base in [16, 32, 128, 256, 512] {
    try render(base).write(to: out.appendingPathComponent("icon_\(base)x\(base).png"))
    try render(base * 2).write(to: out.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
