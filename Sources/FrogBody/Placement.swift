import CoreGraphics
import FrogArt

public struct ScreenInfo: Equatable, Sendable {
    public var frame, visible: CGRect
    public init(frame: CGRect, visible: CGRect) { self.frame = frame; self.visible = visible }
}

/// Pure geometry. An anchor is the screen point at the sitting frog's bottom
/// left, its feet. A cell is 2 points.
public enum Placement {
    public static let frogSize = CGSize(width: 80, height: 56)
    static let cell: CGFloat = 2
    static let rightMargin: CGFloat = 40

    /// The starting corner: on the bottom edge of the visible area (above a
    /// bottom Dock, beside a right one), 40 points in from its right edge.
    public static func start(on main: ScreenInfo) -> CGPoint {
        CGPoint(x: main.visible.maxX - frogSize.width - rightMargin, y: main.visible.minY)
    }

    public static func windowFrame(anchor: CGPoint, bounds: CellRect) -> CGRect {
        CGRect(x: anchor.x + CGFloat(bounds.minX) * cell,
               y: anchor.y + CGFloat(bounds.minY) * cell,
               width: CGFloat(bounds.maxX - bounds.minX) * cell,
               height: CGFloat(bounds.maxY - bounds.minY) * cell)
    }
}
