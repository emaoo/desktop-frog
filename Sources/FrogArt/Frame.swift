/// One picture layer. A cell is half an art pixel (2 points). `x` is measured
/// from the sitting frog's left edge and `bottom` up from its feet, in cells.
public struct Layer: Equatable, Sendable {
    public var rows: [String]
    public var x, bottom, pixel: Int      // pixel: 2 normal, 1 for z's
    public init(rows: [String], x: Int, bottom: Int, pixel: Int = 2) {
        self.rows = rows; self.x = x; self.bottom = bottom; self.pixel = pixel
    }
}

public struct CellRect: Equatable, Sendable {
    public var minX, minY, maxX, maxY: Int
    public init(minX: Int, minY: Int, maxX: Int, maxY: Int) {
        self.minX = minX; self.minY = minY; self.maxX = maxX; self.maxY = maxY
    }
    public func union(_ o: CellRect) -> CellRect {
        CellRect(minX: min(minX, o.minX), minY: min(minY, o.minY),
                 maxX: max(maxX, o.maxX), maxY: max(maxY, o.maxY))
    }
}

public struct Frame: Equatable, Sendable {
    public var layers: [Layer]            // drawn in order, the last on top
    public init(layers: [Layer]) { self.layers = layers }

    /// The cells the layers cover. Empty frames cover nothing.
    public var bounds: CellRect {
        let boxes = layers.map { l in
            CellRect(minX: l.x, minY: l.bottom,
                     maxX: l.x + (l.rows.map(\.count).max() ?? 0) * l.pixel,
                     maxY: l.bottom + l.rows.count * l.pixel)
        }
        guard let first = boxes.first else { return CellRect(minX: 0, minY: 0, maxX: 0, maxY: 0) }
        return boxes.dropFirst().reduce(first) { $0.union($1) }
    }
}
