import CoreGraphics
import Foundation
import ImageIO

/// One picture of every distinct frame, labeled, for checking the artwork.
/// It is a development aid: nothing in the running app uses it.
public enum PoseSheet {
    /// A PNG at `scale` image pixels per art pixel (the app draws 4 points per
    /// art pixel). Empty if the image could not be made.
    public static func png(scale: Int) -> Data {
        let cell = max(1, scale / 2)                       // pixels per cell
        let canvas = draw(cell: cell)
        return encode(canvas)
    }

    // MARK: What goes on the sheet

    private struct Group {
        var title: String
        var pose: Pose
        var shots: [(label: String, scene: Scene)]
    }

    private static func groups() -> [Group] {
        func s(_ pose: Pose, _ t: Double, blink: Double? = nil, croak: Double? = nil) -> Scene {
            Scene(pose: pose, elapsed: t, sinceBlink: blink, sinceCroak: croak)
        }
        // Times are chosen well inside each stretch, not on its edge.
        let sleeping: [(String, Double)] = [
            ("A", 0.2), ("A Z1", 0.6), ("A Z2", 1.5), ("A Z3", 3.5),
            ("B", 8.7), ("B Z1", 5.2), ("B Z2", 1.8), ("B Z3", 2.5),
        ]
        return [
            Group(title: "SITTING", pose: .sitting, shots: [
                ("STILL", s(.sitting, 0)),
                ("BLINK", s(.sitting, 0, blink: 0.05)),
                ("CROAK", s(.sitting, 0, croak: 0.2)),
                ("BLINK CROAK", s(.sitting, 0, blink: 0.05, croak: 0.2)),
            ]),
            Group(title: "LAPTOP", pose: .laptop, shots: [
                ("A", s(.laptop, 0.1)), ("B", s(.laptop, 0.35)),
                ("A BLINK", s(.laptop, 0.1, blink: 0.05)), ("B BLINK", s(.laptop, 0.35, blink: 0.05)),
                ("A CROAK", s(.laptop, 0.1, croak: 0.2)), ("B CROAK", s(.laptop, 0.35, croak: 0.2)),
                ("A BLINK CROAK", s(.laptop, 0.1, blink: 0.05, croak: 0.2)),
                ("B BLINK CROAK", s(.laptop, 0.35, blink: 0.05, croak: 0.2)),
            ]),
            Group(title: "SLEEPING", pose: .sleeping, shots: sleeping.map { ($0.0, s(.sleeping, $0.1)) }),
            Group(title: "DANGLING", pose: .dangling, shots: [
                ("LEGS A", s(.dangling, 0.1)), ("LEGS B", s(.dangling, 0.6)),
            ]),
            Group(title: "JUMPING", pose: .jumping, shots: [
                ("0.00 HAPPY", s(.jumping, 0)),
                ("0.40 SQUASH", s(.jumping, 0.4)),
                ("0.60 TAKEOFF", s(.jumping, 0.6)),
                ("0.80 HEART LOW", s(.jumping, 0.8)),
                ("1.22 PEAK", s(.jumping, 1.216)),
                ("1.50 FALLING", s(.jumping, 1.5)),
                ("1.85 LANDING", s(.jumping, 1.85)),
                ("2.20 HAPPY HEART", s(.jumping, 2.2)),
            ]),
        ]
    }

    // MARK: Drawing

    private static let page = Color(0xCF, 0xE0, 0xE6), panel = Color(0xEE, 0xF4, 0xF6), ink = Color(0x1D, 0x1D, 0x1F)

    private static func draw(cell: Int) -> Canvas {
        let font = max(1, cell * 3 / 2)                   // pixels per letter dot
        let pad = 4 * cell, gap = 2 * font
        let labelHeight = 5 * font, titleHeight = 5 * font
        let groups = groups()

        // Measure: every picture of a group sits in the pose's window.
        struct Row { var group: Group; var box: CellRect; var widths: [Int]; var height: Int }
        let rows = groups.map { g -> Row in
            let box = Animator.bounds(g.pose, maxLift: 15)
            let widths = g.shots.map { max((box.maxX - box.minX) * cell, textWidth($0.label, font)) + 2 * pad }
            return Row(group: g, box: box, widths: widths,
                       height: (box.maxY - box.minY) * cell + labelHeight + gap + 2 * pad)
        }
        let width = pad + (rows.map { $0.widths.reduce(0, +) + pad * ($0.widths.count) }.max() ?? 0)
        let height = rows.reduce(pad) { $0 + titleHeight + gap + $1.height + 2 * pad }
        var canvas = Canvas(width: width, height: height, fill: page)

        var y = pad
        for row in rows {
            canvas.text(row.group.title, x: pad, y: y, size: font, color: ink)
            y += titleHeight + gap
            var x = pad
            for (i, shot) in row.group.shots.enumerated() {
                let w = row.widths[i]
                canvas.fill(x: x, y: y, w: w, h: row.height, color: panel)
                let artWidth = (row.box.maxX - row.box.minX) * cell
                let originX = x + pad + (w - 2 * pad - artWidth) / 2 - row.box.minX * cell
                let groundY = y + pad + row.box.maxY * cell        // the y of cell row 0, the feet
                for layer in Animator.frame(shot.scene).layers {
                    canvas.layer(layer, originX: originX, groundY: groundY, cell: cell)
                }
                let labelY = y + row.height - pad - labelHeight
                canvas.text(shot.label, x: x + (w - textWidth(shot.label, font)) / 2, y: labelY, size: font, color: ink)
                x += w + pad
            }
            y += row.height + 2 * pad
        }
        return canvas
    }

    private static func textWidth(_ text: String, _ size: Int) -> Int {
        text.isEmpty ? 0 : text.reduce(0) { $0 + Font.advance($1) * size } - size
    }

    // MARK: PNG

    private static func encode(_ canvas: Canvas) -> Data {
        guard let provider = CGDataProvider(data: Data(canvas.pixels) as CFData),
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let image = CGImage(width: canvas.width, height: canvas.height, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: canvas.width * 4, space: space,
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        else { return Data() }
        let out = NSMutableData()
        guard let target = CGImageDestinationCreateWithData(out, "public.png" as CFString, 1, nil) else { return Data() }
        CGImageDestinationAddImage(target, image, nil)
        return CGImageDestinationFinalize(target) ? out as Data : Data()
    }
}

private struct Color {
    var r, g, b: UInt8
    init(_ r: UInt8, _ g: UInt8, _ b: UInt8) { self.r = r; self.g = g; self.b = b }
    init(_ c: RGB) { r = c.r; g = c.g; b = c.b }
}

/// A plain grid of pixels, top row first, with hard edges.
private struct Canvas {
    let width, height: Int
    var pixels: [UInt8]

    init(width: Int, height: Int, fill: Color) {
        self.width = width; self.height = height
        pixels = []
        pixels.reserveCapacity(width * height * 4)
        for _ in 0..<(width * height) { pixels.append(fill.r); pixels.append(fill.g); pixels.append(fill.b); pixels.append(255) }
    }

    mutating func fill(x: Int, y: Int, w: Int, h: Int, color: Color) {
        for yy in max(0, y)..<min(height, y + h) {
            for xx in max(0, x)..<min(width, x + w) {
                let i = (yy * width + xx) * 4
                pixels[i] = color.r; pixels[i + 1] = color.g; pixels[i + 2] = color.b
            }
        }
    }

    /// `groundY` is the image row of the feet; `originX` the image column of cell 0.
    mutating func layer(_ layer: Layer, originX: Int, groundY: Int, cell: Int) {
        let top = layer.bottom + layer.rows.count * layer.pixel
        for (r, row) in layer.rows.enumerated() {
            for (c, ch) in row.enumerated() {
                guard let rgb = Sprites.color(ch) else { continue }
                fill(x: originX + (layer.x + c * layer.pixel) * cell,
                     y: groundY - (top - r * layer.pixel) * cell,
                     w: layer.pixel * cell, h: layer.pixel * cell, color: Color(rgb))
            }
        }
    }

    mutating func text(_ text: String, x: Int, y: Int, size: Int, color: Color) {
        var cursor = x
        for ch in text {
            let glyph = Font.glyph(ch)
            for (r, row) in glyph.enumerated() {
                for (c, dot) in row.enumerated() where dot == "X" {
                    fill(x: cursor + c * size, y: y + r * size, w: size, h: size, color: color)
                }
            }
            cursor += Font.advance(ch) * size
        }
    }
}

/// A 5 dot tall font for the labels: capitals, digits, space and point. Most
/// letters are 3 dots wide; M, N and W are 5, because 3 is too narrow to tell
/// an N from a Π.
private enum Font {
    static func glyph(_ c: Character) -> [[Character]] {
        (table[c] ?? table[" "]!).split(separator: "/").map { Array($0) }
    }
    /// Dots across plus one dot of space.
    static func advance(_ c: Character) -> Int { glyph(c)[0].count + 1 }
    private static let table: [Character: String] = [
        " ": ".../.../.../.../...", ".": ".../.../.../.../.X.",
        "A": ".X./X.X/XXX/X.X/X.X", "B": "XX./X.X/XX./X.X/XX.", "C": ".XX/X../X../X../.XX",
        "D": "XX./X.X/X.X/X.X/XX.", "E": "XXX/X../XX./X../XXX", "F": "XXX/X../XX./X../X..",
        "G": ".XX/X../X.X/X.X/.XX", "H": "X.X/X.X/XXX/X.X/X.X", "I": "XXX/.X./.X./.X./XXX",
        "J": "..X/..X/..X/X.X/.X.", "K": "X.X/XX./X../XX./X.X", "L": "X../X../X../X../XXX",
        "M": "X...X/XX.XX/X.X.X/X...X/X...X", "N": "X...X/XX..X/X.X.X/X..XX/X...X", "O": ".X./X.X/X.X/X.X/.X.",
        "P": "XX./X.X/XX./X../X..", "Q": ".X./X.X/X.X/XX./.XX", "R": "XX./X.X/XX./X.X/X.X",
        "S": ".XX/X../.X./..X/XX.", "T": "XXX/.X./.X./.X./.X.", "U": "X.X/X.X/X.X/X.X/XXX",
        "V": "X.X/X.X/X.X/X.X/.X.", "W": "X...X/X...X/X.X.X/XX.XX/X...X", "X": "X.X/X.X/.X./X.X/X.X",
        "Y": "X.X/X.X/.X./.X./.X.", "Z": "XXX/..X/.X./X../XXX",
        "0": "XXX/X.X/X.X/X.X/XXX", "1": ".X./XX./.X./.X./XXX", "2": ".X./X.X/..X/.X./XXX",
        "3": "XX./..X/.XX/..X/XX.", "4": "X.X/X.X/XXX/..X/..X", "5": "XXX/X../XX./..X/XX.",
        "6": ".XX/X../XXX/X.X/XXX", "7": "XXX/..X/.X./.X./.X.", "8": "XXX/X.X/XXX/X.X/XXX",
        "9": "XXX/X.X/XXX/..X/XX.",
    ]
}
