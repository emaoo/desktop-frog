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
        let seconds = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
        return seconds.isNaN ? 0 : max(0, seconds)      // a reading that makes no sense counts as "just now"
    }
}
