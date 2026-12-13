import Foundation

/// Decides what the frog does. It knows nothing about screens or clocks:
/// the time, the seconds since input and the random seed are handed to it.
public struct Brain: Sendable {
    public private(set) var activity: Activity = .sitting
    /// When the current jump ends, so the app can check then. Nil except during a jump.
    public private(set) var jumpEndsAt: TimeInterval?
    /// Whether the last check counted as input: the same rule the activity meter records.
    public private(set) var lastTickHadInput = false

    private let timings: Timings
    private var random: SeededRandom
    private var meter: ActivityMeter
    private var lastTick: TimeInterval     // the last check, which the activity meter measures from
    private var lastCall: TimeInterval     // the last call of any kind, which awake time is counted from
    private var lastSign: TimeInterval?     // the owner's last sign; it never moves backward
    private var activityEnd: TimeInterval   // infinity for everything that doesn't end by itself
    private var nextBlink: TimeInterval?
    private var awakeSinceCroak = 0.0       // awake seconds counted toward the next croak
    private var croakGap: TimeInterval

    public init(now: TimeInterval, timings: Timings = .standard, seed: UInt64) {
        self.timings = timings
        random = SeededRandom(seed: seed)
        meter = ActivityMeter(window: timings.activityWindow, activeShare: timings.activeShare)
        lastTick = now
        lastCall = now
        activityEnd = now + random.uniform(in: timings.activityLength)
        croakGap = random.uniform(in: timings.croakGap)
        nextBlink = timings.blinkGap(for: .sitting).map { now + random.uniform(in: $0) }
    }

    /// Call about once a second. A late tick still gives at most one change,
    /// one blink and one croak, and the next ones are timed from now.
    public mutating func tick(now: TimeInterval, secondsSinceInput: TimeInterval) -> [BrainEvent] {
        advance(.tick, at: now, secondsSinceInput: secondsSinceInput)
    }

    // The owner's hand and the Mac waking. Each one is a sign of the owner.
    public mutating func clicked(now: TimeInterval) -> [BrainEvent] { advance(.click, at: now) }
    public mutating func dragBegan(now: TimeInterval) -> [BrainEvent] { advance(.dragBegan, at: now) }
    public mutating func dropped(now: TimeInterval) -> [BrainEvent] { advance(.drop, at: now) }
    /// The lid opened. Nothing happens during a drag.
    public mutating func macWoke(now: TimeInterval) -> [BrainEvent] {
        activity == .dragging ? [] : advance(.macWoke, at: now)
    }

    /// Seconds since the owner's last sign, as the brain counts them. Zero before it has seen any.
    public func idle(at now: TimeInterval) -> TimeInterval {
        lastSign.map { max(0, now - $0) } ?? 0
    }

    private enum Call { case tick, click, dragBegan, drop, macWoke }

    /// Every entry point comes here. The order is the priority. First a jump that is over finishes; then
    /// 1. the owner's hand, 2. the five-minute rule, 3. the routine; last, blinks and croaks.
    /// A call changes the activity once, except that the end of a jump may come with the change that follows it.
    /// A call that does nothing (a click during a jump, a drop without a drag) only notes the owner's sign
    /// and finishes a jump that is over: the next check does the rest.
    private mutating func advance(_ call: Call, at now: TimeInterval, secondsSinceInput: TimeInterval? = nil) -> [BrainEvent] {
        let sinceTick = max(0, now - lastTick)
        let sinceCall = max(0, now - lastCall)
        lastCall = now
        if call == .tick { lastTick = now }
        noteOwner(at: now, secondsSinceInput: secondsSinceInput, sinceTick: sinceTick)
        // Time in the activity that is ending still counts as awake or not. The app's clock stops while the Mac sleeps.
        if Brain.isAwake(activity) { awakeSinceCroak += sinceCall }

        var events: [BrainEvent] = []
        var changed = finishJump(at: now, &events)
        if call != .tick {
            guard apply(call, at: now, &events) else { return events }
            changed = true
        }
        if !changed { applyFiveMinuteRule(at: now, &events) }
        endRoutineActivity(at: now, &events)
        blinkAndCroak(at: now, &events)
        return events
    }

    /// Moves the owner's last sign forward. A tick says it as seconds since input; any other call is the sign itself.
    private mutating func noteOwner(at now: TimeInterval, secondsSinceInput: TimeInterval?, sinceTick: TimeInterval) {
        guard let raw = secondsSinceInput else { lastSign = max(lastSign ?? now, now); return }
        lastSign = max(lastSign ?? now - raw, now - raw)
        lastTickHadInput = raw <= sinceTick
        meter.record(hadInput: lastTickHadInput, at: now)
    }

    /// A jump that is over.
    private mutating func finishJump(at now: TimeInterval, _ events: inout [BrainEvent]) -> Bool {
        guard let end = jumpEndsAt, now >= end else { return false }
        begin(.sitting, because: .jumpEnded, at: now, &events)
        return true
    }

    /// 1. The owner's hand works in any activity but a jump or a drag already under way.
    /// Returns false for a call that does nothing.
    private mutating func apply(_ call: Call, at now: TimeInterval, _ events: inout [BrainEvent]) -> Bool {
        let underWay = activity == .jumping || activity == .dragging
        switch call {
        case .tick: return false
        case .click: guard !underWay else { return false }; begin(.jumping, because: .clicked, at: now, &events)
        case .dragBegan: guard !underWay else { return false }; begin(.dragging, because: .dragBegan, at: now, &events)
        case .drop: guard activity == .dragging else { return false }; begin(.sitting, because: .dropped, at: now, &events)
        case .macWoke:
            meter.clear()
            guard activity != .jumping else { return false }    // the jump carries on
            begin(.sitting, because: .macWoke, at: now, &events)
        }
        return true
    }

    /// 2. Five minutes without input sends the frog to sleep at once, and any input wakes it.
    private mutating func applyFiveMinuteRule(at now: TimeInterval, _ events: inout [BrainEvent]) {
        let away = idle(at: now) >= timings.awayAfter
        switch activity {
        case .sitting, .laptop, .nap: if away { begin(.awaySleep, because: .ownerAway, at: now, &events) }
        case .awaySleep: if !away { begin(.sitting, because: .ownerReturned, at: now, &events) }
        case .jumping, .dragging: break
        }
    }

    /// 3. The routine waits for the activity to finish. Only the routine activities have an end, and
    /// starting anything gives it a new one, so this can't follow another change in the same call.
    private mutating func endRoutineActivity(at now: TimeInterval, _ events: inout [BrainEvent]) {
        guard now >= activityEnd else { return }
        let next = Brain.choose(after: activity, level: meter.level(at: now), timings: timings, using: &random)
        begin(next, because: .timeUp, at: now, &events)
    }

    /// Last, so they belong to the activity the frog is in now.
    private mutating func blinkAndCroak(at now: TimeInterval, _ events: inout [BrainEvent]) {
        if let due = nextBlink, now >= due {
            events.append(.blink)
            nextBlink = timings.blinkGap(for: activity).map { now + random.uniform(in: $0) }
        }
        if Brain.canCroak(activity), awakeSinceCroak >= croakGap {
            events.append(.croak)
            awakeSinceCroak = 0
            croakGap = random.uniform(in: timings.croakGap)
        }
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

    /// Starts `new` and gives it its own end, dropping the old one.
    private mutating func begin(_ new: Activity, because reason: Reason, at now: TimeInterval, _ events: inout [BrainEvent]) {
        events.append(.changed(from: activity, to: new, reason: reason))
        activity = new
        switch new {
        case .sitting, .laptop, .nap: activityEnd = now + random.uniform(in: timings.activityLength)
        case .awaySleep, .jumping, .dragging: activityEnd = .infinity
        }
        jumpEndsAt = new == .jumping ? now + timings.jumpLength : nil
        nextBlink = timings.blinkGap(for: new).map { now + random.uniform(in: $0) }
    }

    private static func isAwake(_ a: Activity) -> Bool { a != .nap && a != .awaySleep }
    private static func canCroak(_ a: Activity) -> Bool { a == .sitting || a == .laptop }
}
