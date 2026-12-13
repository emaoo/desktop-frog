/// Artwork copied from docs/superpowers/specs/reference/frog-poses.html.
public struct RGB: Equatable, Sendable {
    public let r, g, b: UInt8
    public init(r: UInt8, g: UInt8, b: UInt8) { self.r = r; self.g = g; self.b = b }
}

public enum Sprites {
    /// The sitting frog: 20 columns by 14 rows. `.` is see-through.
    public static let idle: [String] = [
        "..DDD...DDDD.......",
        ".DgggDDDggggD......",
        ".DbbggmmgbbggDD....",
        ".DbbgggggbbgggmD...",
        "KggggggggggggggmD..",
        "KgggbbbggggggggmDK.",
        "KppggggggppggggmKgD.",
        "KggggggggggggmmKgggD",
        ".KyyyyyyygggmmDggmmD",
        ".KyyyyyyyggmmKmgmmmD",
        "..KyyyyyYmmmmKmmmmmD",
        ".KDgDyyDgDmmmKKmmmD.",
        ".KgDgmmgDgDmDgggmD..",
        ".KKKKKKKKKKKKKKKK...",
    ]

    /// The color for a sprite character, or nil for see-through.
    public static func color(_ c: Character) -> RGB? {
        switch c {
        case "K": RGB(r: 0x17, g: 0x33, b: 0x0F)
        case "D": RGB(r: 0x2C, g: 0x5F, b: 0x20)
        case "g": RGB(r: 0x8B, g: 0xDF, b: 0x7B)
        case "m": RGB(r: 0x66, g: 0xB5, b: 0x58)
        case "y": RGB(r: 0xD3, g: 0xF3, b: 0xB5)
        case "Y": RGB(r: 0xB9, g: 0xE3, b: 0x9A)
        case "b": RGB(r: 0x0B, g: 0x12, b: 0x09)
        case "p": RGB(r: 0xF2, g: 0x9C, b: 0x8C)
        case "w": RGB(r: 0xFF, g: 0xFF, b: 0xFF)
        case "s": RGB(r: 0x8E, g: 0x99, b: 0xAB)
        case "t": RGB(r: 0x5B, g: 0x65, b: 0x77)
        case "n": RGB(r: 0xDF, g: 0xF3, b: 0xFF)
        case "r": RGB(r: 0xE0, g: 0x52, b: 0x4D)
        case "z": RGB(r: 0x3E, g: 0x6B, b: 0x4C)
        default: nil
        }
    }
}
