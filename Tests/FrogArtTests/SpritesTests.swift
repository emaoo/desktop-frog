import Foundation
import Testing
import FrogArt

@Test func idleSpriteIsTwentyByFourteen() {
    #expect(Sprites.idle.count == 14 && Sprites.idle.map(\.count).allSatisfy { $0 <= 20 })
}

@Test func frameBoundsCoverEveryLayer() {
    let frame = Frame(layers: [
        Layer(rows: Sprites.idle, x: 0, bottom: 0),
        Layer(rows: ["zz", "z."], x: 30, bottom: 40, pixel: 1),
    ])
    #expect(frame.bounds == CellRect(minX: 0, minY: 0, maxX: 40, maxY: 42))
}

@Test func artMatchesTheApprovedReference() throws {
    // Tests/FrogArtTests/SpritesTests.swift -> repository root
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let page = try String(contentsOf: root.appendingPathComponent("docs/superpowers/specs/reference/frog-poses.html"), encoding: .utf8)

    // const idle=[ 'row', 'row', ... ];
    let idleBlock = try #require(page.range(of: #"const idle=\[[^\]]*\]"#, options: .regularExpression).map { String(page[$0]) })
    let rows = idleBlock.split(separator: "'").enumerated().filter { $0.offset % 2 == 1 }.map { String($0.element) }
    #expect(rows == Sprites.idle)

    // const pal={K:'#17330F',...};
    let palBlock = try #require(page.range(of: #"const pal=\{[^}]*\}"#, options: .regularExpression).map { String(page[$0]) })
    let entries = palBlock.matches(of: /([A-Za-z]):'#([0-9A-Fa-f]{6})'/)
    #expect(entries.count == 14)
    for e in entries {
        let key = Character(String(e.output.1))
        let hex = UInt32(e.output.2, radix: 16)!
        let expected = RGB(r: UInt8(hex >> 16 & 255), g: UInt8(hex >> 8 & 255), b: UInt8(hex & 255))
        #expect(Sprites.color(key) == expected, "color \(key)")
    }
    #expect(Sprites.color(".") == nil)
}
