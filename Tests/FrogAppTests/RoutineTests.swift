import AppKit
import Foundation
import Testing
import FrogApp
import FrogArt
import FrogBody
import FrogBrain

// MARK: Helpers

private func lines(_ path: String) -> [[String: Any]] { (try? readLog(path)) ?? [] }
private func events(_ path: String) -> [String] { lines(path).map { $0["event"] as? String ?? "?" } }
private func number(_ line: [String: Any], _ key: String) -> Double { Double(line[key] as? String ?? "") ?? -1 }
private func t(_ line: [String: Any]) -> Double { line["t"] as? Double ?? -1 }

/// One change line, read by the test with its own eyes.
private struct Change { let t: Double; let from, to, reason: String; let idle: Double; let inputs: Int? }
private func changes(_ path: String) -> [Change] {
    lines(path).filter { $0["event"] as? String == "changed" }.map {
        Change(t: t($0), from: $0["from"] as? String ?? "", to: $0["to"] as? String ?? "", reason: $0["reason"] as? String ?? "",
               idle: number($0, "idle"), inputs: ($0["inputs"] as? String).flatMap { Int($0) })
    }
}

/// The owner types at every `k + 0.5` for k in `range`, and the clock runs to the end of each second.
@MainActor private func type(_ time: FakeTime, _ input: FakeInput, seconds range: Range<Int>) {
    for k in range {
        time.advance(to: Double(k) + 0.5)
        input.touch()
        time.advance(to: Double(k + 1))
    }
}

@MainActor private func quiet(_ time: FakeTime, to end: Int) { time.advance(to: Double(end)) }

/// The log's lines as the app writes them with a `started` line first, which the real app does before anything else.
@MainActor private func withStarted(_ path: String) -> [String] {
    ["{\"t\":0,\"event\":\"started\",\"commit\":\"test\"}"] + ((try? String(contentsOfFile: path, encoding: .utf8)) ?? "")
        .split(separator: "\n").map(String.init)
}

private func logPath() throws -> (path: String, folder: URL) {
    let folder = try tempFolder()
    return (folder.appendingPathComponent("a.log").path, folder)
}

// MARK: Beginning

@MainActor @Test func theRoutineBeginsSittingAndSaysSo() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime(); time.now = 50
    withLaunchedFrog(time: time, logPath: path) { controller, _ in
        let first = lines(path)
        #expect(first.map { $0["event"] as? String } == ["began", "window", "drew"])
        #expect(first[0]["activity"] as? String == "sitting" && t(first[0]) == 50)
        #expect(controller.player.pose == .sitting)
    }
}

@MainActor @Test func theCheckReadsInputOnceASecondAndNotBefore() {
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, input: input) { _, _ in
        #expect(input.reads == 0)
        time.advance(to: 0.99)
        #expect(input.reads == 0)
        time.advance(to: 1)
        #expect(input.reads == 1)
        type(time, input, seconds: 1..<10)
        #expect(input.reads == 10)
    }
}

@MainActor @Test func aFrogOpenedWithNobodyThereSleepsAtOnceAndSaysItWasNobody() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    withLaunchedFrog(time: time, logPath: path, input: FakeInput(time, lastInput: nil)) { controller, _ in
        time.advance(to: 1)
        let c = changes(path)
        #expect(c.count == 1 && c[0].from == "sitting" && c[0].to == "awaySleep" && c[0].reason == "ownerAway")
        #expect(c[0].idle >= 1e8)
        #expect(controller.player.pose == .sleeping)
        let report = LogChecker.check(withStarted(path), timings: .standard)
        #expect(report.violations.isEmpty, "\(report.violations)")
    }
}

// MARK: Showing a pose by hand has no routine

@MainActor @Test func showPoseHasNoBrainNoCheckAndNoInputReading() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, logPath: path, showPose: .sleeping, input: input) { controller, _ in
        time.advance(to: 500)
        controller.clicked()
        controller.macWoke()
        time.advance(to: 1000)
        #expect(input.reads == 0)
        let seen = Set(events(path))
        #expect(seen.isDisjoint(with: ["began", "changed", "croak", "alive", "late"]), "\(seen)")
        #expect(controller.player.pose == .sleeping)
    }
}

// MARK: Changes, croaks and the log

@MainActor @Test func theOwnersClickJumpsAndTheJumpEndsOnTime() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, logPath: path, input: input) { controller, _ in
        type(time, input, seconds: 0..<10)
        time.advance(to: 10.25)
        controller.clicked()
        #expect(controller.player.pose == .jumping)
        // a wait for exactly the end of the jump, strict: it does not wait for the next one-second check
        #expect(time.pending.contains { abs($0.due - 13.45) < 1e-9 && $0.tolerance == 0 }, "\(time.pending.map { ($0.due, $0.tolerance) })")
        time.advance(to: 13.449)
        #expect(controller.player.pose == .jumping)
        time.advance(to: 13.45)
        #expect(controller.player.pose == .sitting)
        let c = changes(path)
        #expect(c.count == 2)
        #expect(c[0].from == "sitting" && c[0].to == "jumping" && c[0].reason == "clicked" && c[0].t == 10.25 && c[0].idle == 0)
        #expect(c[1].from == "jumping" && c[1].to == "sitting" && c[1].reason == "jumpEnded" && abs(c[1].t - 13.45) < 1e-9)
    }
}

@MainActor @Test func aCheckAtTheEndOfAJumpThatComesAHairEarlyIsNotLost() throws {
    // The timer may fire a hair before the animation clock reaches the end of the jump.
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    let input = FakeInput(time)
    var lag = 0.0
    var parts = AppParts.fake(time: time, logPath: path, input: input)
    parts.clock = { time.now - lag }
    withLaunchedFrog(time: time, parts: parts) { controller, _ in
        type(time, input, seconds: 0..<10)
        time.advance(to: 10.25)
        controller.clicked()
        lag = 0.0004                                    // from now on the brain's clock runs a hair behind the timers
        time.advance(to: 13.4499)
        #expect(controller.player.pose == .jumping)
        time.advance(to: 13.45 + 0.0004 + 0.0001)       // the first wait ends early; the second must come
        #expect(controller.player.pose == .sitting, "the jump was not ended by its own check")
        let end = changes(path).last
        #expect(end?.reason == "jumpEnded")
        #expect(abs((end?.t ?? 0) - 13.45) < 0.001, "ended at \(end?.t ?? 0)")
    }
}

@MainActor @Test func aMacWakeMakesTheFrogSitEvenIfItAlreadySatAndIsLogged() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, logPath: path, input: input) { controller, _ in
        type(time, input, seconds: 0..<5)
        time.advance(to: 5.25)
        controller.macWoke()
        let c = changes(path)
        #expect(c.count == 1 && c[0].from == "sitting" && c[0].to == "sitting" && c[0].reason == "macWoke" && c[0].t == 5.25)
        #expect(controller.player.pose == .sitting)
    }
}

@MainActor @Test func theSystemsWakeNotificationReachesTheFrog() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, logPath: path, input: input) { _, _ in
        type(time, input, seconds: 0..<3)
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.didWakeNotification, object: NSWorkspace.shared)
        #expect(changes(path).map(\.reason) == ["macWoke"])
        // the ordinary application center is not where the Mac announces it
        NotificationCenter.default.post(name: NSWorkspace.didWakeNotification, object: nil)
        #expect(changes(path).count == 1)
    }
}

@MainActor @Test func theFrogEndsAwaySleepWhenTheOwnerComesBackAndWritesWhyAndWhen() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    let input = FakeInput(time)
    // at speed 60: away after 5 s
    withLaunchedFrog(time: time, logPath: path, input: input, timings: Timings.standard.spedUp(by: 60)) { controller, _ in
        input.lastInput = 0.5
        time.advance(to: 5)
        #expect(changes(path).isEmpty)                  // idle 4.5
        time.advance(to: 6)
        let away = changes(path).last
        #expect(away?.to == "awaySleep" && away?.reason == "ownerAway" && away?.t == 6 && away?.idle == 5.5)
        #expect(controller.player.pose == .sleeping)
        time.advance(to: 20.5)
        input.touch()
        time.advance(to: 21)
        let back = changes(path).last
        #expect(back?.from == "awaySleep" && back?.to == "sitting" && back?.reason == "ownerReturned" && back?.t == 21 && back?.idle == 0.5)
        #expect(controller.player.pose == .sitting)
    }
}

@MainActor @Test func aLateCheckIsWrittenBeforeWhatItChanges() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, logPath: path, input: input, timings: Timings.standard.spedUp(by: 60)) { _, _ in
        input.lastInput = 0.5
        time.advance(to: 2)
        time.now = 12                                    // the app was stuck for ten seconds
        time.advance(to: 12)
        let l = lines(path).filter { ["late", "changed"].contains($0["event"] as? String ?? "") }
        #expect(l.map { $0["event"] as? String } == ["late", "changed"], "\(l)")
        #expect(number(l[0], "gap") == 10 && t(l[0]) == 12 && t(l[1]) == 12)
        // and the checker takes it
        let report = LogChecker.check(withStarted(path), timings: Timings.standard.spedUp(by: 60))
        #expect(report.lateChecks == 1, "\(report.violations)")
    }
}

@MainActor @Test func aCheckIsLateOnlyWhenMoreThanTheAllowanceAfterTheLast() throws {
    for (gap, late) in [(1.0, false), (1.999, false), (2.0, false), (2.001, true), (30.0, true)] {
        let (path, folder) = try logPath()
        defer { try? FileManager.default.removeItem(at: folder) }
        let time = FakeTime()
        let input = FakeInput(time)
        withLaunchedFrog(time: time, logPath: path, input: input) { _, _ in
            time.advance(to: 1)
            input.lastInput = 1
            time.now = 1 + gap
            input.lastInput = 1 + gap
            time.advance(to: 1 + gap)
            #expect(events(path).contains("late") == late, "gap \(gap)")
            #expect(lines(path).first { $0["event"] as? String == "late" }.map { number($0, "gap") } ?? gap == gap)
        }
    }
}

@MainActor @Test func anAliveLineComesEverySixtyRealSecondsWhateverTheSpeed() throws {
    for speed in [1.0, 60.0] {
        let (path, folder) = try logPath()
        defer { try? FileManager.default.removeItem(at: folder) }
        let time = FakeTime()
        let input = FakeInput(time)
        withLaunchedFrog(time: time, logPath: path, input: input, timings: Timings.standard.spedUp(by: speed)) { _, _ in
            type(time, input, seconds: 0..<200)
            let alive = lines(path).filter { $0["event"] as? String == "alive" }.map(t)
            #expect(alive == [60, 120, 180], "speed \(speed): \(alive)")
        }
    }
}

@MainActor @Test func nothingIsLoggedAboutWhatTheOwnerTypesOrWhichAppsAreOpen() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, logPath: path, input: input, timings: Timings.standard.spedUp(by: 60)) { controller, _ in
        type(time, input, seconds: 0..<120)
        controller.clicked(); controller.macWoke()
        time.advance(to: 200)
        let allowed: Set<String> = ["t", "event", "from", "to", "reason", "idle", "inputs", "activity", "gap", "pose",
                                    "x", "y", "w", "h"]
        for line in lines(path) { #expect(Set(line.keys).isSubset(of: allowed), "\(line)") }
    }
}

@MainActor @Test func theFrogNeverTakesTheKeyboard() {
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, input: input, timings: Timings.standard.spedUp(by: 60)) { controller, panel in
        type(time, input, seconds: 0..<60)
        controller.clicked()
        time.advance(to: 80)
        #expect(!panel.canBecomeKey && !panel.canBecomeMain && !panel.isKeyWindow && !panel.isMainWindow)
    }
}

// MARK: Sleeping: one picture, no restart

/// A seed for which the first change is into a nap and, with typing for `extra` more seconds after it began,
/// the nap's next change is into away sleep, at speed 60. Found by running the brain alone, the way the app calls it.
private func seedWithNapBecomingAwaySleep(typingDuringNap extra: Int) -> (seed: UInt64, napBegan: Int)? {
    let timings = Timings.standard.spedUp(by: 60)
    search: for seed in 1...5000 as ClosedRange<UInt64> {
        var brain = Brain(now: 0, timings: timings, seed: seed)
        var lastInput = 0.0
        var napBegan: Int?
        var typingUntil = Int.max
        for k in 1...40 {
            let now = Double(k)
            if k <= typingUntil { lastInput = now - 0.5 }
            for case .changed(let from, let to, let reason) in brain.tick(now: now, secondsSinceInput: now - lastInput) {
                guard let began = napBegan else {
                    guard to == .nap, reason == .timeUp else { continue search }
                    napBegan = k; typingUntil = k + extra
                    continue
                }
                if from == .nap, to == .awaySleep, reason == .ownerAway { return (seed, began) }
                continue search
            }
        }
    }
    return nil
}

@MainActor @Test func aNapThatBecomesAnAwaySleepKeepsItsPictureAndItsAnimation() throws {
    let found = try #require(seedWithNapBecomingAwaySleep(typingDuringNap: 2), "no seed gives a nap that becomes an away sleep")
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, logPath: path, input: input, timings: Timings.standard.spedUp(by: 60), seed: found.seed) { controller, _ in
        type(time, input, seconds: 0..<(found.napBegan + 2))        // typing at every second up to two seconds into the nap
        time.advance(to: 60)
        let c = changes(path)
        guard c.count >= 2 else { Issue.record("no second change: \(c)"); return }
        let nap = c[0], away = c[1]
        #expect(nap.to == "nap" && nap.reason == "timeUp" && nap.t == Double(found.napBegan))
        #expect(away.from == "nap" && away.to == "awaySleep" && away.reason == "ownerAway")
        #expect(away.inputs == 2, "the owner typed during two of the nap's checks: \(String(describing: away.inputs))")
        #expect(controller.player.pose == .sleeping)

        // Every picture the sleeping frog drew was at a moment its own animation changes, counted from the
        // start of the NAP: breathing every 1.7 s, and the z's at 0.54, 1.44, 2.34 and 3.96 of every 4.5 s.
        let start = nap.t
        let draws = lines(path).filter { $0["event"] as? String == "drew" && t($0) >= start && t($0) <= 40 + start }
        func isOwnMoment(_ elapsed: Double) -> Bool {
            if elapsed < 1e-9 { return true }
            let breath = (elapsed / 1.7).rounded()
            if breath >= 1, abs(elapsed - breath * 1.7) < 1e-6 { return true }
            let cycle = elapsed.truncatingRemainder(dividingBy: 4.5)
            return [0.54, 1.44, 2.34, 3.96].contains { abs(cycle - $0) < 1e-6 } || abs(cycle - 4.5) < 1e-6
        }
        let sleepingDraws = draws.filter { $0["pose"] as? String == "sleeping" }
        #expect(!sleepingDraws.isEmpty)
        for d in sleepingDraws { #expect(isOwnMoment(t(d) - start), "a picture at \(t(d) - start) s into the nap") }
        // the conversion itself draws nothing
        #expect(!draws.contains { abs(t($0) - away.t) < 1e-9 && $0["pose"] as? String == "sleeping" })
        // and the animation carries on: the next change after the conversion is the nap's, not a new one's
        let after = sleepingDraws.map { t($0) - start }.filter { $0 > away.t - start + 1e-9 }
        #expect(!after.isEmpty && isOwnMoment(after[0]))
        #expect(abs(after[0] - 8.46) < 1e-6 || abs(after[0] - 8.5) < 1e-6 || after[0] < 8.5, "first picture after the conversion at \(after[0])")
    }
}

@MainActor @Test func aSleepingFrogDrawsExactlyWhenItsPictureChangesAndNotOftener() throws {
    let (path, folder) = try logPath()
    defer { try? FileManager.default.removeItem(at: folder) }
    let time = FakeTime()
    withLaunchedFrog(time: time, logPath: path, input: FakeInput(time, lastInput: nil)) { _, _ in
        time.advance(to: 200)                     // asleep from 1 s, with nobody there
        let sleeping = lines(path).filter { $0["event"] as? String == "drew" && $0["pose"] as? String == "sleeping" }.map { t($0) - 1 }
        // breathing every 1.7 s; z's at 0.54, 1.44, 2.34 and 3.96 of every 4.5 s; seen from 1 s on, until 200 s
        var moments: [Double] = [0]
        var k = 1.0
        while 1.7 * k <= 199 { moments.append(1.7 * k); k += 1 }
        var cycle = 0.0
        while cycle <= 199 {
            for z in [0.54, 1.44, 2.34, 3.96] where cycle + z <= 199 { moments.append(cycle + z) }
            cycle += 4.5
        }
        moments.sort()
        var expected: [Double] = []
        for m in moments where expected.last.map({ m - $0 > 1e-6 }) ?? true { expected.append(m) }
        #expect(sleeping.count == expected.count, "drew \(sleeping.count) pictures where \(expected.count) change")
        for (a, b) in zip(sleeping, expected) { #expect(abs(a - b) < 1e-6, "drew at \(a), expected \(b)") }
    }
}

@MainActor private final class ConstantInput: InputReading {
    let value: TimeInterval
    init(_ value: TimeInterval) { self.value = value }
    func secondsSinceInput() -> TimeInterval { value }
}

@MainActor @Test func aReadingThatMakesNoSenseIsClampedBeforeTheBrainAndTheLogSeeIt() throws {
    for (reading, away) in [(Double.infinity, true), (1e300, true), (.nan, false), (-5, false), (-.infinity, false)] {
        let (path, folder) = try logPath()
        defer { try? FileManager.default.removeItem(at: folder) }
        let time = FakeTime()
        withLaunchedFrog(time: time, logPath: path, input: ConstantInput(reading)) { _, _ in
            time.advance(to: 5)
            let c = changes(path)
            #expect((c.first?.to == "awaySleep") == away, "reading \(reading): \(c)")
            if away { #expect(c.first?.idle == 1e9, "idle logged as \(c.first?.idle ?? -1)") }
            #expect(lines(path).allSatisfy { ($0["t"] as? Double)?.isFinite == true })
        }
    }
}
