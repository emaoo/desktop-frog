import AppKit
import Testing
import FrogArt
import FrogBody

/// Renders the view at the given scale and returns the bitmap.
@MainActor func render(_ frame: Frame, bounds: CellRect, scale: Int) -> NSBitmapImageRep {
    let view = FrogView()
    view.show(frame, bounds: bounds)
    let w = (bounds.maxX - bounds.minX) * 2, h = (bounds.maxY - bounds.minY) * 2
    view.frame = NSRect(x: 0, y: 0, width: w, height: h)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w * scale, pixelsHigh: h * scale,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: w, height: h)
    view.cacheDisplay(in: view.bounds, to: rep)
    return rep
}

/// RGBA of the pixel at (x, y) counted from the top-left of the bitmap.
func pixel(_ rep: NSBitmapImageRep, _ x: Int, _ y: Int) -> [Int] {
    let c = rep.colorAt(x: x, y: y)!.usingColorSpace(.deviceRGB)!
    return [c.redComponent, c.greenComponent, c.blueComponent, c.alphaComponent].map { Int(($0 * 255).rounded()) }
}

@MainActor @Test(arguments: [1, 2]) func drawsEveryArtPixelRightWayUpAndSharp(scale: Int) {
    let frame = Frame(layers: [Layer(rows: Sprites.idle, x: 0, bottom: 0)])
    let rep = render(frame, bounds: frame.bounds, scale: scale)
    #expect(rep.pixelsWide == 80 * scale && rep.pixelsHigh == 56 * scale)
    // Every device pixel must be either exactly the right color or fully clear.
    for row in 0..<14 {
        for col in 0..<20 {
            let ch = Array(Sprites.idle[row])
            let expected: [Int] = col < ch.count ? (Sprites.color(ch[col]).map { [Int($0.r), Int($0.g), Int($0.b), 255] } ?? [0, 0, 0, 0]) : [0, 0, 0, 0]
            for dy in 0..<(4 * scale) {
                for dx in 0..<(4 * scale) {
                    let got = pixel(rep, col * 4 * scale + dx, row * 4 * scale + dy)
                    #expect(got == expected, "art pixel (\(col),\(row)) device (\(dx),\(dy))")
                }
            }
        }
    }
}
