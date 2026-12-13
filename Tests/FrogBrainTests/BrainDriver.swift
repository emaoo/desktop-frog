import Foundation
import FrogBrain

/// What the app reports as "seconds since input" before the owner has done anything.
let noInputYet: TimeInterval = 1e9

/// One activity change, as the driver saw it.
struct Change: Equatable {
    var time: TimeInterval
    var from: Activity
    var to: Activity
    var reason: Reason
}

/// Advances a `Brain` tick by tick with a made-up clock and a made-up owner.
///
/// Two ways to describe the owner. `input: true` puts one input `inputAge`
/// seconds (default half a second) before the tick, so the brain's "no more
/// than the time since the last tick" rule counts it once. Or pass the exact
/// `idle` seconds the app would report, such as 299 or 300, with `step(idle:)`.
struct BrainDriver {
    var brain: Brain
    var now: TimeInterval
    /// Seconds between ticks.
    let tick: TimeInterval
    /// How long before a tick an `input: true` input happened.
    var inputAge = 0.5
    private var lastInput: TimeInterval?
    private(set) var tickCount = 0

    init(seed: UInt64, timings: Timings = .standard, start: TimeInterval = 0, tick: TimeInterval = 1) {
        brain = Brain(now: start, timings: timings, seed: seed)
        now = start
        self.tick = tick
    }

    /// One tick. `input` says whether the owner did something just before it.
    @discardableResult
    mutating func step(input: Bool) -> [BrainEvent] {
        if input { lastInput = now + tick - inputAge }
        return step(idle: lastInput.map { now + tick - $0 } ?? noInputYet)
    }

    /// One tick, reporting exactly `idle` seconds since the last input.
    @discardableResult
    mutating func step(idle: TimeInterval) -> [BrainEvent] {
        now += tick
        tickCount += 1
        return brain.tick(now: now, secondsSinceInput: idle)
    }

    /// A call such as `clicked` made at the next tick time. It counts as input
    /// unless `isInput` is false (the Mac waking is not the owner's doing).
    @discardableResult
    mutating func hand(isInput: Bool = true, _ call: (inout Brain, TimeInterval) -> [BrainEvent]) -> [BrainEvent] {
        now += tick
        if isInput { lastInput = now }
        return call(&brain, now)
    }

    /// Runs `ticks` ticks. `input` gets the tick number (1 for the first);
    /// `observe` gets the time, the activity before the tick, and the tick's events.
    mutating func run(ticks: Int, input: (Int) -> Bool = { _ in false },
                      observe: (TimeInterval, Activity, [BrainEvent]) -> Void = { _, _, _ in }) {
        for _ in 0..<ticks {
            let before = brain.activity
            let events = step(input: input(tickCount + 1))
            observe(now, before, events)
        }
    }

    /// Runs until the activity changes and returns the whole change, reason included.
    mutating func runToFirstChange(input: (Int) -> Bool = { _ in false }, limit: Int = 2000) -> Change? {
        for _ in 0..<limit {
            let events = step(input: input(tickCount + 1))
            if let change = Self.change(in: events, at: now) { return change }
        }
        return nil
    }

    /// Same, with the exact idle seconds for each tick number.
    mutating func runToFirstChange(idle: (Int) -> TimeInterval, limit: Int = 2000) -> Change? {
        for _ in 0..<limit {
            let events = step(idle: idle(tickCount + 1))
            if let change = Self.change(in: events, at: now) { return change }
        }
        return nil
    }

    private static func change(in events: [BrainEvent], at time: TimeInterval) -> Change? {
        for case .changed(let from, let to, let reason) in events {
            return Change(time: time, from: from, to: to, reason: reason)
        }
        return nil
    }
}

/// Timings the five-minute rule can never reach: no idle time, not even `noInputYet`, is that long.
func routineOnly(_ base: Timings = .standard) -> Timings {
    var t = base
    t.awayAfter = .infinity
    return t
}
