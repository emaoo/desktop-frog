import Foundation
import FrogBrain

/// Advances a `Brain` one second at a time with a made-up clock and a made-up
/// owner. Input at tick `k` happens half a second before that tick, so the
/// brain's "no more than the time since the last tick" rule counts it once.
struct BrainDriver {
    var brain: Brain
    var now: TimeInterval
    private var lastInput: TimeInterval?
    private(set) var tickCount = 0

    init(seed: UInt64, timings: Timings = .standard, start: TimeInterval = 0) {
        brain = Brain(now: start, timings: timings, seed: seed)
        now = start
    }

    /// One tick, one second after the last. `input` says whether the owner did something.
    @discardableResult
    mutating func step(input: Bool) -> [BrainEvent] {
        now += 1
        tickCount += 1
        if input { lastInput = now - 0.5 }
        return brain.tick(now: now, secondsSinceInput: lastInput.map { now - $0 } ?? 1e9)
    }

    /// Runs `seconds` ticks. `input` gets the tick number (1 for the first);
    /// `observe` gets the time, the activity before the tick, and the tick's events.
    mutating func run(seconds: Int, input: (Int) -> Bool = { _ in false },
                      observe: (TimeInterval, Activity, [BrainEvent]) -> Void = { _, _, _ in }) {
        for _ in 0..<seconds {
            let before = brain.activity
            let events = step(input: input(tickCount + 1))
            observe(now, before, events)
        }
    }

    /// Runs until the activity changes; returns the change time and the new activity.
    mutating func runToFirstChange(input: (Int) -> Bool = { _ in false }, limit: Int = 2000) -> (time: TimeInterval, to: Activity)? {
        for _ in 0..<limit {
            let events = step(input: input(tickCount + 1))
            for case .changed(_, let to, _) in events { return (now, to) }
        }
        return nil
    }
}

/// Timings that can never trigger the five-minute rule, which comes later.
func routineOnly(_ base: Timings = .standard) -> Timings {
    var t = base
    t.awayAfter = 1_000_000_000
    return t
}
