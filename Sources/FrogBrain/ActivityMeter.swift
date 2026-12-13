import Foundation

/// Remembers which recent seconds had input from the owner.
/// Running counts keep each call cheap however long the window is.
public struct ActivityMeter: Sendable {
    private let window: TimeInterval
    private let activeShare: Double
    private var times: [TimeInterval] = []
    private var hadInput: [Bool] = []
    private var head = 0            // records before this are forgotten
    private var inputCount = 0      // records from `head` on that had input

    public init(window: TimeInterval, activeShare: Double) {
        self.window = window
        self.activeShare = activeShare
    }

    /// Adds a record, and forgets those that are now `window` seconds old or older.
    public mutating func record(hadInput input: Bool, at time: TimeInterval) {
        times.append(time)
        hadInput.append(input)
        if input { inputCount += 1 }
        while head < times.count, time - times[head] >= window {
            if hadInput[head] { inputCount -= 1 }
            head += 1
        }
        // Drop the forgotten records now and then so the arrays stay small.
        if head >= 1024, head * 2 >= times.count {
            times.removeFirst(head)
            hadInput.removeFirst(head)
            head = 0
        }
    }

    /// Compares seconds with input to all seconds recorded in the window ending at `time`.
    /// No records means `.between`; records but no input means `.quiet`.
    public func level(at time: TimeInterval) -> OwnerLevel {
        var first = head, inputs = inputCount
        // Records that have aged out since the last one was added.
        while first < times.count, time - times[first] >= window {
            if hadInput[first] { inputs -= 1 }
            first += 1
        }
        let total = times.count - first
        if total == 0 { return .between }
        if inputs == 0 { return .quiet }
        return Double(inputs) >= activeShare * Double(total) ? .active : .between
    }

    public mutating func clear() {
        times.removeAll(keepingCapacity: true)
        hadInput.removeAll(keepingCapacity: true)
        head = 0
        inputCount = 0
    }
}
