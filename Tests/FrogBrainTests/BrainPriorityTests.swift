import Testing
import Foundation
import FrogBrain

// Idle times below come from the clock: idle grows by exactly the time that passes unless there was input.
// "Laptop, 10 s in, idle 299" therefore means the last input came 289 s before the laptop began.

/// Just the activity changes of a tick.
func activityChanges(_ events: [BrainEvent]) -> [BrainEvent] {
    events.filter { if case .changed = $0 { true } else { false } }
}

func change(_ from: Activity, _ to: Activity, _ reason: Reason) -> BrainEvent {
    .changed(from: from, to: to, reason: reason)
}

/// A driver for the first routine activity of `seed`, stopped one tick before it ends, with the owner's
/// last input exactly `idleAtEnd` ticks before that end. Earlier input comes every 100 s, so the owner
/// is never away before then. Nothing here depends on how the brain decides anything.
func driverBeforeEnd(seed: UInt64, idleAtEnd: Int) -> BrainDriver? {
    var probe = BrainDriver(seed: seed, timings: routineOnly())
    guard probe.runToFirstChange() != nil else { return nil }
    let end = probe.tickCount
    let lastInput = end - idleAtEnd
    guard lastInput >= 1 else { return nil }
    var d = BrainDriver(seed: seed)
    d.inputAge = 0
    for j in 1..<end {
        let events = d.step(input: j == lastInput || (j < lastInput && j % 100 == 1))
        guard activityChanges(events).isEmpty else { Issue.record("changed early, seed \(seed)"); return nil }
    }
    return d
}

/// A driver at the very tick the routine starts `target`, with the owner's last input `idleThen` s earlier.
/// An owner who has been quiet for that long makes a nap likely, so a few seeds are tried.
func driverIn(_ target: Activity, idleThen: Int) -> BrainDriver? {
    for seed in 0..<UInt64(600) {
        guard var d = driverBeforeEnd(seed: seed, idleAtEnd: idleThen) else { continue }
        if case .changed(_, let to, _)? = activityChanges(d.step(input: false)).first, to == target { return d }
    }
    return nil
}

/// A driver in `target` (reached with an owner who is always active), one tick before that activity's time is up.
func driverJustBeforeEnd(of target: Activity) -> BrainDriver? {
    for seed in 0..<UInt64(200) {
        var d = BrainDriver(seed: seed, timings: routineOnly())
        // Go through activities until `target` begins.
        var guardCount = 0
        while d.brain.activity != target, guardCount < 6 { _ = d.runToFirstChange(input: { _ in true }); guardCount += 1 }
        guard d.brain.activity == target else { continue }
        var probe = d
        guard probe.runToFirstChange(input: { _ in true }) != nil else { continue }
        for _ in 1..<(probe.tickCount - d.tickCount) { d.step(input: true) }
        return d
    }
    return nil
}

/// The brain at its start with the owner away: the first tick reports no input ever.
func awayDriver(seed: UInt64) -> BrainDriver {
    var d = BrainDriver(seed: seed)
    #expect(activityChanges(d.step(idle: noInputYet)) == [change(.sitting, .awaySleep, .ownerAway)])
    return d
}

@Suite struct BrainPriorityTests {

    // MARK: five-minute rule

    @Test func awayInterruptsAtOnce() throws {
        // Sitting, 10 s in: idle 289 at the start, 299 now, 300 a second later.
        var sitting = BrainDriver(seed: 3)
        for j in 1...10 { #expect(activityChanges(sitting.step(idle: 289 + Double(j))).isEmpty) }
        #expect(sitting.brain.activity == .sitting)
        #expect(activityChanges(sitting.step(idle: 300)) == [change(.sitting, .awaySleep, .ownerAway)])

        var laptop = try #require(driverIn(.laptop, idleThen: 289))
        for _ in 1...10 { #expect(activityChanges(laptop.step(input: false)).isEmpty) }
        #expect(laptop.brain.activity == .laptop)
        #expect(activityChanges(laptop.step(input: false)) == [change(.laptop, .awaySleep, .ownerAway)])
    }

    @Test func awayBeatsTheRoutine() throws {
        // The first activity would end on the very tick idle reaches 300.
        var tried = 0
        for seed in 0..<UInt64(30) {
            guard var d = driverBeforeEnd(seed: seed, idleAtEnd: 300) else { continue }
            tried += 1
            #expect(activityChanges(d.step(input: false)) == [change(.sitting, .awaySleep, .ownerAway)], "seed \(seed)")
        }
        #expect(tried == 30)
    }

    @Test func inputDoesNotWakeANap() throws {
        var d = try #require(driverIn(.nap, idleThen: 289))
        d.inputAge = 0.5
        let start = d.now
        let ended = d.runToFirstChange(input: { _ in true })
        let end = try #require(ended)
        #expect(end.from == .nap && end.reason == .timeUp)
        #expect(end.to == .sitting || end.to == .laptop)
        #expect((300...601).contains(end.time - start))
    }

    @Test func napBecomesAwaySleep() throws {
        var d = try #require(driverIn(.nap, idleThen: 289))
        for _ in 1...10 { #expect(activityChanges(d.step(input: false)).isEmpty) }
        #expect(activityChanges(d.step(input: false)) == [change(.nap, .awaySleep, .ownerAway)])
    }

    @Test func awaySleepHasNoTimeLimit() {
        var d = awayDriver(seed: 5)
        for _ in 0..<(12 * 3600) {
            #expect(d.step(idle: noInputYet).isEmpty)       // no change, blink or croak
        }
        #expect(d.brain.activity == .awaySleep)
    }

    @Test func convertedNapWakesOnReturn() throws {
        var d = try #require(driverIn(.nap, idleThen: 289))
        let start = d.now
        for _ in 1...10 { d.step(input: false) }
        #expect(activityChanges(d.step(input: false)) == [change(.nap, .awaySleep, .ownerAway)])
        #expect(d.now - start < 15)                         // most of the nap was left
        #expect(activityChanges(d.step(input: true)) == [change(.awaySleep, .sitting, .ownerReturned)])
        #expect(d.brain.activity == .sitting)
    }

    @Test func returningNeverJumps() {
        for seed in 0..<UInt64(1000) {
            var d = awayDriver(seed: seed)
            for _ in 1...5 { d.step(idle: noInputYet) }
            #expect(activityChanges(d.step(input: true)) == [change(.awaySleep, .sitting, .ownerReturned)], "seed \(seed)")
            d.run(ticks: 700, input: { _ in true }, observe: { _, _, events in
                for case .changed(_, let to, _) in events { #expect(to != .jumping) }
            })
        }
    }

    @Test func returnStartsAFullSittingPeriod() throws {
        var shortest = Double.infinity, longest = 0.0
        for seed in 0..<UInt64(1000) {
            var d = awayDriver(seed: seed)
            for _ in 1...5 { d.step(idle: noInputYet) }
            d.step(input: true)
            let returned = d.now
            let ended = d.runToFirstChange(input: { _ in true })
            let end = try #require(ended)
            #expect(end.from == .sitting && end.reason == .timeUp)
            shortest = min(shortest, end.time - returned)
            longest = max(longest, end.time - returned)
        }
        #expect(shortest >= 300 && longest <= 600)
        #expect(shortest < 310 && longest > 590)            // the whole range gets used
    }

    @Test func lateTickInAwaySleepAfterInputStillReturns() {
        var d = awayDriver(seed: 8)
        d.step(idle: noInputYet)
        let events = d.brain.tick(now: d.now + 10, secondsSinceInput: 3)      // ten seconds late
        #expect(activityChanges(events) == [change(.awaySleep, .sitting, .ownerReturned)])
    }

    @Test func openingWithNobodyThere() {
        var b = Brain(now: 1000, seed: 1)
        #expect(activityChanges(b.tick(now: 1001, secondsSinceInput: 5000)) == [change(.sitting, .awaySleep, .ownerAway)])
        #expect(b.idle(at: 1001) == 5000)
        var c = Brain(now: 1000, seed: 1)
        #expect(activityChanges(c.tick(now: 1001, secondsSinceInput: 100)).isEmpty)
    }

    @Test func idleIsTimeSinceTheOwnersLastSignAndNeverShrinks() {
        var b = Brain(now: 0, seed: 1)
        #expect(b.idle(at: 7) == 0)                         // nothing seen yet
        _ = b.tick(now: 10, secondsSinceInput: 4)           // last sign at 6
        #expect(b.idle(at: 10) == 4 && b.idle(at: 16) == 10)
        _ = b.tick(now: 11, secondsSinceInput: 50)          // an older sign changes nothing
        #expect(b.idle(at: 11) == 5)
        _ = b.clicked(now: 20)
        #expect(b.idle(at: 25) == 5)
        _ = b.macWoke(now: 40)
        #expect(b.idle(at: 41) == 1)
        _ = b.tick(now: 50, secondsSinceInput: 100)
        #expect(b.idle(at: 50) == 10)
    }

    // MARK: the owner's hand

    @Test func clickWakesANap() throws {
        var d = try #require(driverIn(.nap, idleThen: 289))
        for _ in 1...5 { d.step(input: false) }
        let events = d.hand { $0.clicked(now: $1) }
        let c = d.now
        #expect(activityChanges(events) == [change(.nap, .jumping, .clicked)])
        #expect(d.brain.activity == .jumping)
        let end = try #require(d.brain.jumpEndsAt)
        #expect(abs(end - (c + 3.2)) < 1e-9)
        #expect(activityChanges(d.brain.tick(now: end - 0.01, secondsSinceInput: 3)).isEmpty)
        #expect(activityChanges(d.brain.tick(now: end, secondsSinceInput: 3.2)) == [change(.jumping, .sitting, .jumpEnded)])
        #expect(d.brain.jumpEndsAt == nil)
        #expect(d.brain.activity == .sitting)
    }

    @Test func clickDuringJumpIsIgnored() throws {
        var d = BrainDriver(seed: 4)
        for _ in 1...3 { d.step(input: true) }
        let first = d.hand { $0.clicked(now: $1) }
        let c = d.now
        let end = try #require(d.brain.jumpEndsAt)
        let second = d.hand { $0.clicked(now: $1) }
        #expect(activityChanges(first) == [change(.sitting, .jumping, .clicked)])
        #expect(activityChanges(second).isEmpty)
        #expect(d.brain.jumpEndsAt == end && abs(end - (c + 3.2)) < 1e-9)
        let done = d.brain.tick(now: end, secondsSinceInput: 1)
        #expect(activityChanges(done) == [change(.jumping, .sitting, .jumpEnded)])
    }

    @Test func callsThatDoNothing() {
        var d = BrainDriver(seed: 6)
        d.step(input: true)
        #expect(activityChanges(d.hand { $0.dropped(now: $1) }).isEmpty)          // no drag to end
        #expect(d.brain.activity == .sitting)
        d.hand { $0.clicked(now: $1) }
        #expect(activityChanges(d.hand { $0.dragBegan(now: $1) }).isEmpty)        // a jump is under way
        #expect(activityChanges(d.hand { $0.dropped(now: $1) }).isEmpty)
        #expect(d.brain.activity == .jumping)

        var e = BrainDriver(seed: 6)
        e.hand { $0.dragBegan(now: $1) }
        #expect(e.brain.activity == .dragging)
        #expect(activityChanges(e.hand { $0.clicked(now: $1) }).isEmpty)          // a drag is under way
        #expect(activityChanges(e.hand { $0.dragBegan(now: $1) }).isEmpty)
        #expect(e.brain.activity == .dragging && e.brain.jumpEndsAt == nil)
    }

    @Test func clickOrDragWorksDuringAwaySleep() {
        // The hand is applied before the five-minute rule, so a click is one change and not first a return.
        for seed in 0..<UInt64(20) {
            var a = awayDriver(seed: seed)
            for _ in 1...10 { a.step(idle: noInputYet) }
            #expect(activityChanges(a.hand { $0.clicked(now: $1) }) == [change(.awaySleep, .jumping, .clicked)])
            var b = awayDriver(seed: seed)
            #expect(activityChanges(b.hand { $0.dragBegan(now: $1) }) == [change(.awaySleep, .dragging, .dragBegan)])
        }
    }

    @Test func clickOrDragAfterTheJumpIsOverReturnsBothChanges() throws {
        for drag in [false, true] {
            var d = BrainDriver(seed: 9)
            d.step(input: true)
            d.hand { $0.clicked(now: $1) }
            d.now += 9                                     // the jump is long over, and no tick came between
            let events = drag ? d.hand { $0.dragBegan(now: $1) } : d.hand { $0.clicked(now: $1) }
            let second = drag ? change(.sitting, .dragging, .dragBegan) : change(.sitting, .jumping, .clicked)
            #expect(activityChanges(events) == [change(.jumping, .sitting, .jumpEnded), second])
        }
    }

    @Test func nothingInterruptsADrag() {
        // 700 s is past the longest routine activity, so a drag given a routine end would be cut short.
        for seed in 0..<UInt64(40) {
            var d = BrainDriver(seed: seed)
            d.step(input: true)
            d.hand { $0.dragBegan(now: $1) }
            // Worst case for the frog: the system says nobody has touched anything for a long time.
            for j in 1...700 { #expect(activityChanges(d.step(idle: 400 + Double(j))).isEmpty, "seed \(seed)") }
            #expect(d.brain.activity == .dragging)
            #expect(activityChanges(d.hand { $0.dropped(now: $1) }) == [change(.dragging, .sitting, .dropped)])
            let dropped = d.now
            // Away sleep can begin only 300 s after the drop.
            for j in 1...299 { #expect(activityChanges(d.step(idle: 1000 + Double(j))).isEmpty) }
            #expect(activityChanges(d.step(idle: 1300)) == [change(.sitting, .awaySleep, .ownerAway)])
            #expect(d.now - dropped == 300)
        }
    }

    @Test func nothingInterruptsAJump() throws {
        // A click lands one tick before the routine's end; the jump must not inherit that end.
        for target in [Activity.sitting, .laptop, .nap] {
            for _ in 0..<1 {
                guard var d = driverJustBeforeEnd(of: target) else { Issue.record("no \(target)"); continue }
                #expect(activityChanges(d.hand { $0.clicked(now: $1) }) == [change(target, .jumping, .clicked)])
                let end = try #require(d.brain.jumpEndsAt, "no jump end after a click in \(target)")
                for _ in 1...3 { #expect(activityChanges(d.step(input: true)).isEmpty) }
                #expect(activityChanges(d.brain.tick(now: end, secondsSinceInput: 1)) == [change(.jumping, .sitting, .jumpEnded)])
            }
        }
    }

    @Test func aStrayDropChangesNothing() {
        // The owner began a drag during a jump (ignored) and lets go later. The drop is ignored too:
        // it may not end a nap, a laptop or an away sleep, nor let a due routine change or a blink in.
        for target in [Activity.sitting, .laptop, .nap] {
            guard var d = driverJustBeforeEnd(of: target) else { Issue.record("no \(target)"); continue }
            #expect(d.hand { $0.dropped(now: $1) }.isEmpty, "details: \(target)")        // time is up on this call
            #expect(d.brain.activity == target)
            #expect(activityChanges(d.step(input: true)).first.map { if case .changed(let f, _, .timeUp) = $0 { f == target } else { false } } == true)
        }
        var away = awayDriver(seed: 4)
        for _ in 1...5 { away.step(idle: noInputYet) }
        #expect(away.hand { $0.dropped(now: $1) }.isEmpty)
        #expect(away.brain.activity == .awaySleep)
        // The next check does the rest: the drop was a sign of the owner.
        #expect(activityChanges(away.step(idle: noInputYet)) == [change(.awaySleep, .sitting, .ownerReturned)])
    }

    @Test func ignoredCallsMakeNoBlinkOrCroak() {
        var t = routineOnly()
        t.sittingBlinkGap = 5...5
        t.croakGap = 5...5
        var d = BrainDriver(seed: 1, timings: t)
        for _ in 1...4 { #expect(d.step(input: true).isEmpty) }
        #expect(d.hand { $0.dropped(now: $1) }.isEmpty)       // a blink and a croak are due, but the call does nothing
        #expect(d.step(input: true) == [.blink, .croak])
    }

    @Test func inputBetweenChecksStillCountsAsInput() {
        // Every check reports input exactly one check ago (so the owner is active), and a stray call lands
        // just before each check. The meter measures from the last check, not from that call.
        var laptops = 0
        let seeds = 300
        for seed in 0..<UInt64(seeds) {
            var b = Brain(now: 0, timings: routineOnly(), seed: seed)
            var t = 0.0
            search: while t < 1000 {
                t += 1
                _ = b.dropped(now: t - 0.1)
                for case .changed(_, let to, _) in b.tick(now: t, secondsSinceInput: 1) {
                    if to == .laptop { laptops += 1 }
                    break search
                }
            }
        }
        #expect(Double(laptops) / Double(seeds) > 0.65)
    }

    @Test func dropStartsSitting() throws {
        var d = BrainDriver(seed: 12)
        d.hand { $0.dragBegan(now: $1) }
        for _ in 1...20 { d.step(input: true) }
        #expect(activityChanges(d.hand { $0.dropped(now: $1) }) == [change(.dragging, .sitting, .dropped)])
        let dropped = d.now
        let ended = d.runToFirstChange(input: { _ in true })
        let end = try #require(ended)       // a full sitting period
        #expect(end.from == .sitting && (300...600).contains(end.time - dropped))
    }

    @Test func croakWaitsForAJump() throws {
        var t = routineOnly()
        t.croakGap = 100...100
        t.activityLength = 5000...5000
        t.sittingBlinkGap = 5000...5000
        var d = BrainDriver(seed: 1, timings: t)
        for _ in 1...98 { #expect(!d.step(input: true).contains(.croak)) }
        d.hand { $0.clicked(now: $1) }                      // at 99 s of awake time
        let end = try #require(d.brain.jumpEndsAt)
        for _ in 1...2 { #expect(d.step(input: true).isEmpty) }                  // 100 s is up, still jumping
        let events = d.brain.tick(now: end, secondsSinceInput: 1)
        #expect(events == [change(.jumping, .sitting, .jumpEnded), .croak])

        // The same for a drag.
        var e = BrainDriver(seed: 1, timings: t)
        for _ in 1...98 { e.step(input: true) }
        e.hand { $0.dragBegan(now: $1) }
        for _ in 1...50 { #expect(e.step(input: true).isEmpty) }
        #expect(e.hand { $0.dropped(now: $1) } == [change(.dragging, .sitting, .dropped), .croak])
    }

    @Test func sleepDoesNotCountTowardACroak() {
        var t = Timings()
        t.croakGap = 400...400
        t.activityLength = 5000...5000
        var d = BrainDriver(seed: 1, timings: t)
        d.inputAge = 0
        d.step(input: true)
        for _ in 2...300 { #expect(!d.step(input: false).contains(.croak)) }    // 300 s awake
        #expect(activityChanges(d.step(input: false)) == [change(.sitting, .awaySleep, .ownerAway)])
        for _ in 1...1000 { d.step(input: false) }
        #expect(activityChanges(d.step(input: true)) == [change(.awaySleep, .sitting, .ownerReturned)])
        // 301 awake seconds so far; the croak is due 99 awake seconds after the return.
        for _ in 1...98 { #expect(!d.step(input: true).contains(.croak)) }
        #expect(d.step(input: true).contains(.croak))
    }

    // MARK: order of the steps

    @Test func changeComesBeforeBlinkAndCroak() {
        // A blink and a croak fall due on the tick the sitting ends. The change happens first, so a
        // nap has neither, and a laptop has a fresh blink gap and croaks after the change.
        var t = routineOnly()
        t.activityLength = 100...100
        t.croakGap = 100...100
        t.sittingBlinkGap = 100...100
        var napped = 0, laptopped = 0
        for seed in 0..<UInt64(120) {
            var d = BrainDriver(seed: seed, timings: t)
            var last: [BrainEvent] = []
            for _ in 1...100 { last = d.step(input: false) }
            switch d.brain.activity {
            case .nap: napped += 1; #expect(last == [change(.sitting, .nap, .timeUp)])
            case .laptop: laptopped += 1; #expect(last == [change(.sitting, .laptop, .timeUp), .croak])
            default: Issue.record("unexpected \(d.brain.activity)")
            }
        }
        #expect(napped > 5 && laptopped > 5)
    }

    // MARK: the Mac waking

    /// The Mac wakes while the frog is `was`; hours of sleep make the system report 30,000 s of idle.
    private func wakeAndCheck(_ d: inout BrainDriver, was: Activity) {
        #expect(d.brain.activity == was)
        let events = d.hand(isInput: false) { $0.macWoke(now: $1) }
        #expect(activityChanges(events) == [change(was, .sitting, .macWoke)])
        for k in 1...299 { #expect(activityChanges(d.step(idle: 30_000 + Double(k))).isEmpty) }
        #expect(activityChanges(d.step(idle: 30_300)) == [change(.sitting, .awaySleep, .ownerAway)])
    }

    @Test func macWakeSits() throws {
        var nap = try #require(driverIn(.nap, idleThen: 289))
        for _ in 1...5 { nap.step(input: false) }
        wakeAndCheck(&nap, was: .nap)
        var laptop = try #require(driverIn(.laptop, idleThen: 289))
        for _ in 1...5 { laptop.step(input: false) }
        wakeAndCheck(&laptop, was: .laptop)
        var away = awayDriver(seed: 3)
        for _ in 1...5 { away.step(idle: 30_000) }
        wakeAndCheck(&away, was: .awaySleep)
    }

    @Test func macWakeWhileSittingStartsANewSittingPeriod() throws {
        var checked = 0
        for seed in 0..<UInt64(40) {
            var probe = BrainDriver(seed: seed, timings: routineOnly())
            guard let first = probe.runToFirstChange(), first.time < 420 else { continue }
            checked += 1
            var d = BrainDriver(seed: seed)
            d.inputAge = 0
            for _ in 1..<300 { d.step(input: true) }
            #expect(activityChanges(d.hand(isInput: false) { $0.macWoke(now: $1) }) == [change(.sitting, .sitting, .macWoke)])
            let woke = d.now
            let ended = d.runToFirstChange(input: { _ in true })
            let end = try #require(ended)
            #expect(end.time - woke >= 300 && end.time - woke <= 600)
        }
        #expect(checked > 5)
    }

    @Test func macWakeDuringAJumpLetsItFinish() throws {
        var d = BrainDriver(seed: 7)
        d.step(input: true)
        d.hand { $0.clicked(now: $1) }
        let end = try #require(d.brain.jumpEndsAt)
        let click = d.now
        #expect(activityChanges(d.hand(isInput: false) { $0.macWoke(now: $1) }).isEmpty)
        #expect(d.brain.activity == .jumping && d.brain.jumpEndsAt == end)
        #expect(activityChanges(d.brain.tick(now: end, secondsSinceInput: 30_000)) == [change(.jumping, .sitting, .jumpEnded)])
        // The wake counts as a sign of the owner: idle runs from it, not from the click.
        let woke = click + 1
        #expect(d.brain.idle(at: woke + 299) == 299)
        #expect(activityChanges(d.brain.tick(now: woke + 299, secondsSinceInput: 30_000)).isEmpty)
        #expect(activityChanges(d.brain.tick(now: woke + 300, secondsSinceInput: 30_000)) == [change(.sitting, .awaySleep, .ownerAway)])
    }

    @Test func macWakeDuringADragDoesNothing() {
        var d = BrainDriver(seed: 7)
        d.step(input: true)
        d.hand { $0.dragBegan(now: $1) }
        #expect(d.hand(isInput: false) { $0.macWoke(now: $1) }.isEmpty)
        #expect(d.brain.activity == .dragging)
    }

    @Test func macWakeClearsTheActivityMeter() {
        // Sittings of 60 s, an owner active for 55 s, a wake, then 60 quiet seconds. With the meter
        // cleared only the quiet seconds count (laptop 1 time in 5); if not, 55 of 115 is "between" (1 in 2).
        var t = routineOnly()
        t.activityLength = 60...60
        var laptops = 0
        let seeds = 600
        for seed in 0..<UInt64(seeds) {
            var d = BrainDriver(seed: seed, timings: t)
            d.inputAge = 0
            for _ in 1...55 { d.step(input: true) }
            d.hand(isInput: false) { $0.macWoke(now: $1) }
            for _ in 1...60 {
                if let c = activityChanges(d.step(idle: 30_000)).first, case .changed(_, let to, _) = c, to == .laptop { laptops += 1 }
            }
        }
        #expect(Double(laptops) / Double(seeds) < 0.35)
    }

    @Test func wakeAfterATickWithEnormousIdleCausesNoAwaySleep() {
        // macOS counted the hours asleep as idle, but our clock stopped, and the owner touched the Mac a moment before.
        var b = Brain(now: 0, seed: 2)
        _ = b.tick(now: 100, secondsSinceInput: 1)
        #expect(activityChanges(b.tick(now: 101, secondsSinceInput: 30_000)).isEmpty)
        #expect(b.idle(at: 101) == 2)
        #expect(activityChanges(b.macWoke(now: 102)) == [change(.sitting, .sitting, .macWoke)])
        #expect(b.idle(at: 102) == 0)
        #expect(activityChanges(b.tick(now: 102 + 299, secondsSinceInput: 30_299)).isEmpty)
        #expect(activityChanges(b.tick(now: 102 + 300, secondsSinceInput: 30_300)) == [change(.sitting, .awaySleep, .ownerAway)])
    }
}
