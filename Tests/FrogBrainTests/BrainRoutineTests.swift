import Foundation
import Testing
import FrogBrain

private let napTable: [OwnerLevel: [Activity: Double]] = [
    .active: [.sitting: 2, .laptop: 4, .nap: 1],
    .between: [.sitting: 1, .laptop: 1, .nap: 1],
    .quiet: [.sitting: 2, .laptop: 1, .nap: 4],
]
private let routine: [Activity] = [.sitting, .laptop, .nap]
private func isAwake(_ a: Activity) -> Bool { a == .sitting || a == .laptop }

@Suite struct SeededRandomTests {
    @Test func matchesPublishedSplitMix64() {
        var r = SeededRandom(seed: 0)
        #expect(r.next() == 0xE220A8397B1DCDAF)
        #expect(r.next() == 0x6E789E6AA1B965F4)
        #expect(r.next() == 0x06C45D188009454F)
    }
    @Test func sameSeedSameNumbers() {
        var a = SeededRandom(seed: 42), b = SeededRandom(seed: 42), c = SeededRandom(seed: 43)
        let xs = (0..<10).map { _ in a.next() }, ys = (0..<10).map { _ in b.next() }, zs = (0..<10).map { _ in c.next() }
        #expect(xs == ys)
        #expect(xs != zs)
    }
}

@Suite struct TimingsTests {
    @Test func standardValues() {
        let t = Timings.standard
        #expect(t.activityLength == 300...600)
        #expect(t.croakGap == 300...600)
        #expect(t.awayAfter == 300)
        #expect(t.activityWindow == 120)
        #expect(t.activeShare == 0.5)
        #expect(t.jumpLength == 3.2)
        #expect(t.sittingBlinkGap == 4...7)
        #expect(t.laptopBlinkGap == 7...12)
        #expect(t.checkAllowance == 2)
    }
    @Test func weightsMatchTheTable() {
        for level in [OwnerLevel.active, .between, .quiet] {
            for a in routine { #expect(Timings.standard.weight(a, level) == napTable[level]![a]!) }
        }
    }
    @Test func spedUpDividesExactlyFourFields() {
        let sped = Timings.standard.spedUp(by: 60)
        var expected = Timings.standard
        expected.activityLength = (300.0 / 60)...(600.0 / 60)
        expected.croakGap = (300.0 / 60)...(600.0 / 60)
        expected.awayAfter = 300.0 / 60
        expected.activityWindow = 120.0 / 60
        #expect(sped == expected)
    }
    @Test func spedUpLeavesBlinksAndJumpsAlone() {
        let sped = Timings.standard.spedUp(by: 60)
        #expect(sped.sittingBlinkGap == 4...7)
        #expect(sped.laptopBlinkGap == 7...12)
        #expect(sped.jumpLength == 3.2)
        #expect(sped.activeShare == 0.5)
        #expect(sped.checkAllowance == 2)
    }
    @Test func aSpedUpBrainActivitiesLastFiveToTenSeconds() {
        var d = BrainDriver(seed: 5, timings: routineOnly(Timings.standard.spedUp(by: 60)))
        var last = 0.0
        var lengths: [Double] = []
        d.run(seconds: 5000, observe: { t, _, events in
            if events.contains(where: { if case .changed = $0 { return true } else { return false } }) {
                lengths.append(t - last); last = t
            }
        })
        #expect(lengths.count > 400)
        #expect(lengths.allSatisfy { $0 >= 5 && $0 <= 11 })
    }
}

@Suite struct BrainRoutineTests {
    @Test func startsSitting() {
        for seed in 0..<20 as Range<UInt64> {
            #expect(Brain(now: 0, seed: seed).activity == .sitting)
        }
    }

    @Test func activitiesLast300To600() {
        var d = BrainDriver(seed: 1, timings: routineOnly())
        var last = 0.0
        var lengths: [Double] = []
        while lengths.count < 1000 {
            guard let change = d.runToFirstChange() else { Issue.record("no change"); return }
            lengths.append(change.time - last); last = change.time
        }
        #expect(lengths.min()! >= 300)
        #expect(lengths.max()! <= 601)
        #expect(lengths.min()! < 310)          // the whole range is used, not one length
        #expect(lengths.max()! > 590)
    }

    @Test func neverRepeats() {
        var d = BrainDriver(seed: 2, timings: routineOnly())
        var current = Activity.sitting
        var seen = Set<Activity>()
        for _ in 0..<1000 {
            guard let change = d.runToFirstChange() else { Issue.record("no change"); return }
            #expect(change.to != current)
            #expect(routine.contains(change.to))
            seen.insert(change.to)
            current = change.to
        }
        #expect(seen == Set(routine))
    }

    @Test func changeEventsCarryTimeUpAndTheRightFrom() {
        var d = BrainDriver(seed: 3, timings: routineOnly())
        var current = Activity.sitting
        for _ in 0..<50 {
            var found: BrainEvent?
            for _ in 0..<700 {
                let events = d.step(input: false)
                if let e = events.first(where: { if case .changed = $0 { return true } else { return false } }) { found = e; break }
            }
            guard case .changed(let from, let to, let reason)? = found else { Issue.record("no change"); return }
            #expect(from == current)
            #expect(reason == .timeUp)
            #expect(d.brain.activity == to)
            current = to
        }
    }

    @Test func weightsFollowTheTable() {
        let starts: [Activity] = [.sitting, .laptop, .nap, .awaySleep, .jumping, .dragging]
        var random = SeededRandom(seed: 99)
        for start in starts {
            for level in [OwnerLevel.active, .between, .quiet] {
                var counts: [Activity: Int] = [:]
                for _ in 0..<20_000 {
                    counts[Brain.choose(after: start, level: level, timings: .standard, using: &random), default: 0] += 1
                }
                let offered = routine.filter { $0 != start }
                let total = offered.reduce(0.0) { $0 + napTable[level]![$1]! }
                for a in routine {
                    let share = Double(counts[a] ?? 0) / 20_000
                    let expected = offered.contains(a) ? napTable[level]![a]! / total : 0
                    #expect(abs(share - expected) <= 0.02, "after \(start), \(level), \(a): \(share) vs \(expected)")
                }
            }
        }
    }

    @Test func roughlyEqualOverall() {
        // Input every 10 s is 12 of 120 seconds: always "between", so equal weights.
        var d = BrainDriver(seed: 7, timings: routineOnly())
        var ticks: [Activity: Int] = [:]
        let total = 2000 * 3600
        for k in 1...total {
            d.step(input: k % 10 == 0)
            ticks[d.brain.activity, default: 0] += 1
        }
        for a in routine {
            let share = Double(ticks[a] ?? 0) / Double(total)
            #expect(share >= 0.31 && share <= 0.36, "\(a) had \(share)")
        }
    }

    @Test func inputNeverCutsAnActivityShort() {
        for seed in 0..<30 as Range<UInt64> {
            var quiet = BrainDriver(seed: seed, timings: routineOnly())
            var busy = BrainDriver(seed: seed, timings: routineOnly())
            let a = quiet.runToFirstChange(input: { _ in false })
            let b = busy.runToFirstChange(input: { $0 >= 10 })
            #expect(a != nil && a?.time == b?.time)
        }
    }

    @Test func choiceUsesTheLastTwoMinutes() {
        // Find when each seed's first activity ends, then replay with input
        // only before the last two minutes (quiet at the end) or only inside them (active).
        var napsAfterQuiet = 0, laptopsAfterActive = 0
        let seeds = 400
        for seed in 0..<UInt64(seeds) {
            var probe = BrainDriver(seed: seed, timings: routineOnly())
            guard let end = probe.runToFirstChange() else { Issue.record("no change"); return }
            let endTick = Int(end.time)
            var wasActive = BrainDriver(seed: seed, timings: routineOnly())
            if wasActive.runToFirstChange(input: { $0 < endTick - 120 })?.to == .nap { napsAfterQuiet += 1 }
            var nowActive = BrainDriver(seed: seed, timings: routineOnly())
            if nowActive.runToFirstChange(input: { $0 >= endTick - 119 })?.to == .laptop { laptopsAfterActive += 1 }
        }
        // Quiet at the end: nap is 4 of 5 (80%), not the 20% that busy-before would give.
        // Active at the end: laptop is 4 of 5 for the same reason. Seeds that start
        // with a laptop-or-nap choice only: sitting is the start, so both are offered.
        #expect(napsAfterQuiet > seeds * 65 / 100)
        #expect(laptopsAfterActive > seeds * 65 / 100)
    }

    @Test func croaksEvery300To600AwakeSeconds() {
        var d = BrainDriver(seed: 11, timings: routineOnly())
        var awake = 0.0
        var gaps: [Double] = []
        d.run(seconds: 200 * 3600, observe: { _, before, events in
            if isAwake(before) { awake += 1 }
            if events.contains(.croak) {
                #expect(isAwake(d_activity(events, before)))
                gaps.append(awake); awake = 0
            }
        })
        #expect(gaps.count > 800)
        #expect(gaps.min()! >= 300)
        #expect(gaps.max()! <= 601)
        #expect(gaps.min()! < 310 && gaps.max()! > 590)
    }

    @Test func aCroakDueAtTheStartOfANapWaitsForTheEndOfIt() {
        // Activities and croak gaps are both exactly 300 s, so a croak falls due on
        // the very tick that ends each sitting or laptop period.
        var t = routineOnly()
        t.activityLength = 300...300
        t.croakGap = 300...300
        var d = BrainDriver(seed: 31, timings: t)
        var afterNap = 0, croaks = 0
        d.run(seconds: 400 * 300, observe: { time, before, events in
            if before == .nap, case .changed? = events.first, !events.contains(.croak) {
                // A nap that ends may only skip the croak if the next period is a nap again.
                #expect(d_activity(events, before) == .nap)
            }
            if events.contains(.croak) {
                croaks += 1
                #expect(isAwake(d_activity(events, before)))
                if before == .nap { afterNap += 1 }
            }
        })
        #expect(afterNap > 20)
        #expect(croaks > 100)
    }

    @Test func neverCroaksOrBlinksAsleep() {
        var d = BrainDriver(seed: 12, timings: routineOnly())
        var asleepTicks = 0
        for _ in 0..<(100 * 3600) {
            let events = d.step(input: false)
            if d.brain.activity == .nap {
                asleepTicks += 1
                #expect(!events.contains(.croak) && !events.contains(.blink))
            }
        }
        #expect(asleepTicks > 100_000)
    }

    @Test func blinkGaps() {
        var d = BrainDriver(seed: 13, timings: routineOnly())
        var mark = 0.0      // last blink or activity start
        var sitting: [Double] = [], laptop: [Double] = []
        d.run(seconds: 100 * 3600, observe: { t, before, events in
            var current = before
            for e in events {
                switch e {
                case .changed(_, let to, _): current = to; mark = t
                case .blink:
                    if current == .sitting { sitting.append(t - mark) }
                    else if current == .laptop { laptop.append(t - mark) }
                    else { Issue.record("blink while \(current)") }
                    mark = t
                case .croak: break
                }
            }
        })
        #expect(sitting.count > 1000 && laptop.count > 1000)
        #expect(sitting.min()! >= 4 && sitting.max()! <= 8)
        #expect(laptop.min()! >= 7 && laptop.max()! <= 13)
        #expect(sitting.min()! <= 5 && sitting.max()! >= 7)
        #expect(laptop.min()! <= 8 && laptop.max()! >= 12)
    }

    @Test func inputExactlyOneTickAgoCountsAsInput() {
        // Every tick reports input exactly as old as the gap since the last tick:
        // that is input in every second, so the owner is active (laptop 4 of 5 after sitting).
        var laptops = 0
        let seeds = 300
        for seed in 0..<UInt64(seeds) {
            var brain = Brain(now: 0, timings: routineOnly(), seed: seed)
            var t = 0.0
            search: while t < 1000 {
                t += 1
                for case .changed(_, let to, _) in brain.tick(now: t, secondsSinceInput: 1) {
                    if to == .laptop { laptops += 1 }
                    break search
                }
            }
        }
        #expect(laptops > seeds * 65 / 100)
    }

    @Test func aLateGapOfInputIsOneRecordOfInput() {
        // Ticks 10 s apart, each saying input came exactly 10 s ago: still counts.
        var laptops = 0
        let seeds = 300
        for seed in 0..<UInt64(seeds) {
            var brain = Brain(now: 0, timings: routineOnly(), seed: seed)
            var t = 0.0
            search: while t < 1000 {
                t += 10
                for case .changed(_, let to, _) in brain.tick(now: t, secondsSinceInput: 10) {
                    if to == .laptop { laptops += 1 }
                    break search
                }
            }
        }
        #expect(laptops > seeds * 65 / 100)
    }

    @Test func aLateTickGivesAtMostOneOfEachAndRestartsTheClocks() {
        var croaked = 0
        for seed in 0..<40 as Range<UInt64> {
            var brain = Brain(now: 0, timings: routineOnly(), seed: seed)
            let events = brain.tick(now: 100_000, secondsSinceInput: 1e9)
            let changes = events.filter { if case .changed = $0 { return true } else { return false } }
            #expect(changes.count == 1)
            #expect(events.filter { $0 == .blink }.count == 0)     // the new activity starts a fresh gap
            #expect(events.filter { $0 == .croak }.count <= 1)
            // Timed from now: no change for 300 s, no blink for 4 s, and no croak
            // for 300 s if one just happened (no backlog of croaks).
            var t = 100_000.0
            var firstChange: Double?, firstBlink: Double?, laterCroak: Double?
            while t < 100_299 {
                t += 1
                for e in brain.tick(now: t, secondsSinceInput: 1e9) {
                    if case .changed = e, firstChange == nil { firstChange = t }
                    if e == .blink, firstBlink == nil { firstBlink = t }
                    if e == .croak, laterCroak == nil { laterCroak = t }
                }
            }
            #expect(firstChange == nil)
            if let b = firstBlink { #expect(b - 100_000 >= 4) }
            if events.contains(.croak) { croaked += 1; #expect(laterCroak == nil) }
        }
        #expect(croaked > 0)
    }

    @Test func aLateTickMidActivityBlinksOnceAndTimesTheNextFromNow() {
        for seed in 0..<40 as Range<UInt64> {
            var brain = Brain(now: 0, timings: routineOnly(), seed: seed)
            for t in 1...3 { _ = brain.tick(now: Double(t) * 0.5, secondsSinceInput: 1e9) }   // too early for a blink (4 s minimum)
            let events = brain.tick(now: 100, secondsSinceInput: 1e9)
            #expect(events == [.blink])             // sitting, at most 7 s gap: one blink, not a burst
            for t in 101...103 { #expect(brain.tick(now: Double(t), secondsSinceInput: 1e9).isEmpty) }
        }
    }
}

/// The activity after the tick's events, given the one before.
private func d_activity(_ events: [BrainEvent], _ before: Activity) -> Activity {
    var a = before
    for case .changed(_, let to, _) in events { a = to }
    return a
}
