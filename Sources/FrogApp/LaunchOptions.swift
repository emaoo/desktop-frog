import Foundation
import FrogArt

public struct LaunchOptions: Equatable, Sendable {
    public var speed: Double
    /// Whether `--speed` was written at all, even as 1.
    public var speedGiven = false
    public var log, poseSheet, checkLog: String?
    public var showPose: Pose?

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
            // Another option's name is a forgotten value, not a value.
            guard !arguments[i].hasPrefix("--") else {
                throw Failure(description: "\(name) needs a value, not the option \"\(arguments[i])\"")
            }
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
                speedGiven = true
            case "--log": log = try value(for: name)
            case "--pose-sheet": poseSheet = try value(for: name)
            case "--check-log": checkLog = try value(for: name)
            case "--show-pose":
                let text = try value(for: name)
                guard let pose = Pose.allCases.first(where: { "\($0)" == text }) else {
                    throw Failure(description: "--show-pose needs one of "
                                  + "\(Pose.allCases.map { "\($0)" }.joined(separator: ", ")), not \"\(text)\"")
                }
                showPose = pose
            default: throw Failure(description: "unknown option \"\(name)\"")
            }
            i += 1
        }
    }
}
