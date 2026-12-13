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

private func referencePage() throws -> String {
    // Tests/FrogArtTests/SpritesTests.swift -> repository root
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    return try String(contentsOf: root.appendingPathComponent("docs/superpowers/specs/reference/frog-poses.html"), encoding: .utf8)
}

/// The quoted rows inside the first capture group of `pattern`, for each group.
private func quotedGrids(_ page: String, _ pattern: String) throws -> [[String]] {
    let regex = try Regex(pattern)
    let match = try #require(page.firstMatch(of: regex), "the reference has no match for \(pattern)")
    var grids: [[String]] = []
    for i in 1..<match.output.count {
        let text = try #require(match.output[i].substring)
        let rows = text.split(separator: "'", omittingEmptySubsequences: false)
            .enumerated().filter { $0.offset % 2 == 1 }.map { String($0.element) }
        #expect(!rows.isEmpty, "no rows found in group \(i) of \(pattern)")
        grids.append(rows)
    }
    return grids
}

private func oneGrid(_ page: String, _ pattern: String) throws -> [String] {
    try #require(quotedGrids(page, pattern).first)
}

@Test func allGridsMatchTheReference() throws {
    let page = try referencePage()
    // Grids written as `const name=[ ... ];`
    #expect(try oneGrid(page, #"const idle=\[([^\]]*)\]"#) == Sprites.idle)
    #expect(try oneGrid(page, #"const sleep=\[([^\]]*)\]"#) == Sprites.sleep)
    #expect(try oneGrid(page, #"const squash=\[([^\]]*)\]"#) == Sprites.squash)
    #expect(try oneGrid(page, #"const hang=\[([^\]]*)\]"#) == Sprites.hang)
    #expect(try oneGrid(page, #"const legsA=\[([^\]]*)\]"#) == Sprites.legsA)
    #expect(try oneGrid(page, #"const legsB=\[([^\]]*)\]"#) == Sprites.legsB)
    // Grids written inline in the page's code.
    #expect(try oneGrid(page, #"const lapBody=dr\(\[([^\]]*)\]"#) == Sprites.laptop)
    #expect(try oneGrid(page, #"const heart=\(x,y\)=>dr\(\[([^\]]*)\]"#) == Sprites.heart)
    #expect(try oneGrid(page, #"g\('puff',dr\(\[([^\]]*)\]"#) == Sprites.puff)
    // Typing hands: both swap states use the same grid.
    #expect(try oneGrid(page, #"g\('a',dr\(\[([^\]]*)\],X-2,G-1\)\)"#) == Sprites.hands)
    #expect(try oneGrid(page, #"g\('b',dr\(\[([^\]]*)\],X-2,G-2\)"#) == Sprites.hands)
    // The z is written twice: once as a helper and once inside the animated copy.
    #expect(try oneGrid(page, #"const z=\(x,y\)=>dr\(\[([^\]]*)\]"#) == Sprites.z)
    #expect(try oneGrid(page, #"scale\(\.5\)">\$\{dr\(\[([^\]]*)\],0,0\)"#) == Sprites.z)
    // Eyes: left and right are the same grid.
    for (name, grid) in [("shut", Sprites.shutEye), ("glad", Sprites.happyEye), ("wide", Sprites.wideEye)] {
        let both = try quotedGrids(page, "const \(name)=H=>eyes\\(H,\\[([^\\]]*)\\],\\[([^\\]]*)\\]\\)")
        #expect(both.count == 2 && both[0] == grid && both[1] == grid, "\(name) eyes")
    }
    // The sleeping frog is drawn as its last 3 rows and its first 7.
    #expect(page.contains("sleep.slice(7)") && page.contains("sleep.slice(0,7)"))
}

@Test func everyCharacterHasAColor() {
    let grids: [String: [String]] = [
        "idle": Sprites.idle, "sleep": Sprites.sleep, "squash": Sprites.squash, "hang": Sprites.hang,
        "legsA": Sprites.legsA, "legsB": Sprites.legsB, "laptop": Sprites.laptop, "hands": Sprites.hands,
        "heart": Sprites.heart, "puff": Sprites.puff, "z": Sprites.z, "shutEye": Sprites.shutEye,
        "happyEye": Sprites.happyEye, "wideEye": Sprites.wideEye,
    ]
    for (name, rows) in grids {
        for row in rows {
            for c in row {
                #expect(c == "." || Sprites.color(c) != nil, "\(name) has \"\(c)\" with no color")
            }
        }
    }
}

@Test func colorsMatchTheReferenceBothWays() throws {
    let page = try referencePage()
    // const pal={K:'#17330F',...};
    let palBlock = try #require(page.range(of: #"const pal=\{[^}]*\}"#, options: .regularExpression).map { String(page[$0]) })
    let entries = palBlock.matches(of: /([A-Za-z]):'#([0-9A-Fa-f]{6})'/)
    #expect(entries.count == 14)
    var inReference = Set<Character>()
    for e in entries {
        let key = Character(String(e.output.1))
        inReference.insert(key)
        let hex = UInt32(e.output.2, radix: 16)!
        let expected = RGB(r: UInt8(hex >> 16 & 255), g: UInt8(hex >> 8 & 255), b: UInt8(hex & 255))
        #expect(Sprites.color(key) == expected, "color \(key)")
    }
    // The other way round: nothing is invented. Every ASCII character the
    // reference does not list is see-through.
    for code in 0..<128 {
        let c = Character(UnicodeScalar(UInt8(code)))
        if !inReference.contains(c) { #expect(Sprites.color(c) == nil, "invented color for \"\(c)\" (\(code))") }
    }
}
