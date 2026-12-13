import Foundation
import Testing
import FrogBrain

private let weightTable: [OwnerLevel: [Activity: Double]] = [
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
            for a in routine { #expect(Timings.standard.weight(a, level) == weightTable[level]![a]!) }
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
        d.run(ticks: 5000, observe: { t, _, events in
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
        // Spread, not only extremes. A length rounded up to a whole second is 450.5 s on
        // average (uniform 300 to 600 has mean 450, rounding adds 0.5); the mean of 1000
        // has a standard deviation of 86.6 / sqrt(1000) = 2.7 s, so 15 s is over five of them.
        // Half of them fall at or below 450 s: a count of 500 with deviation 15.8, so 0.42 to 0.58 is five.
        let mean = lengths.reduce(0, +) / Double(lengths.count)
        #expect(abs(mean - 450.5) < 15)
        let lower = Double(lengths.filter { $0 <= 450 }.count) / Double(lengths.count)
        #expect(lower > 0.42 && lower < 0.58)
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
                let total = offered.reduce(0.0) { $0 + weightTable[level]![$1]! }
                for a in routine {
                    let share = Double(counts[a] ?? 0) / 20_000
                    let expected = offered.contains(a) ? weightTable[level]![a]! / total : 0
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

    // The first choice is sitting to laptop or nap. Laptop is 4 of 5 for an active owner
    // (weights 4 and 1), 1 of 2 in between, and 1 of 5 for a quiet one. Over 400 seeds the
    // share has a deviation of at most 0.025, so these cut-offs sit six deviations from each case.
    private func levelAtFirstChange(timings: Timings = routineOnly(), seeds: Int = 400,
                                    drive: (inout BrainDriver, _ endTick: Int) -> Change?) -> OwnerLevel? {
        var laptops = 0
        for seed in 0..<UInt64(seeds) {
            var probe = BrainDriver(seed: seed, timings: timings)
            guard probe.runToFirstChange() != nil else { Issue.record("no change"); return nil }
            var d = BrainDriver(seed: seed, timings: timings)
            if drive(&d, probe.tickCount)?.to == .laptop { laptops += 1 }
        }
        let share = Double(laptops) / Double(seeds)
        if share > 0.65 { return .active }
        if share < 0.35 { return .quiet }
        return .between
    }
    /// Input on the ticks `ticksBeforeEnd` says, counted back from the tick where the activity ends (0).
    private func levelWithInput(timings: Timings = routineOnly(), _ onTick: @escaping (_ ticksBeforeEnd: Int) -> Bool) -> OwnerLevel? {
        levelAtFirstChange(timings: timings) { d, endTick in d.runToFirstChange(input: { onTick(endTick - $0) }) }
    }

    @Test func choiceUsesTheLastTwoMinutes() {
        // The window at the end tick holds the ticks 0 to 119 back from it: 120 records.
        #expect(levelWithInput { $0 > 120 } == .quiet)          // input only before the window
        #expect(levelWithInput { $0 < 120 } == .active)         // input all through it
        #expect(levelWithInput { $0 == 0 } == .between)         // one second of input
    }

    @Test func halfTheWindowIsActiveAndOneSecondLessIsNot() {
        // Input only in the older half, then only in the newer half; 60 of 120 and 59 of 120.
        #expect(levelWithInput { (60...119).contains($0) } == .active)
        #expect(levelWithInput { (61...119).contains($0) } == .between)
        #expect(levelWithInput { (0...59).contains($0) } == .active)
        #expect(levelWithInput { (0...58).contains($0) } == .between)
    }

    @Test func inputJustOutsideTheWindowDoesNotCount() {
        #expect(levelWithInput { (120...179).contains($0) } == .quiet)
        #expect(levelWithInput { (119...179).contains($0) } == .between)    // one second inside
    }

    @Test func eachInputIsCountedOnce() {
        // Every third second is 40 of 120: between. Counted twice it would be 80 of 120: active.
        #expect(levelWithInput { $0 < 120 && $0 % 3 == 0 } == .between)
    }

    @Test func idleExactlyOneTickAgoCountsAndJustOverDoesNot() {
        #expect(levelAtFirstChange { d, _ in d.runToFirstChange(idle: { _ in 1.0 }) } == .active)
        #expect(levelAtFirstChange { d, _ in d.runToFirstChange(idle: { _ in 1.01 }) } == .quiet)
    }

    @Test func atSpeedSixtyTheWindowIsTwoSeconds() {
        // Window 2 s: the records are the end tick and the one before it.
        let fast = routineOnly(Timings.standard.spedUp(by: 60))
        #expect(levelWithInput(timings: fast) { $0 == 0 } == .active)             // 1 of 2
        #expect(levelWithInput(timings: fast) { $0 == 1 } == .active)
        #expect(levelWithInput(timings: fast) { $0 >= 2 && $0 <= 60 } == .quiet)  // a 120 s window would see it
        #expect(levelWithInput(timings: fast) { $0 < 2 } == .active)
    }

    @Test func routineOnlyIsOutOfReachOfTheFiveMinuteRule() {
        #expect(routineOnly().awayAfter > noInputYet)
    }

    @Test func inputNeverShortensAnyActivity() {
        // Not only the first sitting: every laptop, nap and sitting after it, whatever the input.
        let patterns: [(String, (Int) -> Bool)] = [
            ("every second", { _ in true }), ("every 7th", { $0 % 7 == 0 }), ("first half of each ten minutes", { $0 % 600 < 300 }),
        ]
        for (name, input) in patterns {
            var d = BrainDriver(seed: 17, timings: routineOnly())
            var last = 0.0
            var seen = Set<Activity>()
            for _ in 0..<400 {
                guard let change = d.runToFirstChange(input: input) else { Issue.record("no change"); return }
                #expect(change.time - last >= 300 && change.time - last <= 601, "\(name): \(change.from) lasted \(change.time - last)")
                #expect(change.reason == .timeUp)
                seen.insert(change.from)
                last = change.time
            }
            #expect(seen == Set(routine))
        }
    }

    @Test func aLargeFractionalStartAndOddTicksChangeNothing() {
        // The app passes system uptime, so the clock starts large and ticks are not whole seconds.
        let start = 1_234_567.3, tick = 0.7
        var d = BrainDriver(seed: 41, timings: routineOnly(), start: start, tick: tick)
        var lastChange = start, mark = start, awake = 0.0
        var activityLengths = 0
        d.run(ticks: 300_000, observe: { t, before, events in
            if isAwake(before) { awake += tick }
            var current = before
            for e in events {
                switch e {
                case .changed(_, let to, _):
                    #expect(t - lastChange >= 300 - 1e-6 && t - lastChange <= 600 + tick + 1e-6)
                    lastChange = t; mark = t; current = to; activityLengths += 1
                case .blink:
                    let gap = current == .sitting ? 4.0...(7 + tick) : 7.0...(12 + tick)
                    #expect(current != .nap && gap.contains(t - mark + 1e-6) && gap.contains(t - mark - 1e-6), "blink after \(t - mark)")
                    mark = t
                case .croak:
                    #expect(awake >= 300 - 1e-6 && awake <= 600 + tick + 1e-6, "croak after \(awake) awake seconds")
                    awake = 0
                }
            }
        })
        #expect(activityLengths > 100)
    }

    @Test func croaksEvery300To600AwakeSeconds() {
        var d = BrainDriver(seed: 11, timings: routineOnly())
        var awake = 0.0
        var gaps: [Double] = []
        d.run(ticks: 200 * 3600, observe: { _, before, events in
            if isAwake(before) { awake += 1 }
            if events.contains(.croak) {
                #expect(isAwake(activityAfter(events, before)))
                gaps.append(awake); awake = 0
            }
        })
        #expect(gaps.count > 800)
        #expect(gaps.min()! >= 300)
        #expect(gaps.max()! <= 601)
        #expect(gaps.min()! < 310 && gaps.max()! > 590)
        // Same arithmetic as the activity lengths: mean 450.5, and over 800 gaps the mean's
        // deviation is 86.6 / sqrt(800) = 3.1 s, so 15 s is almost five of them.
        let mean = gaps.reduce(0, +) / Double(gaps.count)
        #expect(abs(mean - 450.5) < 15)
        let lower = Double(gaps.filter { $0 <= 450 }.count) / Double(gaps.count)
        #expect(lower > 0.40 && lower < 0.60)       // deviation 0.018 over 800, so 0.1 is five and a half
    }

    @Test func aCroakDueAtTheStartOfANapWaitsForTheEndOfIt() {
        // Activities and croak gaps are both exactly 300 s, so a croak falls due on
        // the very tick that ends each sitting or laptop period.
        var t = routineOnly()
        t.activityLength = 300...300
        t.croakGap = 300...300
        var d = BrainDriver(seed: 31, timings: t)
        var afterNap = 0, croaks = 0
        d.run(ticks: 400 * 300, observe: { time, before, events in
            if before == .nap, case .changed? = events.first, !events.contains(.croak) {
                // A nap that ends may only skip the croak if the next period is a nap again.
                #expect(activityAfter(events, before) == .nap)
            }
            if events.contains(.croak) {
                croaks += 1
                #expect(isAwake(activityAfter(events, before)))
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
        d.run(ticks: 100 * 3600, observe: { t, before, events in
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
        // A gap rounded up to a whole second is equally likely 5, 6 or 7 s sitting (mean 6, deviation
        // 0.82) and 8 to 12 s on the laptop (mean 10, deviation 1.41). Over about 20,900 sitting gaps
        // and 7,800 laptop gaps the mean's deviation is 0.006 and 0.016, so limits of 0.05 and 0.1
        // are about nine and six deviations.
        #expect(abs(sitting.reduce(0, +) / Double(sitting.count) - 6) < 0.05)
        #expect(abs(laptop.reduce(0, +) / Double(laptop.count) - 10) < 0.1)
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
            let events = brain.tick(now: 100_000, secondsSinceInput: noInputYet)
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
                for e in brain.tick(now: t, secondsSinceInput: noInputYet) {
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
            for t in 1...3 { _ = brain.tick(now: Double(t) * 0.5, secondsSinceInput: noInputYet) }   // too early for a blink (4 s minimum)
            let events = brain.tick(now: 100, secondsSinceInput: noInputYet)
            #expect(events == [.blink])             // sitting, at most 7 s gap: one blink, not a burst
            for t in 101...103 { #expect(brain.tick(now: Double(t), secondsSinceInput: noInputYet).isEmpty) }
        }
    }
}

/// The activity after the tick's events, given the one before.
private func activityAfter(_ events: [BrainEvent], _ before: Activity) -> Activity {
    var a = before
    for case .changed(_, let to, _) in events { a = to }
    return a
}
