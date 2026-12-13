import Foundation

/// Decides what the frog does. It knows nothing about screens or clocks:
/// the time, the seconds since input and the random seed are handed to it.
public struct Brain: Sendable {
    public private(set) var activity: Activity = .sitting

    private let timings: Timings
    private var random: SeededRandom
    private var meter: ActivityMeter
    private var lastTick: TimeInterval
    private var activityEnd: TimeInterval
    private var nextBlink: TimeInterval?
    private var awakeSinceCroak = 0.0       // awake seconds counted toward the next croak
    private var croakGap: TimeInterval

    public init(now: TimeInterval, timings: Timings = .standard, seed: UInt64) {
        self.timings = timings
        random = SeededRandom(seed: seed)
        meter = ActivityMeter(window: timings.activityWindow, activeShare: timings.activeShare)
        lastTick = now
        activityEnd = now + random.uniform(in: timings.activityLength)
        croakGap = random.uniform(in: timings.croakGap)
        nextBlink = timings.blinkGap(for: .sitting).map { now + random.uniform(in: $0) }
    }

    /// Call about once a second. A late tick still gives at most one change,
    /// one blink and one croak, and the next ones are timed from now.
    public mutating func tick(now: TimeInterval, secondsSinceInput: TimeInterval) -> [BrainEvent] {
        let elapsed = max(0, now - lastTick)
        lastTick = now
        meter.record(hadInput: secondsSinceInput <= elapsed, at: now)

        var events: [BrainEvent] = []
        // Time spent in the activity that is ending still counts as awake or not.
        if Brain.isAwake(activity) { awakeSinceCroak += elapsed }

        if now >= activityEnd {
            let next = Brain.choose(after: activity, level: meter.level(at: now), timings: timings, using: &random)
            events.append(.changed(from: activity, to: next, reason: .timeUp))
            start(next, at: now)
        }
        if let due = nextBlink, now >= due {
            events.append(.blink)
            nextBlink = timings.blinkGap(for: activity).map { now + random.uniform(in: $0) }
        }
        if Brain.canCroak(activity), awakeSinceCroak >= croakGap {
            events.append(.croak)
            awakeSinceCroak = 0
            croakGap = random.uniform(in: timings.croakGap)
        }
        return events
    }

    /// Picks the next routine activity from sitting, laptop and nap, never `after`, by the weights.
    public static func choose(after: Activity, level: OwnerLevel, timings: Timings,
                              using random: inout SeededRandom) -> Activity {
        let offered = [Activity.sitting, .laptop, .nap].filter { $0 != after }
        let total = offered.reduce(0.0) { $0 + timings.weight($1, level) }
        guard total > 0 else { return offered[0] }
        var point = random.unit() * total
        for a in offered {
            point -= timings.weight(a, level)
            if point < 0 { return a }
        }
        return offered[offered.count - 1]
    }

    private mutating func start(_ new: Activity, at now: TimeInterval) {
        activity = new
        activityEnd = now + random.uniform(in: timings.activityLength)
        nextBlink = timings.blinkGap(for: new).map { now + random.uniform(in: $0) }
    }

    private static func isAwake(_ a: Activity) -> Bool { a != .nap && a != .awaySleep }
    private static func canCroak(_ a: Activity) -> Bool { a == .sitting || a == .laptop }
}
