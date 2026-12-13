import CoreGraphics
import Foundation

/// How long ago the owner last used the keyboard or mouse. Only that number: never which key,
/// which app or where the pointer is, so macOS asks for no permission.
@MainActor public protocol InputReading {
    func secondsSinceInput() -> TimeInterval
}

/// The real thing, from the window server's own counter.
@MainActor public final class SystemInputReader: InputReading {
    public init() {}

    public func secondsSinceInput() -> TimeInterval {
        // kCGAnyInputEventType, which Swift has no name for.
        let anyInput = CGEventType(rawValue: ~0)!
        // Handed on as it is: the routine cleans up any reading that makes no sense, in one place.
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }
}
