import AppKit
import FrogArt

/// Draws a `Frame` as crisp squares, one per art pixel. The view covers the
/// window; `bounds` of the picture (in cells) says where cell (0, 0) sits.
@MainActor public final class FrogView: NSView {
    private var art = Frame(layers: [])
    private var cells = CellRect(minX: 0, minY: 0, maxX: 0, maxY: 0)

    public override var isFlipped: Bool { false }
    public override var isOpaque: Bool { false }

    public func show(_ frame: Frame, bounds: CellRect) {
        art = frame
        cells = bounds
        needsDisplay = true
    }

    public override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current else { return }
        context.shouldAntialias = false
        context.cgContext.clear(dirtyRect)
        let cell = Placement.cell
        for layer in art.layers {
            for (r, row) in layer.rows.enumerated() {
                // Row 0 is the top of the picture; y grows upward here.
                let topCell = layer.bottom + (layer.rows.count - r) * layer.pixel
                for (c, ch) in row.enumerated() {
                    guard let rgb = Sprites.color(ch) else { continue }
                    NSColor(srgbRed: CGFloat(rgb.r) / 255, green: CGFloat(rgb.g) / 255,
                            blue: CGFloat(rgb.b) / 255, alpha: 1).setFill()
                    NSRect(x: CGFloat(layer.x + c * layer.pixel - cells.minX) * cell,
                           y: CGFloat(topCell - layer.pixel - cells.minY) * cell,
                           width: CGFloat(layer.pixel) * cell,
                           height: CGFloat(layer.pixel) * cell).fill()
                }
            }
        }
    }
}
