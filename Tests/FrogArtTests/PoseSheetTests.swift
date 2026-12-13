import CoreGraphics
import Foundation
import ImageIO
import Testing
import FrogArt

/// The sheet's pixels, top row first, as (r, g, b).
private struct Picture {
    let width, height: Int
    let rgb: [UInt32]
    func at(_ x: Int, _ y: Int) -> UInt32 { rgb[y * width + x] }
    func count(of color: UInt32) -> Int { rgb.filter { $0 == color }.count }
    /// Rows, top first, in which `color` appears, with how many separate runs of it each has.
    func runs(of color: UInt32) -> [(row: Int, runs: Int, pixels: Int)] {
        (0..<height).compactMap { y in
            var runs = 0, pixels = 0, inRun = false
            for x in 0..<width {
                let hit = at(x, y) == color
                if hit { pixels += 1; if !inRun { runs += 1 } }
                inRun = hit
            }
            return pixels > 0 ? (y, runs, pixels) : nil
        }
    }
}

private func decode(_ png: Data) throws -> Picture {
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    #expect(CGImageSourceGetType(source) as String? == "public.png")
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let w = image.width, h = image.height
    var bytes = [UInt8](repeating: 0, count: w * h * 4)
    let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
        guard let context = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                      bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        context.interpolationQuality = .none
        context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return true
    }
    #expect(drawn)
    let rgb = (0..<(w * h)).map { i in
        UInt32(bytes[i * 4]) << 16 | UInt32(bytes[i * 4 + 1]) << 8 | UInt32(bytes[i * 4 + 2])
    }
    return Picture(width: w, height: h, rgb: rgb)
}

private let white: UInt32 = 0xFFFFFF, heartRed: UInt32 = 0xE0524D, zGreen: UInt32 = 0x3E6B4C
private let laptopBase: UInt32 = 0x5B6577, laptopScreen: UInt32 = 0x8E99AB, outline: UInt32 = 0x17330F

@Test func poseSheetHasTheRightSizeAndEveryKindOfPicture() throws {
    let sheet = try decode(PoseSheet.png(scale: 4))
    #expect(sheet.width == 1352 && sheet.height == 756, "size \(sheet.width) x \(sheet.height)")

    // Each count is of one art color that only one kind of picture uses, so a
    // missing row of frogs, a missing frame, or the wrong scale changes it.
    // One art pixel is 4 x 4 image pixels = 16; a z's pixel is 2 x 2 = 4.
    // Wide eyes: 2 dangling frames x 2 eyes x 8 white art pixels.
    #expect(sheet.count(of: white) == 2 * 2 * 8 * 16, "dangling eyes")
    // Heart: 16 art pixels, in the 5 jump frames that show it.
    #expect(sheet.count(of: heartRed) == 5 * 16 * 16, "hearts")
    // z: 10 pixels each; 0+1+2+3 z's in each of the two breathing states.
    #expect(sheet.count(of: zGreen) == 2 * (0 + 1 + 2 + 3) * 10 * 4, "z's")
    // Laptop: 9 base and 14 screen art pixels in each of 8 laptop frames.
    #expect(sheet.count(of: laptopBase) == 8 * 9 * 16, "laptop bases")
    #expect(sheet.count(of: laptopScreen) == 8 * 14 * 16, "laptop screens")
}

extension Picture {
    /// Pixels of `color` inside a window, as (x, y).
    func hits(of color: UInt32, columns: Range<Int>, rows: Range<Int>) -> [(x: Int, y: Int)] {
        rows.flatMap { y in columns.compactMap { x in at(x, y) == color ? (x, y) : nil } }
    }
}

@Test func poseSheetPicturesAreTheRightWayUpAndNotMirrored() throws {
    let sheet = try decode(PoseSheet.png(scale: 4))
    let all = 0..<sheet.width, tall = 0..<sheet.height

    // Heart: two bumps on top (2 art pixels wide, 2 runs), one point at the bottom
    // (1 art pixel, 1 run). Looked at in a window around the first heart only.
    let firstHeartX = try #require(sheet.hits(of: heartRed, columns: all, rows: tall).map(\.x).min())
    func heartRows(_ x0: Int) -> [(row: Int, runs: Int, pixels: Int)] {
        var window = sheet
        window = Picture(width: sheet.width, height: sheet.height, rgb: sheet.rgb.enumerated().map { i, c in
            (i % sheet.width >= x0 && i % sheet.width < x0 + 20) ? c : 0 })
        return window.runs(of: heartRed)
    }
    let rows = heartRows(firstHeartX)
    #expect(rows.first?.runs == 2 && rows.first?.pixels == 8, "heart top")
    #expect(rows.last?.runs == 1 && rows.last?.pixels == 4, "heart point")

    // The first sitting frog: from its first outline row, 36 to 40 image rows down.
    // The top has one outline pixel; the bottom is the long 16-pixel foot line.
    let firstOutline = try #require(sheet.runs(of: outline).first)
    let x0 = try #require(sheet.hits(of: outline, columns: all, rows: firstOutline.row..<firstOutline.row + 1).map(\.x).min())
    let frogRows = firstOutline.row..<firstOutline.row + 40
    let cols = x0..<x0 + 84
    let topLine = sheet.hits(of: outline, columns: cols, rows: firstOutline.row..<firstOutline.row + 1)
    #expect(topLine.count <= 8, "top of the first frog has \(topLine.count) outline pixels")
    let footLine = (frogRows).map { y in sheet.hits(of: outline, columns: cols, rows: y..<y + 1).count }.max()!
    #expect(footLine == 16 * 4, "foot line is \(footLine) pixels")
    #expect(sheet.hits(of: outline, columns: cols, rows: (firstOutline.row + 36)..<(firstOutline.row + 40)).count >= 64)

    // z: full bar, then the slant runs from upper right to lower left.
    let zTop = try #require(sheet.runs(of: zGreen).first).row
    let zLeft = try #require(sheet.hits(of: zGreen, columns: all, rows: zTop..<zTop + 1).map(\.x).min())
    func leftmost(_ dy: Int) -> Int? { sheet.hits(of: zGreen, columns: zLeft..<zLeft + 8, rows: (zTop + dy)..<(zTop + dy + 1)).map(\.x).min() }
    #expect(sheet.hits(of: zGreen, columns: zLeft..<zLeft + 8, rows: zTop..<zTop + 1).count == 8, "z top bar")
    #expect(leftmost(2)! > leftmost(4)!, "z slant")

    // Laptop: screen above and to the left of its base.
    let screen = sheet.hits(of: laptopScreen, columns: all, rows: tall), base = sheet.hits(of: laptopBase, columns: all, rows: tall)
    #expect(screen.map(\.y).min()! < base.map(\.y).min()!, "laptop screen is above its base")
    #expect(screen.map(\.x).min()! < base.map(\.x).min()!, "laptop screen is left of its base")
}
