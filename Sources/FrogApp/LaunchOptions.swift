import Foundation

public struct LaunchOptions: Equatable, Sendable {
    public var speed: Double
    public var log, poseSheet, checkLog: String?

    public struct Failure: Error, CustomStringConvertible, Equatable {
        public let description: String
    }

    /// `arguments` are without the program's own name.
    public init(_ arguments: [String]) throws {
        speed = 1
        var i = 0
        func value(for name: String) throws -> String {
            i += 1
            guard i < arguments.count else { throw Failure(description: "\(name) needs a value") }
            return arguments[i]
        }
        while i < arguments.count {
            let name = arguments[i]
            switch name {
            case "--speed":
                let text = try value(for: name)
                guard let s = Double(text), s.isFinite, s > 0 else {
                    throw Failure(description: "--speed needs a number above 0, not \"\(text)\"")
                }
                speed = s
            case "--log": log = try value(for: name)
            case "--pose-sheet": poseSheet = try value(for: name)
            case "--check-log": checkLog = try value(for: name)
            default: throw Failure(description: "unknown option \"\(name)\"")
            }
            i += 1
        }
    }
}
