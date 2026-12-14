import Foundation
import Testing
import FrogApp
import FrogBrain

// MARK: Building logs

/// A log made line by line, as the app writes it. Numbers in `idle`, `inputs` and `gap` are text, as in the real log.
struct TestLog {
    var lines: [String] = []

    mutating func raw(_ text: String) { lines.append(text) }

    /// Like the real app, fills long quiet stretches with `alive` lines. Tests of silence turn it off.
    var fill = true
    private var lastAlive = 0.0
    private var lastT = 0.0
    /// What the log says the frog is doing, so the lines made to fill quiet stretches can say it too.
    var activity = "sitting"
    private var lastHand: Double?

    mutating func add(_ t: Double, _ event: String, _ fields: [String: String] = [:]) {
        if fill, event != "started", t - lastAlive < 1e6 {
            while lastAlive + 60 < t {
                lastAlive += 60
                addLine(lastAlive, "alive", aliveFields(activity: activity, at: lastAlive))
            }
        }
        addLine(t, event, fields)
        lastT = t
        if event == "began" || event == "alive" { lastAlive = t }
        if event == "began" { activity = fields["activity"] ?? activity }
        if event == "changed" {
            activity = fields["to"] ?? activity
            if ["clicked", "dragBegan", "dropped", "macWoke"].contains(fields["reason"] ?? "") { lastHand = t }
        }
    }

    /// An `alive` line's fields, with an idle time that fits the activity at either speed.
    func aliveFields(activity: String, idle: Double? = nil, at t: Double? = nil) -> [String: String] {
        var fit: Double = activity == "awaySleep" ? 400 : activity == "sitting" || activity == "laptop" || activity == "nap" ? 1 : 0
        if activity == "awaySleep", let h = lastHand, let t { fit = min(fit, t - h) }
        return ["activity": activity, "idle": "\(idle ?? fit)"]
    }

    private mutating func addLine(_ t: Double, _ event: String, _ fields: [String: String]) {
        var o: [String: Any] = fields
        o["event"] = event
        let body = try! JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])
        lines.append(String(decoding: body.dropLast(), as: UTF8.self) + ",\"t\":\(t)}")
    }

    mutating func started(_ t: Double = 0, commit: String? = "abc123") {
        add(t, "started", commit.map { ["commit": $0, "speed": "1", "seed": "7"] } ?? [:])
    }
    mutating func began(_ t: Double, _ activity: String = "sitting") { add(t, "began", ["activity": activity]) }
    mutating func changed(_ t: Double, _ from: String, _ to: String, _ reason: String, idle: Double = 0, inputs: Int? = nil) {
        var f = ["from": from, "to": to, "reason": reason, "idle": "\(idle)"]
        if let n = inputs ?? (from == "nap" ? 0 : nil) { f["inputs"] = "\(n)" }
        add(t, "changed", f)
    }
    mutating func croak(_ t: Double) { add(t, "croak") }
    /// A stalled check, as the app writes it: no line while it was stuck, then `late`, and an `alive` right after it
    /// if a minute has passed since the last one (the check that wakes up finds it overdue).
    mutating func late(_ t: Double, gap: Double) {
        if fill {
            while lastAlive + 60 < t - gap {
                lastAlive += 60
                addLine(lastAlive, "alive", aliveFields(activity: activity, at: lastAlive))
            }
        }
        let wasFilling = fill
        fill = false
        add(t, "late", ["gap": "\(gap)"])
        if wasFilling, t - lastAlive >= 60 { add(t, "alive", aliveFields(activity: activity)); lastAlive = t }
        fill = wasFilling
    }
    mutating func alive(_ t: Double, activity: String? = nil, idle: Double? = nil) {
        add(t, "alive", aliveFields(activity: activity ?? self.activity, idle: idle))
    }
    mutating func drew(_ t: Double) { add(t, "drew", ["pose": "sitting"]) }
    /// The frog's picture going on for a while up to `t`: more than a stall's single burst of pictures, so the end of the log is `t`.
    mutating func drewUntil(_ t: Double) { drew(max(lastT, t - 1.5)); drew(t) }

    /// A log that has started and begun sitting at `t`.
    static func running(from t: Double = 0, fill: Bool = true, activity: String = "sitting") -> TestLog {
        var l = TestLog(); l.started(0); l.fill = fill; l.began(t, activity); return l
    }
}

/// The timings a log is checked with. Croaks are left out of most tests (their spacing has tests of its own,
/// which ask for `croaks: true`), and so is the rule that a run begins sitting, which many of them shortcut.
private func timings(speed: Double, croaks: Bool) -> Timings {
    var t = Timings.standard.spedUp(by: speed)
    if !croaks { t.croakGap = 0...1e12 }
    return t
}

private func check(_ log: TestLog, speed: Double = 1, croaks: Bool = false) -> LogReport {
    var report = LogChecker.check(log.lines, timings: timings(speed: speed, croaks: croaks))
    report.violations.removeAll { $0.contains("it always begins sitting") }
    return report
}

/// The one rule broken, or nothing. Fails with the whole list when there is more than one.
private func violations(_ log: TestLog, speed: Double = 1, croaks: Bool = false) -> [String] {
    check(log, speed: speed, croaks: croaks).violations
}

private func clean(_ log: TestLog, speed: Double = 1, sourceLocation: SourceLocation = #_sourceLocation) {
    let v = violations(log, speed: speed)
    #expect(v.isEmpty, "unexpected: \(v)", sourceLocation: sourceLocation)
}

/// `atLastLine`: the violation is on the last line added, whose number the quiet-filling lines make awkward to write down.
private func broken(_ log: TestLog, speed: Double = 1, atLastLine: Bool = false, mentioning given: [String] = [],
                    sourceLocation: SourceLocation = #_sourceLocation) {
    let words = given + (atLastLine ? ["line \(log.lines.count)"] : [])
    let v = violations(log, speed: speed)
    #expect(v.count == 1, "expected exactly one violation, got \(v)", sourceLocation: sourceLocation)
    for w in words { #expect(v.first?.contains(w) == true, "\"\(w)\" missing from \(v)", sourceLocation: sourceLocation) }
}

// MARK: The log as a whole

@Test func aCleanLogHasNoViolationsAndSaysWhatItSaw() {
    var l = TestLog.running()
    l.drew(1); l.alive(60)
    let r = check(l)
    #expect(r.violations.isEmpty)
    #expect(r.commit == "abc123")
    #expect(r.lasted == 60)
    #expect(r.napsWithInput == 0 && r.awaySleeps == 0 && r.lateChecks == 0)
}

@Test func anEmptyLogIsNotAPass() {
    #expect(LogChecker.check([], timings: .standard).violations.count == 1)
    var blank = TestLog(); blank.raw(""); blank.raw("   "); blank.raw("\n")
    #expect(check(blank).violations.count == 1)
}

@Test func aLogWithoutAStartedLineIsNotAPass() {
    var l = TestLog(); l.began(0); l.drew(1)
    broken(l, mentioning: ["started"])
    #expect(check(l).commit == nil && check(l).lasted == 0)
}

@Test func aLogWithoutABeganLineIsNotAPass() {
    var l = TestLog(); l.started(0); l.drew(1)
    broken(l, mentioning: ["began"])
    var m = TestLog(); m.started(0)
    broken(m, mentioning: ["began"])
}

@Test func aBeganLineBeforeTheLastStartedDoesNotCount() {
    var l = TestLog(); l.started(0); l.began(0); l.started(100)
    broken(l, mentioning: ["began"])
}

@Test func onlyTheLastRunIsChecked() {
    var l = TestLog.running()
    l.changed(10, "sitting", "nap", "timeUp")        // a bad first run: far too short
    l.started(5, commit: "second")                   // a second run, whose clock started over
    l.began(5)
    l.changed(305, "sitting", "laptop", "timeUp")
    let r = check(l)
    #expect(r.violations.isEmpty, "details: \(r.violations)")
    #expect(r.commit == "second")
    #expect(r.lasted == 300)                         // from the second run's started
}

@Test func violationsNameTheLineInTheWholeFile() {
    var l = TestLog(); l.raw("{\"t\":1,\"event\":\"old\"}"); l.started(0); l.began(0)
    l.changed(10, "sitting", "nap", "timeUp")        // line 4
    let v = violations(l)
    #expect(v.count == 1 && v[0].contains("line 4"), "details: \(v)")
}

@Test func nothingIsReadAsAWholeButDamagedFilesStillGetAnAnswer() {
    var l = TestLog.running()
    l.raw("{\"t\":3,\"event\":\"dr")                          // cut off mid-line
    l.raw("not json at all")
    l.raw("[1,2,3]")
    l.raw("42")
    l.raw("null")
    l.raw("{\"event\":\"drew\"}")                             // no time
    l.raw("{\"t\":\"3\",\"event\":\"drew\"}")                  // time as text
    l.raw("{\"t\":true,\"event\":\"drew\"}")                   // a yes or no is not a time
    l.raw("{\"t\":1e999,\"event\":\"drew\"}")                  // not a finite time
    l.raw("{\"t\":4}")                                        // no event
    l.raw("{\"t\":4,\"event\":7}")
    l.raw(String(repeating: "{", count: 20_000))
    l.raw("\u{0}\u{1}\u{2}\u{FFFD}")
    let v = violations(l)
    #expect(v.count == 13, "details: \(v)")                            // each bad line once, nothing else
    for n in 3...15 { #expect(v.contains { $0.contains("line \(n)") }, "line \(n) missing from \(v)") }
}

@Test func aBlankLineIsNotAProblem() {
    var l = TestLog.running()
    l.raw(""); l.raw("  "); l.drew(5)
    clean(l)
}

@Test func anUnreadableLineDoesNotHideARealViolation() {
    var l = TestLog.running()
    l.raw("garbage")
    l.changed(10, "sitting", "jumping", "timeUp")            // never possible, whatever the damaged line said
    let v = violations(l)
    #expect(v.count == 2, "details: \(v)")
    #expect(v.contains { $0.contains("line 3") } && v.contains { $0.contains("line 4") })
}

@Test func anUnreadableLineIsBlamedOnceNotForTheActivityItMayHaveCutInTwo() {
    var l = TestLog.running()
    l.raw("{\"t\":400,\"event\":\"changed\",\"from\":\"sit")    // was sitting to laptop, lost
    l.changed(900, "laptop", "nap", "timeUp")                   // 500 s after the lost line: fine, and "from" fits nothing we know
    l.changed(1300, "nap", "sitting", "timeUp")
    let v = violations(l)
    #expect(v.count == 1 && v[0].contains("line 3"), "details: \(v)")
}

@Test func theKnowledgeComesBackAfterTheNextReadableChange() {
    var l = TestLog.running()
    l.raw("garbage")
    l.changed(500, "laptop", "sitting", "timeUp")               // unknown before: not judged
    l.changed(510, "sitting", "nap", "timeUp")                  // known again: 10 s is too short
    let v = violations(l)
    #expect(v.count == 2 && v.contains { $0.contains("line \(l.lines.count)") }, "details: \(v)")
}

@Test func aChangeLineMissingAFieldIsUnreadable() {
    for dropped in ["from", "to", "reason", "idle"] {
        var f = ["from": "sitting", "to": "laptop", "reason": "timeUp", "idle": "1"]
        f.removeValue(forKey: dropped)
        var l = TestLog.running()
        l.add(5, "changed", f)
        let v = violations(l)
        #expect(v.count == 1 && v[0].contains("line 3"), "without \(dropped): \(v)")
    }
    for (key, bad) in [("from", "swimming"), ("to", "x"), ("reason", "boredom"), ("idle", "soon"), ("idle", "nan"), ("idle", "-1"), ("idle", "inf")] {
        var f = ["from": "sitting", "to": "laptop", "reason": "timeUp", "idle": "1"]
        f[key] = bad
        var l = TestLog.running()
        l.add(5, "changed", f)
        let v = violations(l)
        #expect(v.count == 1 && v[0].contains("line 3"), "\(key) = \(bad): \(v)")
    }
    var noActivity = TestLog.running(); noActivity.add(1, "began", [:])
    #expect(!violations(noActivity).isEmpty)
}

@Test func numbersInTheLogMayBeNumbersOrText() {
    var l = TestLog.running()
    l.raw("{\"t\":50,\"event\":\"changed\",\"from\":\"sitting\",\"to\":\"sitting\",\"reason\":\"macWoke\",\"idle\":12.5}")
    clean(l)
}

@Test func timeNeverRunsBackward() {
    var l = TestLog.running()
    l.drew(10); l.drew(9.5)
    broken(l, mentioning: ["line 4"])
    var same = TestLog.running(); same.drew(10); same.drew(10)
    clean(same)
}

@Test func theLogMayNotGoSilentForMoreThanSixtyTwoSeconds() {
    var ok = TestLog.running(fill: false); ok.alive(62)
    clean(ok)
    var bad = TestLog.running(fill: false); bad.alive(62.001)
    broken(bad, mentioning: ["line 3"])
    var chain = TestLog.running(fill: false); chain.alive(60); chain.alive(120); chain.alive(182.5)
    broken(chain, mentioning: ["line 5"])
}

@Test func theSilenceLimitIsInRealSecondsAtAnySpeed() {
    var ok = TestLog.running(fill: false, activity: "awaySleep"); ok.alive(62)
    clean(ok, speed: 60)
    var bad = TestLog.running(fill: false, activity: "awaySleep"); bad.alive(62.5)
    broken(bad, speed: 60)
}

@Test func aLateLineMovesTheAliveLimitByItsGapMinusTwoAndOnlyForTheNextAlive() {
    // the app stalled for 100 s right after an alive line at 30: the next alive, written by the check that wakes, may come at 160
    func log(lateAt: Double, aliveAt: Double) -> TestLog {
        var l = TestLog.running(fill: false)
        l.alive(30)
        l.late(lateAt, gap: 100)
        l.alive(aliveAt)
        return l
    }
    clean(log(lateAt: 130, aliveAt: 130))
    clean(log(lateAt: 190, aliveAt: 190))                       // 160 after the last: 62 + 98
    broken(log(lateAt: 190.001, aliveAt: 190.001), atLastLine: true)
    // the same silence with no late line at all
    var none = TestLog.running(fill: false); none.alive(30); none.alive(130)
    broken(none, atLastLine: true)
    // a late line does not excuse a later silence
    var later = log(lateAt: 130, aliveAt: 130)
    later.alive(300)
    broken(later, atLastLine: true)
    // the log ending in a silence is judged too, from the last alive line
    var ending = TestLog.running(fill: false); ending.alive(30); ending.drewUntil(92); clean(ending)
    var past = TestLog.running(fill: false); past.alive(30); past.drewUntil(92.001)
    broken(past, atLastLine: true)
}

@Test func lateChecksAreCounted() {
    var l = TestLog.running()
    l.late(3, gap: 2.5); l.late(10, gap: 3); l.late(20, gap: 9)
    #expect(check(l).lateChecks == 3)
}

@Test func aLateLineNeedsAGap() {
    var l = TestLog.running()
    l.add(5, "late", [:])
    broken(l, mentioning: ["line 3"])
    var bad = TestLog.running(); bad.add(5, "late", ["gap": "-1"])
    broken(bad, mentioning: ["line 3"])
}

// MARK: Sitting, laptop and nap: how long they last

@Test(arguments: ["sitting", "laptop", "nap"]) func anActivityMayEndByTimeUpFrom300To602Seconds(activity: String) {
    for (end, fine) in [(299.999, false), (300.0, true), (450.0, true), (602.0, true), (602.001, false), (700.0, false)] {
        var m = TestLog(); m.started(0); m.began(0, activity)
        m.changed(end, activity, activity == "laptop" ? "sitting" : "laptop", "timeUp")
        let v = violations(m)
        #expect(v.isEmpty == fine, "\(activity) ended by timeUp at \(end): \(v)")
    }
}

@Test(arguments: ["sitting", "laptop", "nap"]) func atSpeedSixtyAnActivityLastsFiveToTwelveRealSeconds(activity: String) {
    for (end, fine) in [(4.999, false), (5.0, true), (10.0, true), (11.9, true), (12.0, true), (12.1, false)] {
        var m = TestLog(); m.started(0); m.began(0, activity)
        m.changed(end, activity, activity == "laptop" ? "sitting" : "laptop", "timeUp")
        let v = violations(m, speed: 60)
        #expect(v.isEmpty == fine, "\(activity) at speed 60, timeUp at \(end): \(v)")
    }
}

@Test func theAllowanceIsRealSecondsNotScaledBySpeed() {
    var ok = TestLog(); ok.started(0); ok.began(0); ok.changed(11.9, "sitting", "laptop", "timeUp")
    clean(ok, speed: 60)
    var bad = TestLog(); bad.started(0); bad.began(0); bad.changed(12.1, "sitting", "laptop", "timeUp")
    broken(bad, speed: 60, mentioning: ["line 3"])
    // and a speed of 2: 150 to 300, plus 2
    var two = TestLog(); two.started(0); two.began(0); two.changed(302, "sitting", "laptop", "timeUp")
    clean(two, speed: 2)
    var tooLong = TestLog(); tooLong.started(0); tooLong.began(0); tooLong.changed(302.1, "sitting", "laptop", "timeUp")
    broken(tooLong, speed: 2)
    var tooShort = TestLog(); tooShort.started(0); tooShort.began(0); tooShort.changed(149.9, "sitting", "laptop", "timeUp")
    broken(tooShort, speed: 2)
}

@Test(arguments: [("sitting", "ownerAway"), ("laptop", "ownerAway"), ("nap", "ownerAway"), ("sitting", "clicked"), ("laptop", "dragBegan"), ("nap", "clicked"), ("nap", "macWoke"), ("laptop", "macWoke")])
func anActivityTooLongIsAViolationHoweverItEnded(activity: String, reason: String) {
    let to = reason == "ownerAway" ? "awaySleep" : reason == "clicked" ? "jumping" : reason == "dragBegan" ? "dragging" : "sitting"
    var l = TestLog(); l.started(0); l.began(0, activity)
    l.changed(602.001, activity, to, reason, idle: reason == "ownerAway" ? 301 : 0)
    broken(l, atLastLine: true, mentioning: [activity])
    var fine = TestLog(); fine.started(0); fine.began(0, activity)
    fine.changed(602, activity, to, reason, idle: reason == "ownerAway" ? 301 : 0)
    clean(fine)
}

@Test(arguments: ["sitting", "laptop", "nap"]) func anActivityStillGoingOnAtTheLastLineMustNotBeTooLong(activity: String) {
    var ok = TestLog(); ok.started(0); ok.began(0, activity); ok.alive(60); ok.alive(120); ok.alive(180); ok.alive(240); ok.alive(300); ok.alive(360)
    for t in stride(from: 420.0, through: 600, by: 60) { ok.alive(t) }
    ok.alive(602)
    clean(ok)
    var stuck = ok; stuck.alive(602.001)
    broken(stuck, mentioning: [activity, "still"])
}

@Test func aStuckFrogDoesNotPassEvenIfTheLogKeepsGoing() {
    var l = TestLog.running()
    var t = 0.0
    while t < 1000 { t += 60; l.alive(t) }
    let v = violations(l)
    #expect(v.count == 1 && v[0].contains("still"), "details: \(v)")
}

@Test func laterLinesThatAreNotChangesStillShowHowLongTheActivityRan() {
    var l = TestLog.running()
    l.changed(400, "sitting", "laptop", "timeUp")
    l.drewUntil(1002.001)
    broken(l, mentioning: ["laptop", "still"])
}

@Test func aSittingThatRestartsBecauseTheMacWokeIsNew() {
    var l = TestLog.running()
    l.changed(500, "sitting", "sitting", "macWoke")
    l.changed(1000, "sitting", "laptop", "timeUp")             // 500 s since the wake, not 1000 s since the start
    clean(l)
    var again = TestLog.running()
    again.changed(500, "sitting", "sitting", "macWoke")
    again.changed(1102.001, "sitting", "laptop", "timeUp")
    broken(again)
    // a restart is not a way around the lower limit either
    var early = TestLog.running()
    early.changed(500, "sitting", "sitting", "macWoke")
    early.changed(700, "sitting", "laptop", "timeUp")
    broken(early, atLastLine: true)
}

@Test func timeUpNeverPicksTheSameActivity() {
    var l = TestLog.running()
    l.changed(400, "sitting", "sitting", "timeUp")
    broken(l, atLastLine: true)
}

// MARK: The five-minute rule

@Test(arguments: ["sitting", "laptop", "nap"]) func awaySleepStartsAfter300To302SecondsWithoutInput(from: String) {
    for (idle, fine) in [(299.999, false), (300.0, true), (301.0, true), (302.0, true), (302.001, false), (400.0, false)] {
        var l = TestLog(); l.started(0); l.began(10, from)
        l.changed(450, from, "awaySleep", "ownerAway", idle: idle)
        let v = violations(l)
        #expect(v.isEmpty == fine, "from \(from) at idle \(idle): \(v)")
    }
}

@Test func atSpeedSixtyAwaySleepStartsAtFiveToSevenSeconds() {
    for (idle, fine) in [(4.999, false), (5.0, true), (6.9, true), (7.0, true), (7.001, false)] {
        var l = TestLog.running(from: 10)
        l.changed(15, "sitting", "awaySleep", "ownerAway", idle: idle)
        #expect(violations(l, speed: 60).isEmpty == fine, "idle \(idle)")
    }
}

@Test func awayCanStartAtAnyIdleIfTheAppWasOpenedWithNobodyThere() {
    // the first change after began, within the allowance of it: the frog had never seen input
    var l = TestLog.running(from: 10)
    l.changed(11, "sitting", "awaySleep", "ownerAway", idle: 86_400)
    clean(l)
    var edge = TestLog.running(from: 10)
    edge.changed(12, "sitting", "awaySleep", "ownerAway", idle: 5_000)
    clean(edge)
    // but not too small, and not a little later
    var small = TestLog.running(from: 10)
    small.changed(11, "sitting", "awaySleep", "ownerAway", idle: 299)
    broken(small)
    var late = TestLog.running(from: 10)
    late.changed(12.001, "sitting", "awaySleep", "ownerAway", idle: 5_000)
    broken(late)
    // and only for the first change
    var second = TestLog.running(from: 10)
    second.changed(11, "sitting", "sitting", "macWoke")
    second.changed(11.5, "sitting", "awaySleep", "ownerAway", idle: 5_000)
    #expect(!violations(second).isEmpty)
}

@Test func awayCanOnlyComeFromTheRoutine() {
    for (from, reason) in [("jumping", "ownerAway"), ("dragging", "ownerAway"), ("awaySleep", "ownerAway")] {
        var l = TestLog(); l.started(0); l.began(0, from)
        l.changed(400, from, "awaySleep", reason, idle: 301)
        #expect(!violations(l).isEmpty, "details: \(from)")
    }
    var wrongTo = TestLog.running()
    wrongTo.changed(400, "sitting", "laptop", "ownerAway", idle: 301)
    broken(wrongTo)
}

@Test func anAwaySleepEndsOnlyWithInputOrAMacWake() {
    func log(reason: String, to: String = "sitting", idle: Double) -> TestLog {
        var l = TestLog.running()
        l.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
        l.changed(900, "awaySleep", to, reason, idle: idle)
        return l
    }
    clean(log(reason: "ownerReturned", idle: 0.4))
    clean(log(reason: "macWoke", idle: 0))
    clean(log(reason: "clicked", to: "jumping", idle: 0))
    clean(log(reason: "dragBegan", to: "dragging", idle: 0))
    for bad in ["timeUp", "jumpEnded", "dropped", "ownerAway"] {
        #expect(!violations(log(reason: bad, idle: 0)).isEmpty, "details: \(bad)")
    }
    // returning to anything but sitting, or being woken into a jump by a wake, is wrong
    #expect(!violations(log(reason: "ownerReturned", to: "laptop", idle: 0.4)).isEmpty)
    #expect(!violations(log(reason: "macWoke", to: "jumping", idle: 0)).isEmpty)
}

@Test func awaySleepMayLastForever() {
    var l = TestLog.running()
    l.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
    var t = 300.0
    while t < 20_000 { t += 60; l.alive(t) }
    clean(l)
}

@Test func anAwaySleepMustEndWithinTwoSecondsOfInput() {
    for (idle, fine) in [(0.0, true), (1.5, true), (2.0, true), (2.001, false), (30.0, false)] {
        var l = TestLog.running()
        l.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
        l.changed(900, "awaySleep", "sitting", "ownerReturned", idle: idle)
        #expect(violations(l).isEmpty == fine, "idle \(idle): \(violations(l))")
    }
}

@Test func awayEndedByAClickMayHaveAnyIdleTimeBecauseTheClickIsTheInput() {
    var l = TestLog.running()
    l.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
    l.changed(900, "awaySleep", "jumping", "clicked", idle: 0)
    l.changed(903.2, "jumping", "sitting", "jumpEnded", idle: 3.2)
    clean(l)
}

// MARK: Naps

@Test func inputDoesNotWakeANap() {
    var l = TestLog.running()
    l.changed(400, "sitting", "nap", "timeUp")
    l.changed(450, "nap", "sitting", "ownerReturned", idle: 0.5, inputs: 3)
    broken(l, atLastLine: true, mentioning: ["nap"])
}

@Test func aNapMayEndByTimeUpOrAFiveMinuteSilenceOrTheOwnersHandOrAWake() {
    for (reason, to, idle) in [("timeUp", "sitting", 1.0), ("ownerAway", "awaySleep", 300.5), ("clicked", "jumping", 0.0),
                               ("dragBegan", "dragging", 0), ("macWoke", "sitting", 0)] {
        var k = TestLog(); k.started(0); k.began(0, "nap")
        k.changed(reason == "timeUp" ? 400 : 100, "nap", to, reason, idle: idle, inputs: 2)
        let v = violations(k)
        #expect(v.isEmpty, "\(reason): \(v)")
    }
}

@Test func aNapThatEndsWithoutAnInputCountIsUnreadable() {
    var l = TestLog(); l.started(0); l.began(0, "nap")
    l.add(400, "changed", ["from": "nap", "to": "sitting", "reason": "timeUp", "idle": "1"])
    broken(l, atLastLine: true)
    var bad = TestLog(); bad.started(0); bad.began(0, "nap")
    bad.add(400, "changed", ["from": "nap", "to": "sitting", "reason": "timeUp", "idle": "1", "inputs": "-2"])
    broken(bad, atLastLine: true)
    var word = TestLog(); word.started(0); word.began(0, "nap")
    word.add(400, "changed", ["from": "nap", "to": "sitting", "reason": "timeUp", "idle": "1", "inputs": "many"])
    broken(word, atLastLine: true)
}

@Test func napsWithInputAreCountedOnlyWhenTheyEndByTimeUpOrAwayAndHadInput() {
    var l = TestLog.running()
    l.changed(400, "sitting", "nap", "timeUp")                                   // 1: nap, input, time up: counts
    l.changed(750, "nap", "sitting", "timeUp", idle: 5, inputs: 4)
    l.changed(1100, "sitting", "nap", "timeUp")                                  // 2: nap, no input, time up: no
    l.changed(1500, "nap", "laptop", "timeUp", idle: 5, inputs: 0)
    l.changed(1900, "laptop", "nap", "timeUp")                                   // 3: input, time up: counts
    l.changed(2300, "nap", "sitting", "timeUp", idle: 5, inputs: 1)
    l.changed(2700, "sitting", "nap", "timeUp")                                  // 4: input, ends by a click: no
    l.changed(2800, "nap", "jumping", "clicked", idle: 0, inputs: 9)
    l.changed(2803.2, "jumping", "sitting", "jumpEnded", idle: 3.2)
    l.changed(3110, "sitting", "nap", "timeUp")                                  // 5: input, then away sleep: counts
    l.changed(3411, "nap", "awaySleep", "ownerAway", idle: 300.5, inputs: 2)
    let r = check(l)
    #expect(r.violations.isEmpty, "details: \(r.violations)")
    #expect(r.napsWithInput == 3)
}

@Test func awaySleepsCountedAreThoseThatBeganAndEndedByTheOwnerReturning() {
    var l = TestLog.running()
    l.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300.5)             // 1: returns
    l.changed(900, "awaySleep", "sitting", "ownerReturned", idle: 0.2)
    l.changed(1200, "sitting", "awaySleep", "ownerAway", idle: 300.5)            // ended by a wake: no
    l.changed(1300, "awaySleep", "sitting", "macWoke", idle: 0)
    l.changed(1600, "sitting", "awaySleep", "ownerAway", idle: 300)              // 2: returns
    l.changed(1700, "awaySleep", "sitting", "ownerReturned", idle: 1)
    l.changed(2000, "sitting", "awaySleep", "ownerAway", idle: 300)              // ended by a click: no
    l.changed(2100, "awaySleep", "jumping", "clicked", idle: 0)
    l.changed(2103.2, "jumping", "sitting", "jumpEnded", idle: 3.2)
    l.changed(2500, "sitting", "awaySleep", "ownerAway", idle: 300)              // never ends: no
    let r = check(l)
    #expect(r.violations.isEmpty, "details: \(r.violations)")
    #expect(r.awaySleeps == 2)
}

@Test func theReportSaysItCountsAwaySleepsEndedByTheOwnersReturn() {
    var l = TestLog.running()
    l.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300.5)             // ended by input: counted
    l.changed(900, "awaySleep", "sitting", "ownerReturned", idle: 0.2)
    l.changed(1200, "sitting", "awaySleep", "ownerAway", idle: 300.5)            // ended by the Mac waking: not counted
    l.changed(1300, "awaySleep", "sitting", "macWoke", idle: 0)
    let r = check(l)
    #expect(r.violations.isEmpty, "details: \(r.violations)")
    #expect(r.awaySleeps == 1)
    let lines = r.summary.components(separatedBy: "\n")
    #expect(lines.contains("Away sleeps ended by the owner's return: 1"), "details: \(lines)")
    #expect(!lines.contains { $0.hasPrefix("Away sleeps:") }, "details: \(lines)")
}

@Test func anAwaySleepWhoseStartWasLostIsNotCountedButItsEndIsStillChecked() {
    var l = TestLog.running()
    l.raw("lost")
    l.changed(900, "awaySleep", "sitting", "ownerReturned", idle: 0.2)
    let r = check(l)
    #expect(r.awaySleeps == 0 && r.violations.count == 1)
}

@Test func aNapThatBecomesAnAwaySleepIsOneNapAndOneAwaySleep() {
    var l = TestLog.running()
    l.changed(400, "sitting", "nap", "timeUp")
    l.changed(700, "nap", "awaySleep", "ownerAway", idle: 300.4, inputs: 0)      // 300 s of silence in the middle of a nap
    l.changed(1300, "awaySleep", "sitting", "ownerReturned", idle: 0.7)
    let r = check(l)
    #expect(r.violations.isEmpty, "details: \(r.violations)")
    #expect(r.awaySleeps == 1 && r.napsWithInput == 0)
}

// MARK: Jumps and drags

@Test func aJumpComesFromAClickAndEndsAfterThreePointTwoSeconds() {
    var ok = TestLog.running()
    ok.changed(100, "sitting", "jumping", "clicked")
    ok.changed(103.2, "jumping", "sitting", "jumpEnded", idle: 3.2)
    clean(ok)
    for (length, fine) in [(3.199, false), (3.2, true), (4.5, true), (5.2, true), (5.201, false)] {
        var l = TestLog.running()
        l.changed(100, "sitting", "jumping", "clicked")
        l.changed(100 + length, "jumping", "sitting", "jumpEnded", idle: length)
        #expect(violations(l).isEmpty == fine, "a jump of \(length): \(violations(l))")
    }
}

@Test func aJumpNotCausedByAClickIsAViolation() {
    for reason in ["timeUp", "ownerAway", "ownerReturned", "jumpEnded", "dragBegan", "dropped", "macWoke"] {
        var l = TestLog.running()
        l.changed(400, "sitting", "jumping", reason)
        #expect(!violations(l).isEmpty, "details: \(reason)")
    }
    var fromJump = TestLog.running()
    fromJump.changed(100, "sitting", "jumping", "clicked")
    fromJump.changed(101, "jumping", "jumping", "clicked")
    #expect(!violations(fromJump).isEmpty)
}

@Test func aJumpEndsOnlyWhenItIsOver() {
    for (reason, to) in [("timeUp", "sitting"), ("clicked", "jumping"), ("macWoke", "sitting"), ("ownerAway", "awaySleep"), ("dragBegan", "dragging")] {
        var l = TestLog.running()
        l.changed(100, "sitting", "jumping", "clicked")
        l.changed(103.5, "jumping", to, reason, idle: 301)
        #expect(!violations(l).isEmpty, "details: \(reason)")
    }
    var wrongTo = TestLog.running()
    wrongTo.changed(100, "sitting", "jumping", "clicked")
    wrongTo.changed(103.2, "jumping", "laptop", "jumpEnded")
    #expect(!violations(wrongTo).isEmpty)
}

@Test func aJumpStillGoingOnAtTheLastLineIsAViolationWhenItIsTooLong() {
    var l = TestLog.running()
    l.changed(100, "sitting", "jumping", "clicked")
    var longer = l
    l.drewUntil(105.2)
    clean(l)
    longer.drewUntil(105.201)
    l = longer
    broken(l, mentioning: ["jumping", "still"])
}

@Test func aDragBeginsWithTheHandAndEndsWithADrop() {
    var ok = TestLog.running()
    ok.changed(100, "sitting", "dragging", "dragBegan")
    ok.changed(7000, "dragging", "sitting", "dropped")             // a drag may last as long as the owner likes
    clean(ok)
    var begin = TestLog.running(); begin.changed(100, "sitting", "dragging", "timeUp")
    #expect(!violations(begin).isEmpty)
    var end = TestLog.running()
    end.changed(100, "sitting", "dragging", "dragBegan")
    end.changed(200, "dragging", "sitting", "timeUp")
    #expect(!violations(end).isEmpty)
    var away = TestLog.running()
    away.changed(100, "sitting", "dragging", "dragBegan")
    away.changed(500, "dragging", "awaySleep", "ownerAway", idle: 400)
    #expect(!violations(away).isEmpty)
}

@Test func aDropOnlyFollowsADrag() {
    var l = TestLog.running()
    l.changed(100, "sitting", "sitting", "dropped")
    #expect(!violations(l).isEmpty)
}

@Test func aMacWakeOnlyMakesTheFrogSit() {
    for from in ["sitting", "laptop", "nap", "awaySleep"] {
        var l = TestLog(); l.started(0); l.began(0, from)
        l.changed(11, from, "sitting", "macWoke", idle: 0)
        clean(l)
    }
    var toLaptop = TestLog.running(); toLaptop.changed(400, "sitting", "laptop", "macWoke")
    #expect(!violations(toLaptop).isEmpty)
    var fromJump = TestLog.running()
    fromJump.changed(100, "sitting", "jumping", "clicked")
    fromJump.changed(101, "jumping", "sitting", "macWoke")
    #expect(!violations(fromJump).isEmpty)
}

@Test func theFromMustBeWhatTheFrogWasDoing() {
    var l = TestLog.running()
    l.changed(400, "laptop", "nap", "timeUp")
    broken(l, atLastLine: true, mentioning: ["laptop", "sitting"])
    var chain = TestLog.running()
    chain.changed(400, "sitting", "laptop", "timeUp")
    chain.changed(800, "sitting", "nap", "timeUp")
    broken(chain, atLastLine: true)
}

@Test func aChangeBeforeBeganIsAViolation() {
    var l = TestLog(); l.started(0); l.changed(400, "sitting", "laptop", "timeUp")
    #expect(!violations(l).isEmpty)
}

@Test func aSecondBeganIsAViolation() {
    var l = TestLog.running(); l.began(5)
    broken(l, mentioning: ["line 3", "began"])
}

// MARK: Croaks

@Test func aCroakIsFineWhenSittingOrAtTheLaptopAndWrongAsleepOrInTheAir() {
    var ok = TestLog.running()
    ok.croak(10)
    ok.changed(400, "sitting", "laptop", "timeUp")
    ok.croak(450)
    clean(ok)
    for (to, reason) in [("nap", "timeUp"), ("jumping", "clicked"), ("dragging", "dragBegan")] {
        var l = TestLog.running()
        l.changed(400, "sitting", to, reason)
        l.croak(401)
        broken(l, atLastLine: true, mentioning: ["croak"])
    }
    var away = TestLog.running()
    away.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
    away.croak(301)
    broken(away, atLastLine: true, mentioning: ["croak"])
}

@Test func aCroakInTheSameCheckThatWakesTheFrogIsFine() {
    var l = TestLog.running()
    l.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
    l.changed(900, "awaySleep", "sitting", "ownerReturned", idle: 0.5)
    l.croak(900)
    clean(l)
}

@Test func aCroakBeforeBeganIsNotJudged() {
    var l = TestLog.running(); l.croak(0)
    clean(l)
}

// MARK: Late checks

@Test func aLateLineMovesTheUpperLimitOfTheActivityItFellInByTheGapMinusTwo() {
    // a 10 s gap: 8 s more, so up to 610 s
    func sitting(endingAt end: Double, late gap: Double?) -> [String] {
        var l = TestLog.running()
        if let gap { l.late(end - 1, gap: gap) }
        l.changed(end, "sitting", "laptop", "timeUp")
        return violations(l)
    }
    #expect(sitting(endingAt: 610, late: 10).isEmpty)
    #expect(!sitting(endingAt: 610.001, late: 10).isEmpty)
    #expect(!sitting(endingAt: 610, late: nil).isEmpty)
    #expect(sitting(endingAt: 603, late: 3).isEmpty)                  // 1 s more
    #expect(!sitting(endingAt: 603.001, late: 3).isEmpty)
    #expect(!sitting(endingAt: 602.001, late: 2).isEmpty)             // a gap of 2 is no lateness at all
    #expect(!sitting(endingAt: 602.001, late: 1).isEmpty)
}

@Test func aLateLineMovesNothingForTheActivityAfterIt() {
    var l = TestLog.running()
    l.late(399, gap: 10)
    l.changed(400, "sitting", "laptop", "timeUp")
    l.changed(1008, "laptop", "nap", "timeUp")                        // 608 s: the new activity has no extra time
    broken(l, atLastLine: true, mentioning: ["laptop"])
}

@Test func aLateLineNeverMovesALowerLimit() {
    var l = TestLog.running()
    l.late(298, gap: 10)
    l.changed(299, "sitting", "laptop", "timeUp")
    broken(l, atLastLine: true)
}

@Test func severalLateLinesCountTheLargestNotTheSum() {
    func log(endingAt end: Double) -> [String] {
        var l = TestLog.running()
        l.late(100, gap: 10); l.late(200, gap: 6); l.late(300, gap: 5)
        l.changed(end, "sitting", "laptop", "timeUp")
        return violations(l)
    }
    #expect(log(endingAt: 610).isEmpty)                  // the 10 s gap: 8 s
    #expect(!log(endingAt: 610.001).isEmpty)             // not 8 + 4 + 3
}

@Test func lateLinesInTheSameActivityStillEndItsExtraTimeAtItsChange() {
    var l = TestLog.running()
    l.late(100, gap: 10)
    l.changed(400, "sitting", "laptop", "macWoke")      // not a timeUp: just a restart
    l.changed(1007, "laptop", "nap", "timeUp")          // 607 s: no extra time any more
    #expect(!violations(l).isEmpty)
}

@Test func aLateLineMovesTheLimitForAwaySleepStartAndEnd() {
    // start: a late line written just before the change that starts the away sleep
    func start(idle: Double, gap: Double?) -> Bool {
        var l = TestLog.running(from: 10)
        l.changed(11, "sitting", "sitting", "macWoke")
        if let gap { l.late(400, gap: gap) }
        l.changed(400, "sitting", "awaySleep", "ownerAway", idle: idle)
        return violations(l).isEmpty
    }
    #expect(start(idle: 310, gap: 10))
    #expect(!start(idle: 310.001, gap: 10))
    #expect(!start(idle: 310, gap: nil))
    func end(idle: Double, gap: Double?) -> Bool {
        var l = TestLog.running()
        l.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
        if let gap { l.late(899, gap: gap) }
        l.changed(900, "awaySleep", "sitting", "ownerReturned", idle: idle)
        return violations(l).isEmpty
    }
    #expect(end(idle: 10, gap: 10))
    #expect(!end(idle: 10.001, gap: 10))
    #expect(!end(idle: 10, gap: nil))
    // a late line during the away sleep does not move the start of the next one
    var l = TestLog.running()
    l.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
    l.late(500, gap: 50)
    l.changed(900, "awaySleep", "sitting", "ownerReturned", idle: 0.5)
    l.changed(1300, "sitting", "awaySleep", "ownerAway", idle: 310)
    #expect(!violations(l).isEmpty)
}

@Test func aLateLineMovesTheLimitOfAJump() {
    var l = TestLog.running()
    l.changed(100, "sitting", "jumping", "clicked")
    l.late(110, gap: 10)
    l.changed(113.2, "jumping", "sitting", "jumpEnded", idle: 13.2)     // 5.2 + 8 = 13.2
    clean(l)
    var more = TestLog.running()
    more.changed(100, "sitting", "jumping", "clicked")
    more.late(110, gap: 10)
    more.changed(113.201, "jumping", "sitting", "jumpEnded", idle: 13.2)
    broken(more)
}

@Test func aLateLineExcusesNoReason() {
    var l = TestLog.running()
    l.changed(400, "sitting", "nap", "timeUp")
    l.late(430, gap: 30)
    l.changed(450, "nap", "sitting", "ownerReturned", idle: 0.5, inputs: 3)      // input does not wake a nap, late or not
    broken(l, mentioning: ["nap"])
    var jump = TestLog.running()
    jump.late(10, gap: 10)
    jump.changed(11, "sitting", "jumping", "timeUp")
    #expect(!violations(jump).isEmpty)
    var away = TestLog.running()
    away.late(100, gap: 90)
    away.changed(101, "sitting", "awaySleep", "ownerAway", idle: 100)             // too early, late or not
    broken(away)
    var wrongEnd = TestLog.running()
    wrongEnd.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
    wrongEnd.late(600, gap: 100)
    wrongEnd.changed(601, "awaySleep", "sitting", "timeUp", idle: 300)
    #expect(violations(wrongEnd).contains { $0.contains("timeUp") })
}

// MARK: Never crash

@Test func anyBytesWhatsoeverGetAnAnswer() {
    var rng = Seeded(seed: 99)
    var lines: [String] = []
    let pieces = ["{", "}", "\"t\"", "\"event\"", ":", ",", "1", "-1", "1e400", "nan", "\"changed\"", "\"began\"", "\"started\"",
                  "\"late\"", "\"from\"", "\"sitting\"", "\"nap\"", "null", "true", "[", "]", "\"", "\\", "\u{0}", "é", "🐸", " "]
    for _ in 0..<3000 {
        var s = ""
        for _ in 0..<(Int(rng.next() % 12) + 1) { s += pieces[Int(rng.next() % UInt64(pieces.count))] }
        lines.append(s)
    }
    lines.append(contentsOf: [String(repeating: "[", count: 200_000), String(repeating: "x", count: 1_000_000)])
    let report = LogChecker.check(lines, timings: .standard)
    #expect(!report.violations.isEmpty)
    for speed in [1e-9, 0.5, 60, 1e9] { _ = LogChecker.check(lines, timings: Timings.standard.spedUp(by: speed)) }
}

@Test func extremeButReadableNumbersAreJudgedNotTrusted() {
    var l = TestLog.running()
    l.add(1e300, "drew")
    l.add(-1e300, "drew")
    #expect(!violations(l).isEmpty)
    var big = TestLog.running()
    big.changed(1e300, "sitting", "laptop", "timeUp")
    #expect(!violations(big).isEmpty)
    var idle = TestLog.running(from: 10)
    idle.changed(11, "sitting", "awaySleep", "ownerAway", idle: 1e300)
    clean(idle)                                             // opened with nobody there: any idle time
    var late = TestLog.running()
    late.late(5, gap: 1e300)
    late.changed(1e200, "sitting", "laptop", "timeUp")      // an enormous gap excuses nothing it cannot cover
    _ = violations(late)
}

private struct Seeded {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 { state = state &* 6364136223846793005 &+ 1442695040888963407; return state >> 33 }
}

// MARK: Fix round 1: logs that used to fool the checker

/// The checker as the app uses it, with nothing left out or ignored.
private func strict(_ log: TestLog, speed: Double = 1) -> LogReport {
    LogChecker.check(log.lines, timings: Timings.standard.spedUp(by: speed))
}

@Test func aFrogWhoseChecksDiedInAwaySleepDoesNotPassBecauseItsAnimationKeepsWriting() {
    // T8-I2: away at 301 s, then only `drew` lines (the sleeping animation) for two hours, no alive line
    var l = TestLog.running(fill: false)
    l.alive(60); l.alive(120); l.alive(180); l.alive(240); l.alive(300)
    l.changed(301, "sitting", "awaySleep", "ownerAway", idle: 301)
    var t = 302.0
    while t <= 7201 { l.drew(t); t += 1.7 }
    let v = strict(l).violations
    #expect(!v.isEmpty && v.contains { $0.contains("alive") }, "details: \(v)")
}

@Test func aliveLinesMustBeSixtyTwoSecondsApartFromBeganToTheEnd() {
    var ok = TestLog.running(fill: false); ok.alive(62); ok.alive(124); ok.drewUntil(186)
    #expect(strict(ok).violations.isEmpty, "details: \(strict(ok).violations)")
    var first = TestLog.running(fill: false); first.alive(62.001)
    #expect(strict(first).violations.count == 1)                    // began to the first
    var last = TestLog.running(fill: false); last.alive(30); last.drewUntil(92.001)
    #expect(strict(last).violations.count == 1)                     // the last alive to the end of the log
    var between = TestLog.running(fill: false); between.alive(30); between.alive(92.001)
    #expect(strict(between).violations.count == 1)
    var none = TestLog.running(fill: false); none.drewUntil(200)
    #expect(strict(none).violations.count == 1)                     // never an alive line at all
}

@Test func aFewPicturesAtOneMomentAfterALongSilenceAreWhatAStallLeavesAndProveNothingAboutTheStall() {
    // the app was stuck, then its picture timer ran just before it was quit, ahead of the next check
    var stall = TestLog.running(fill: false)
    stall.alive(30)
    stall.drew(500); stall.drew(500); stall.drew(500)
    #expect(strict(stall).violations.isEmpty, "details: \(strict(stall).violations)")
    var one = TestLog.running(fill: false)
    one.alive(30); one.drew(500)
    #expect(strict(one).violations.isEmpty)
    // but the frog's animation going on without its checks leaves a picture every second or two, and is the I2 frog
    var dead = TestLog.running(fill: false)
    dead.alive(30)
    var t = 31.0
    while t <= 500 { dead.drew(t); t += 1.7 }
    #expect(strict(dead).violations.count == 1)
    // very many pictures at one moment are not a stall's leftovers either
    var many = TestLog.running(fill: false)
    many.alive(30)
    for _ in 0..<6 { many.drew(500) }
    #expect(strict(many).violations.count == 1)
    // and a check line in the end is evidence in itself
    var checked = TestLog.running(fill: false)
    checked.alive(30)
    checked.late(500, gap: 400)
    #expect(strict(checked).violations.count == 1)         // late said 400 s, so the frog's alive limit moved: 62 + 398; the log ends 470 s after the alive
}

@Test func anAliveLineLimitMovesOnlyByALateLine() {
    var l = TestLog.running(fill: false)
    l.alive(30)
    l.late(50, gap: 20)                                              // moves it by 18 s: up to 80 s after the alive at 30
    l.alive(110)
    #expect(strict(l).violations.isEmpty, "details: \(strict(l).violations)")
    var more = TestLog.running(fill: false)
    more.alive(30); more.late(50, gap: 20); more.alive(110.001)
    #expect(strict(more).violations.count == 1)
}

@Test func aFrogThatIgnoresTheFiveMinuteRuleDoesNotPass() {
    // T8-I3: two hours of sitting, laptop and nap with idle climbing into the thousands
    var l = TestLog.running()
    var t = 0.0, idle = 0.0
    let order = ["sitting", "laptop", "nap"]
    var at = 0
    while t < 7200 {
        t += 400; idle += 400
        let from = order[at % 3], to = order[(at + 1) % 3]
        l.changed(t, from, to, "timeUp", idle: idle)
        at += 1
    }
    let v = strict(l).violations
    #expect(v.contains { $0.contains("without input") && $0.contains("time was up") }, "details: \(v.prefix(3))")
    // one timeUp change with idle at or above awayAfter is enough
    var one = TestLog.running()
    one.changed(400, "sitting", "laptop", "timeUp", idle: 300)
    #expect(strict(one).violations.count == 1)
    var below = TestLog.running()
    below.changed(400, "sitting", "laptop", "timeUp", idle: 299.999)
    #expect(strict(below).violations.isEmpty)
    var fast = TestLog.running(from: 0)
    fast.changed(8, "sitting", "laptop", "timeUp", idle: 5)
    #expect(strict(fast, speed: 60).violations.count == 1)
}

@Test func anAliveLineMustSayWhereTheFrogIsAndWhatTheRuleThenRequires() {
    func alive(_ activity: String, _ idle: Double, speed: Double = 1, inLog log: String = "sitting") -> [String] {
        var l = TestLog.running(fill: false)
        if log == "awaySleep" { l.changed(5, "sitting", "awaySleep", "ownerAway", idle: speed == 1 ? 301 : 5.5) }
        l.alive(10, activity: activity, idle: idle)
        return strict(l, speed: speed).violations
    }
    #expect(alive("sitting", 299.9).isEmpty)
    #expect(alive("sitting", 300).count == 1)                         // awake with idle at the limit
    #expect(alive("sitting", 5000).count == 1)
    #expect(alive("sitting", 5, speed: 60).count == 1)
    #expect(alive("sitting", 4.9, speed: 60).isEmpty)
    #expect(alive("awaySleep", 400, inLog: "awaySleep").isEmpty)
    #expect(!alive("awaySleep", 299.9, inLog: "awaySleep").isEmpty)  // asleep, but the rule says to be awake
    #expect(alive("laptop", 1).count == 1)                            // the log says sitting
    #expect(alive("awaySleep", 400).count >= 1)                       // the log says sitting
    var bad = TestLog.running(fill: false)
    bad.add(10, "alive", ["activity": "swimming", "idle": "1"])
    #expect(strict(bad).violations.count == 1)
    var noIdle = TestLog.running(fill: false)
    noIdle.add(10, "alive", ["activity": "sitting"])
    #expect(strict(noIdle).violations.count == 1)
}

@Test func theFiveMinuteRuleWaitsOneCheckAfterAJumpEndsAndNoLonger() {
    // the check that ended a jump may find idle past the limit with the frog sitting: the rule acts at the next check
    func log(aliveAt: Double) -> [String] {
        var l = TestLog.running(fill: false)
        l.alive(60); l.alive(120); l.alive(180); l.alive(240); l.alive(300); l.alive(360)
        l.changed(400, "sitting", "jumping", "clicked", idle: 0)
        l.changed(403.2, "jumping", "sitting", "jumpEnded", idle: 3.2)
        l.alive(aliveAt, activity: "sitting", idle: 3.2)
        return strict(l).violations
    }
    #expect(log(aliveAt: 403.2).isEmpty)
    // a stall in the jump: the owner clicked 301 s ago, nobody since
    var stalled = TestLog.running(fill: false)
    for t in stride(from: 60.0, through: 300, by: 60) { stalled.alive(t) }
    stalled.changed(310, "sitting", "jumping", "clicked", idle: 0)
    stalled.late(611, gap: 300.5)
    stalled.changed(611, "jumping", "sitting", "jumpEnded", idle: 301)
    stalled.alive(611, activity: "sitting", idle: 301)               // the same check: exempt
    #expect(strict(stalled).violations.isEmpty, "details: \(strict(stalled).violations)")
    var next = stalled
    next.alive(612, activity: "sitting", idle: 302)                  // the next check: it must be asleep
    #expect(strict(next).violations.count == 1)
}

@Test func anImpossibleLateLineExcusesNothing() {
    // T8-I4: one late line at 90 s claiming 100 000 s, then two hours of sitting
    var l = TestLog.running(fill: false)
    l.alive(60)
    l.late(90, gap: 100_000)
    var t = 90.0
    while t < 7200 { t += 60; l.alive(t) }
    let v = strict(l).violations
    #expect(v.contains { $0.contains("late") && $0.contains("since the last line a check writes") }, "details: \(v)")
    #expect(v.contains { $0.contains("still sitting") }, "it excused the stuck frog: \(v)")
    #expect(strict(l).lateChecks == 0)
}

@Test func aLateGapMayBeAsLongAsTheTimeSinceTheLastCheckLine() {
    var ok = TestLog.running(fill: false)
    ok.alive(30); ok.late(130, gap: 100); ok.alive(130)
    #expect(strict(ok).violations.isEmpty)
    var over = TestLog.running(fill: false)
    over.alive(30); over.late(130, gap: 100.001); over.alive(130)
    #expect(strict(over).violations.contains { $0.contains("since the last line a check writes") })
    var fromBegan = TestLog.running(fill: false)
    fromBegan.late(50, gap: 50); fromBegan.alive(50)
    #expect(strict(fromBegan).violations.isEmpty)
    var overBegan = TestLog.running(fill: false)
    overBegan.late(50, gap: 50.001); overBegan.alive(50)
    #expect(strict(overBegan).violations.count == 1)
    // a click or a wake in the middle of a stall writes one late line and the check after it a longer one over the
    // same stretch: both are measured from the last alive line (or began), not from each other
    var twice = TestLog.running(fill: false)
    twice.late(40, gap: 40); twice.late(60, gap: 60)
    #expect(strict(twice).violations.isEmpty, "details: \(strict(twice).violations)")
    var tooLong = TestLog.running(fill: false)
    tooLong.late(40, gap: 40); tooLong.late(60, gap: 60.001)
    #expect(strict(tooLong).violations.contains { $0.contains("line 4") })
}

@Test(arguments: ["nap", "jumping", "awaySleep", "laptop", "dragging"])
func aRunThatDoesNotBeginSittingIsAViolation(activity: String) {
    var l = TestLog(); l.started(0); l.began(0, activity)
    let v = strict(l).violations
    #expect(v.count == 1 && v[0].contains("always begins sitting"), "details: \(v)")
    var ok = TestLog(); ok.started(0); ok.began(0, "sitting")
    #expect(strict(ok).violations.isEmpty)
}

@Test func anUnknownEventIsAViolation() {
    var l = TestLog.running()
    l.add(5, "teleported", ["x": "1"])
    let v = strict(l).violations
    #expect(v.count == 1 && v[0].contains("teleported") && v[0].contains("line 3"), "details: \(v)")
    // every event the app writes is known
    var all = TestLog.running()
    all.drew(1); all.add(1, "window", ["x": "1", "y": "1", "w": "1", "h": "1"]); all.add(1, "becameActive")
    #expect(strict(all).violations.isEmpty)
}

@Test func theLogsSpeedIsInTheReportAndMayBeNumberOrText() {
    var l = TestLog(); l.started(0); l.began(0)
    #expect(strict(l).speed == 1)
    var text = TestLog(); text.add(0, "started", ["commit": "c", "speed": "60.0"]); text.began(0)
    #expect(strict(text).speed == 60)
    var num = TestLog(); num.raw("{\"t\":0,\"event\":\"started\",\"speed\":0.5}"); num.began(0)
    #expect(strict(num).speed == 0.5)
    var none = TestLog(); none.add(0, "started", [:]); none.began(0)
    #expect(strict(none).speed == nil)
    var bad = TestLog(); bad.add(0, "started", ["speed": "fast"]); bad.began(0)
    #expect(strict(bad).speed == nil)
}

@Test func anAwaySleepCannotClaimMoreIdleTimeThanHasPassedSinceTheOwnersHand() {
    // T8-M5: a click 10 s ago, then an away sleep claiming 301 s
    func log(_ awayAt: Double, idle: Double) -> TestLog {
        var l = TestLog.running()
        l.changed(500, "sitting", "jumping", "clicked", idle: 0)
        l.changed(503.2, "jumping", "sitting", "jumpEnded", idle: 3.2)
        l.changed(awayAt, "sitting", "awaySleep", "ownerAway", idle: idle)
        return l
    }
    let v = check(log(510, idle: 301)).violations
    #expect(v.contains { $0.contains("last click, drag or wake") }, "details: \(v)")
    // what is true passes: 300 s after the click
    #expect(check(log(800.5, idle: 300.5)).violations.isEmpty, "details: \(check(log(800.5, idle: 300.5)).violations)")
    #expect(!check(log(800.5, idle: 300.6)).violations.isEmpty)
    // a wake and a drag count as the owner's hand too
    for (reason, to) in [("macWoke", "sitting"), ("dragBegan", "dragging")] {
        var h = TestLog.running()
        h.changed(500, "sitting", to, reason, idle: 0)
        if to == "dragging" { h.changed(502, "dragging", "sitting", "dropped", idle: 0) }
        h.changed(600, "sitting", "awaySleep", "ownerAway", idle: 301)
        #expect(!check(h).violations.isEmpty, "details: \(reason)")
    }
}

@Test func aJumpThatEndedLateLeavesTheNextAwaySleepLateByThatMuchAndNoMore() {
    // T8-M8, at speed 60 (away after 5 s): a click, a stall of 30 s inside the jump, then away at a check after it ends
    func log(awayAt: Double, idle: Double) -> TestLog {
        var l = TestLog.running(fill: false)
        l.alive(5)
        l.changed(8, "sitting", "jumping", "clicked", idle: 0)
        l.late(38, gap: 30)
        l.changed(38, "jumping", "sitting", "jumpEnded", idle: 30)
        l.alive(38, activity: "sitting", idle: 30)
        l.changed(awayAt, "sitting", "awaySleep", "ownerAway", idle: idle)
        return l
    }
    #expect(check(log(awayAt: 39, idle: 31), speed: 60).violations.isEmpty, "details: \(check(log(awayAt: 39, idle: 31), speed: 60).violations)")
    // the sitting after the jump gets 26.8 s (30 s minus the jump's own 3.2 s) on top of 5 + 2, so 33.8 s of idle at most
    #expect(check(log(awayAt: 41.8, idle: 33.8), speed: 60).violations.isEmpty)
    #expect(!check(log(awayAt: 41.9, idle: 33.9), speed: 60).violations.isEmpty)
}

@Test func anAwaySleepOpenedWithNobodyThereMayStartAtAnyIdleEvenIfTheFirstCheckWasLate() {
    // T8-M7: the first check came 5 s after the start, with a late line before it
    var l = TestLog.running(fill: false)
    l.late(5, gap: 5)
    l.changed(5, "sitting", "awaySleep", "ownerAway", idle: 86_400)
    l.alive(5, activity: "awaySleep", idle: 86_400)
    #expect(strict(l).violations.isEmpty, "details: \(strict(l).violations)")
    // without the late line it is still a violation
    var plain = TestLog.running(fill: false)
    plain.changed(5, "sitting", "awaySleep", "ownerAway", idle: 86_400)
    #expect(strict(plain).violations.count == 1)
    // and the window grows by the lateness, not more
    var over = TestLog.running(fill: false)
    over.late(5, gap: 5)
    over.changed(5.001 + 3, "sitting", "awaySleep", "ownerAway", idle: 86_400)
    #expect(strict(over).violations.count == 1)
}

// MARK: Croaks

private func croakLog(sitting: Double = 0, croaksAt: [Double], end: Double) -> TestLog {
    var l = TestLog.running()
    for c in croaksAt { l.croak(c) }
    l.drewUntil(end)
    return l
}

@Test func croaksLessThanTheLowerLimitOfAwakeTimeApartAreViolations() {
    // T8-M2: a croak every second
    var l = TestLog.running()
    for t in 1...100 { l.croak(Double(t)) }
    let v = check(l, croaks: true).violations
    #expect(v.count == 100 && v.allSatisfy { $0.contains("croaked after only") }, "details: \(v.count)")
    #expect(check(croakLog(croaksAt: [300], end: 301), croaks: true).violations.isEmpty)
    #expect(check(croakLog(croaksAt: [299.999], end: 301), croaks: true).violations.count == 1)
    // and the next is measured from the one before
    #expect(check(croakLog(croaksAt: [300, 599.999], end: 601), croaks: true).violations.count == 1)
    #expect(check(croakLog(croaksAt: [300, 600], end: 601), croaks: true).violations.isEmpty)
}

@Test func anAwakeStretchWithoutACroakLongerThanTheUpperLimitPlusTheAllowanceIsAViolation() {
    func count(_ l: TestLog) -> Int { check(l, croaks: true).violations.filter { $0.contains("without a croak") }.count }
    #expect(check(croakLog(croaksAt: [], end: 602), croaks: true).violations.isEmpty)
    #expect(count(croakLog(croaksAt: [], end: 602.001)) == 1)
    // a croak at the very end of the limit is fine, and the next stretch starts again from it
    var l = TestLog.running()
    l.changed(600, "sitting", "laptop", "timeUp", idle: 1)
    l.croak(602)
    l.changed(1100, "laptop", "sitting", "timeUp", idle: 1)
    l.croak(1204)
    #expect(check(l, croaks: true).violations.isEmpty, "details: \(check(l, croaks: true).violations)")
    // a stuck frog is reported once, not once a line
    var long = TestLog.running()
    long.drewUntil(5000)
    #expect(count(long) == 1)
}

@Test func theCroakCountIsAwakeTimeAndNeitherSleepCounts() {
    // 300 s awake, a 400 s nap, a croak 1 s after waking: 301 s awake in all
    var ok = TestLog.running()
    ok.changed(300, "sitting", "nap", "timeUp")
    ok.changed(700, "nap", "sitting", "timeUp", idle: 1, inputs: 0)
    ok.croak(701)
    #expect(check(ok, croaks: true).violations.isEmpty, "details: \(check(ok, croaks: true).violations)")
    var tooSoon = TestLog.running()
    tooSoon.changed(300, "sitting", "nap", "timeUp")
    tooSoon.changed(700, "nap", "sitting", "timeUp", idle: 1, inputs: 0)
    tooSoon.croak(699.9)                                             // asleep: croaking is wrong anyway
    #expect(!check(tooSoon, croaks: true).violations.isEmpty)
    // 100 s awake, then a long away sleep, then 100 s more: 200 s is too soon however long ago it began
    var early = TestLog.running()
    early.changed(100, "sitting", "awaySleep", "ownerAway", idle: 300)
    early.changed(900, "awaySleep", "sitting", "macWoke", idle: 0)
    early.croak(1000)
    let v = check(early, croaks: true).violations
    #expect(v.contains { $0.contains("croaked after only 200") }, "details: \(v)")
    // and the same stretch counted with the sleep wrongly included would have passed (1000 s)
    var enough = early
    enough.croak(1301)
    #expect(check(enough, croaks: true).violations.count == v.count)   // the second croak, 301 s later, is fine
}

@Test func aCroakDueDuringAJumpMayWaitUntilItIsOver() {
    // 601 s awake would be too long, but 5 s of it were a jump: a croak due then waits
    var l = TestLog.running()
    l.changed(300, "sitting", "jumping", "clicked", idle: 0)
    l.changed(303.2, "jumping", "sitting", "jumpEnded", idle: 3.2)
    l.drewUntil(602)
    #expect(check(l, croaks: true).violations.isEmpty)
    var drag = TestLog.running()
    drag.changed(100, "sitting", "dragging", "dragBegan", idle: 0)
    drag.changed(2000, "dragging", "sitting", "dropped", idle: 0)    // a long hold: the croak could not come
    drag.drewUntil(2300)
    #expect(check(drag, croaks: true).violations.isEmpty, "details: \(check(drag, croaks: true).violations)")
}

@Test func aLateLineMovesTheCroakUpperLimitAndACroakIsCountedInTheReport() {
    func log(_ secondCroak: Double, end: Double? = nil) -> TestLog {
        var l = TestLog.running()
        l.late(500, gap: 20)
        l.changed(600, "sitting", "laptop", "timeUp", idle: 1)
        l.croak(secondCroak)
        if let end { l.changed(900, "laptop", "sitting", "timeUp", idle: 1); l.drewUntil(end) }
        return l
    }
    let r = check(log(620), croaks: true)                            // 602 + 18
    #expect(r.violations.isEmpty, "details: \(r.violations)")
    #expect(r.croaks == 1)
    #expect(check(log(620.001), croaks: true).violations.count == 1)
    // the late line moves only the stretch it fell in
    #expect(check(log(620, end: 1223), croaks: true).violations.count == 1)
    #expect(check(log(620, end: 1222), croaks: true).violations.isEmpty)
}

@Test func afterADamagedLineTheCroakCountStartsAgainWithoutJudging() {
    // 580 s awake, a damaged line, then a croak 20 s later: the count cannot be trusted, so it is not judged
    var l = TestLog.running()
    l.drew(580)
    l.raw("damaged")
    l.croak(600)
    let v = check(l, croaks: true).violations
    #expect(v.count == 1 && v[0].contains("cannot be read"), "details: \(v)")
    // and still not judged when a readable change has since made the activity known again: the awake time before
    // the damaged line is lost, so a croak soon after is not too soon
    var later = TestLog.running()
    later.drew(580)
    later.raw("damaged")
    later.changed(590, "sitting", "sitting", "macWoke", idle: 0)
    later.croak(600)
    let w = check(later, croaks: true).violations
    #expect(w.count == 1 && w[0].contains("cannot be read"), "details: \(w)")
    // the one after that is judged again, from the croak
    later.croak(700)
    #expect(check(later, croaks: true).violations.count == 2)
}

@Test func croaksAreCountedInTheSummary() {
    var l = TestLog.running(); l.croak(400)
    #expect(strict(l).croaks == 1 && strict(l).summary.contains("Croaks: 1"))
}

// MARK: Damaged lines and the alive limit

@Test func aDamagedAliveLineIsOneViolationNotAStringOfThem() {
    // T8-M14: the damaged line may have been an alive line, so the gap across it is not judged
    var l = TestLog.running(fill: false)
    l.alive(60)
    l.raw("{\"t\":120,\"event\":\"ali")
    l.alive(180)
    l.drew(200)
    let v = strict(l).violations
    #expect(v.count == 1 && v[0].contains("line 4"), "details: \(v)")
    // the count starts again after it: the next gap is judged
    var more = l
    more.alive(300)
    #expect(strict(more).violations.count == 2)
}

// MARK: More ways to fool the checker, tried after the fixes (all of these must fail)

@Test func aLateLineThatCoversPicturesWrittenInTheMiddleOfItsStallIsFalse() {
    // a frog whose checks died, with a late line claiming the app was stuck: but its pictures kept coming
    var forged = TestLog.running(fill: false)
    forged.alive(30)
    var t = 31.0
    while t < 5000 { forged.drew(t); t += 1.7 }
    forged.late(5000, gap: 4970)
    forged.alive(5000, activity: "sitting", idle: 1)
    let v = strict(forged).violations
    #expect(v.contains { $0.contains("in the middle of it") }, "details: \(v)")
    // the same claim over true silence, with its few pictures at the end, is a stall
    var stall = TestLog.running(fill: false)
    stall.alive(30)
    stall.drew(5000); stall.drew(5000)
    stall.late(5000, gap: 4970)
    stall.alive(5000, activity: "sitting", idle: 1)
    stall.changed(5000, "sitting", "laptop", "timeUp", idle: 1)
    #expect(strict(stall).violations.isEmpty, "details: \(strict(stall).violations)")
}

@Test func tenMoreWaysToFoolTheCheckerAllFail() {
    // 1. a frog stuck sitting for two hours, writing alive lines that say all is well
    var sitting = TestLog.running(fill: false)
    var t = 0.0
    while t < 7200 { t += 60; sitting.alive(t) }
    #expect(!strict(sitting).violations.isEmpty, "1")
    // 2. the same, napping
    var nap = TestLog.running(fill: false)
    nap.changed(400, "sitting", "nap", "timeUp", idle: 1)
    t = 400
    while t < 7200 { t += 60; nap.alive(t, activity: "nap", idle: 1) }
    #expect(!strict(nap).violations.isEmpty, "2")
    // 3. stuck in a jump for two hours, with alive lines
    var jump = TestLog.running(fill: false)
    jump.alive(60); jump.alive(120); jump.alive(180); jump.alive(240); jump.alive(300)
    jump.changed(310, "sitting", "jumping", "clicked", idle: 0)
    t = 310
    while t < 7200 { t += 60; jump.alive(t, activity: "jumping", idle: 1) }
    #expect(!strict(jump).violations.isEmpty, "3")
    // 4. awake, wide awake, for two hours with the owner away: alive lines that tell the truth about idle
    var awake = TestLog.running(fill: false)
    t = 0
    while t < 7200 { t += 60; awake.alive(t, activity: "sitting", idle: t) }
    #expect(strict(awake).violations.count >= 1, "4")
    // 5. the same frog lying: it says idle is small while the last hand was hours ago? (a click at 100, idle claimed 1 at 7000 is
    //    not a contradiction, so the frog's sitting limit has to catch it)
    var liar = TestLog.running(fill: false)
    liar.alive(60); liar.alive(120)
    liar.changed(130, "sitting", "jumping", "clicked", idle: 0)
    liar.changed(133.2, "jumping", "sitting", "jumpEnded", idle: 3.2)
    t = 133.2
    while t < 7200 { t += 60; liar.alive(t, activity: "sitting", idle: 1) }
    #expect(!strict(liar).violations.isEmpty, "5")
    // 6. the whole log played twice
    var twice = TestLog.running()
    twice.changed(400, "sitting", "laptop", "timeUp", idle: 1)
    var copied = twice
    copied.lines += twice.lines.dropFirst(2)
    #expect(!strict(copied).violations.isEmpty, "6")
    // 7. numbers dressed as other things
    for bad in ["NaN", "Infinity", "-0.0001", "1e999", "", " ", "0x10", "true"] {
        var l = TestLog.running(fill: false)
        l.add(5, "alive", ["activity": "sitting", "idle": bad])
        #expect(!strict(l).violations.isEmpty || bad == "0x10", "7 \(bad)")
    }
    // 8. a reason the app does not have, and an activity it does not have
    var reason = TestLog.running(); reason.add(5, "changed", ["from": "sitting", "to": "laptop", "reason": "boredom", "idle": "1"])
    #expect(!strict(reason).violations.isEmpty, "8")
    // 9. an away sleep forever, writing alive lines that say the owner is long gone, while a click was logged 10 s before
    var away = TestLog.running(fill: false)
    away.alive(60); away.alive(120); away.alive(180); away.alive(240)
    away.changed(250, "sitting", "jumping", "clicked", idle: 0)
    away.changed(253.2, "jumping", "sitting", "jumpEnded", idle: 3.2)
    away.changed(260, "sitting", "awaySleep", "ownerAway", idle: 9999)
    #expect(!strict(away).violations.isEmpty, "9")
    // 10. croaking while asleep, over and over
    var croaks = TestLog.running()
    croaks.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
    for i in 1...20 { croaks.croak(300 + Double(i)) }
    #expect(strict(croaks).violations.count >= 20, "10")
    // 11. a log that ends at once after began (a frog that did nothing and wrote nothing) is only fine if it is short
    var short = TestLog.running(fill: false); short.alive(61)
    #expect(strict(short).violations.isEmpty, "11")
    // 12. a speed hidden as a different number type or sign: negative or zero speed in the started line is not a speed
    var zero = TestLog(); zero.add(0, "started", ["speed": "0"]); zero.began(0)
    #expect(strict(zero).speed == 0)                                  // reported as given: --check-log then refuses it unless --speed is 0 (which cannot be)
}

// MARK: Part A of Task 8's last fixes: the stall rule, and what a person must judge

@Test func aSmallLateLineDoesNotSwitchOffTheMiddleOfAStallRuleForPicturesOutsideItsOwnSpan() {
    // T8R-M1: pictures every 1.7 s from 62 s to 490 s, a small late at 494 s, then a late at 500 s claiming 438 s
    var l = TestLog.running(fill: false)
    l.alive(62)
    var t = 63.7
    while t <= 490 { l.drew(t); t += 1.7 }
    l.late(494, gap: 4)
    l.late(500, gap: 438)
    let v = strict(l).violations
    #expect(v.contains { $0.contains("middle of it") && $0.contains("438") }, "violations: \(v)")
}

@Test func aClickAfterAStallAndTheChecksOwnLateLineAfterItStillPass() {
    // the click at 500 ends a 470 s stall and writes its own late line; the next check measures the same stretch again
    var l = TestLog.running(fill: false)
    l.alive(30)
    l.late(500, gap: 470)
    l.changed(500, "sitting", "jumping", "clicked", idle: 0)
    l.late(501, gap: 471)
    let v = strict(l).violations
    #expect(v.isEmpty, "violations: \(v)")
}

@Test func whatAnEarlierLateLineCoversIsItsOwnSpanOnlyNotAnythingBeforeIt() {
    // the earlier line covers 490 to 494 only: a picture just before 490 is in the middle of the later stall
    var l = TestLog.running(fill: false)
    l.alive(62)
    l.drew(300)
    l.late(494, gap: 4)
    l.late(500, gap: 438)
    #expect(strict(l).violations.contains { $0.contains("300") && $0.contains("middle of it") }, "violations: \(strict(l).violations)")
    // and a picture inside the earlier span (491) is the earlier line's business, not the later one's
    var inside = TestLog.running(fill: false)
    inside.alive(62)
    inside.drew(491)
    inside.late(494, gap: 4)
    inside.late(500, gap: 438)
    #expect(strict(inside).violations.isEmpty, "violations: \(strict(inside).violations)")
}

@Test func theReportKeepsTheLongestBelievableLateGapAndZeroWhenThereIsNone() {
    // T8R-M5
    var none = TestLog.running()
    none.drew(5)
    #expect(strict(none).longestLate == 0)
    #expect(strict(none).summary.contains("Longest late check: 0.0 s"), "summary: \(strict(none).summary)")
    var l = TestLog.running()
    l.late(30, gap: 7)
    l.late(100, gap: 15)
    l.late(150, gap: 9)
    #expect(strict(l).lateChecks == 3)
    #expect(strict(l).longestLate == 15)
    #expect(strict(l).summary.contains("Longest late check: 15.0 s"), "summary: \(strict(l).summary)")
    // a gap that was never possible is a violation and is not believable, so it is not the longest
    var impossible = TestLog.running(fill: false)
    impossible.alive(60); impossible.late(90, gap: 100_000); impossible.late(100, gap: 12)
    #expect(strict(impossible).longestLate == 12)
}

@Test func theReportSaysHowLongTheLogWasQuietAtTheEndFromTheLastLineOnlyACheckAClickOrAWakeWrites() {
    // T8R-M5: pictures are not such lines; checks, clicks and wakes are
    var l = TestLog.running(fill: false)
    l.alive(60)
    l.drew(66); l.drew(72.3)
    #expect(abs(strict(l).quietAtEnd - 12.3) < 1e-9, "quiet: \(strict(l).quietAtEnd)")
    #expect(strict(l).summary.contains("Quiet at the end: 12.3 s"), "summary: \(strict(l).summary)")
    // a click is a line a hand writes, and counts
    var click = TestLog.running(fill: false)
    click.alive(60)
    click.changed(100, "sitting", "jumping", "clicked", idle: 0)
    click.drew(101); click.drew(105)
    #expect(abs(strict(click).quietAtEnd - 5) < 1e-9, "quiet: \(strict(click).quietAtEnd)")
    // a late line and a croak are written by a check too
    var late = TestLog.running(fill: false)
    late.alive(30); late.late(40, gap: 10); late.drew(48)
    #expect(abs(strict(late).quietAtEnd - 8) < 1e-9, "quiet: \(strict(late).quietAtEnd)")
    var croak = TestLog.running(fill: false)
    croak.alive(30); croak.croak(45); croak.drew(50)
    #expect(abs(strict(croak).quietAtEnd - 5) < 1e-9, "quiet: \(strict(croak).quietAtEnd)")
    // the last readable line ends it even when the end-of-log rule looks at an earlier one: 3 pictures after a stall
    var stall = TestLog.running(fill: false)
    stall.alive(30); stall.drew(500); stall.drew(500); stall.drew(500)
    #expect(abs(strict(stall).quietAtEnd - 470) < 1e-9, "quiet: \(strict(stall).quietAtEnd)")
    // a log with only began has no quiet
    var bare = TestLog.running(fill: false)
    #expect(strict(bare).quietAtEnd == 0)
    bare.drew(0)
    #expect(strict(bare).quietAtEnd == 0)
}

@Test func aPictureAfterAnEarlierLateLineButInsideALaterStallIsStillInTheMiddleOfIt() {
    // the earlier line covers up to 494 s; a picture at 495 s is after it, and 4 s before the end of a 438 s stall
    var l = TestLog.running(fill: false)
    l.alive(62)
    l.late(494, gap: 4)
    l.drew(495)
    l.late(500, gap: 438)
    #expect(strict(l).violations.contains { $0.contains("495") && $0.contains("middle of it") }, "violations: \(strict(l).violations)")
}

@Test func aStallMayHavePicturesWithinTwoAllowancesOfItsEdgesAndNotBeyond() {
    // the stall runs from 62 to 500 s; the allowance is 2 s, so 4 s at each end are a stall's own start and end
    func log(early: Double, late: Double) -> [String] {
        var l = TestLog.running(fill: false)
        l.alive(62)
        l.drew(early); l.drew(late)
        l.late(500, gap: 438)
        return strict(l).violations
    }
    #expect(log(early: 65.9, late: 496.1).isEmpty, "violations: \(log(early: 65.9, late: 496.1))")
    #expect(log(early: 66.1, late: 496.1).contains { $0.contains("66.1 s") && $0.contains("middle of it") }, "violations: \(log(early: 66.1, late: 496.1))")
    #expect(log(early: 65.9, late: 495.9).contains { $0.contains("495.9 s") && $0.contains("middle of it") }, "violations: \(log(early: 65.9, late: 495.9))")
}

@Test func aLateLineThatTheMiddleOfTheStallRuleDisprovesIsNotCountedNorTheLongest() {
    // a picture at 300 s in the middle of a claimed 438 s stall: that line is a violation and proves nothing
    var l = TestLog.running(fill: false)
    l.alive(62)
    l.drew(300)
    l.late(500, gap: 438)
    #expect(strict(l).violations.contains { $0.contains("middle of it") }, "violations: \(strict(l).violations)")
    #expect(strict(l).lateChecks == 0, "lateChecks: \(strict(l).lateChecks)")
    #expect(strict(l).longestLate == 0, "longestLate: \(strict(l).longestLate)")
    // the same stall without the picture is believed
    var ok = TestLog.running(fill: false)
    ok.alive(62)
    ok.late(500, gap: 438)
    #expect(strict(ok).longestLate == 438 && strict(ok).lateChecks == 1)
}
