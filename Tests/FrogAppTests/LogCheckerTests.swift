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
    private var lastT = 0.0

    mutating func add(_ t: Double, _ event: String, _ fields: [String: String] = [:]) {
        if fill, event != "started", t > lastT, t - lastT < 1e6 {
            var a = lastT + 60
            while a < t { addLine(a, "alive", [:]); lastT = a; a += 60 }
        }
        addLine(t, event, fields)
        lastT = t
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
    mutating func late(_ t: Double, gap: Double) { add(t, "late", ["gap": "\(gap)"]) }
    mutating func alive(_ t: Double) { add(t, "alive") }
    mutating func drew(_ t: Double) { add(t, "drew", ["pose": "sitting"]) }

    /// A log that has started and begun sitting at `t`.
    static func running(from t: Double = 0, fill: Bool = true, activity: String = "sitting") -> TestLog {
        var l = TestLog(); l.started(0); l.fill = fill; l.began(t, activity); return l
    }
}

private func check(_ log: TestLog, speed: Double = 1) -> LogReport {
    LogChecker.check(log.lines, timings: Timings.standard.spedUp(by: speed))
}

/// The one rule broken, or nothing. Fails with the whole list when there is more than one.
private func violations(_ log: TestLog, speed: Double = 1) -> [String] { check(log, speed: speed).violations }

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
    #expect(r.violations.isEmpty, "\(r.violations)")
    #expect(r.commit == "second")
    #expect(r.lasted == 300)                         // from the second run's started
}

@Test func violationsNameTheLineInTheWholeFile() {
    var l = TestLog(); l.raw("{\"t\":1,\"event\":\"old\"}"); l.started(0); l.began(0)
    l.changed(10, "sitting", "nap", "timeUp")        // line 4
    let v = violations(l)
    #expect(v.count == 1 && v[0].contains("line 4"), "\(v)")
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
    #expect(v.count == 13, "\(v)")                            // each bad line once, nothing else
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
    #expect(v.count == 2, "\(v)")
    #expect(v.contains { $0.contains("line 3") } && v.contains { $0.contains("line 4") })
}

@Test func anUnreadableLineIsBlamedOnceNotForTheActivityItMayHaveCutInTwo() {
    var l = TestLog.running()
    l.raw("{\"t\":400,\"event\":\"changed\",\"from\":\"sit")    // was sitting to laptop, lost
    l.changed(900, "laptop", "nap", "timeUp")                   // 500 s after the lost line: fine, and "from" fits nothing we know
    l.changed(1300, "nap", "sitting", "timeUp")
    let v = violations(l)
    #expect(v.count == 1 && v[0].contains("line 3"), "\(v)")
}

@Test func theKnowledgeComesBackAfterTheNextReadableChange() {
    var l = TestLog.running()
    l.raw("garbage")
    l.changed(500, "laptop", "sitting", "timeUp")               // unknown before: not judged
    l.changed(510, "sitting", "nap", "timeUp")                  // known again: 10 s is too short
    let v = violations(l)
    #expect(v.count == 2 && v.contains { $0.contains("line \(l.lines.count)") }, "\(v)")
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

@Test func aLateLineExplainsTheSilenceBeforeItAndNoOther() {
    // the app stalled for 100 s: its last line was 30 s before the stall, then it woke and wrote `late`
    var l = TestLog.running(fill: false)
    l.alive(30)
    l.late(130, gap: 100)
    clean(l)
    // the same silence with no late line
    var none = TestLog.running(fill: false); none.alive(30); none.drew(130)
    broken(none, mentioning: ["line 4"])
    // a late line that is too small to explain it: 62 s of silence is allowed on top of the late gap
    var small = TestLog.running(fill: false); small.alive(30); small.late(200, gap: 100)
    broken(small, mentioning: ["line 4"])
    var exact = TestLog.running(fill: false); exact.alive(30); exact.late(192, gap: 100)
    clean(exact)
    // another line may come between the silence and the late line
    var between = TestLog.running(fill: false); between.alive(30); between.drew(130); between.late(130, gap: 100)
    clean(between)
    // but a late line does not excuse a later silence
    var later = TestLog.running(fill: false); later.alive(30); later.late(130, gap: 100); later.drew(300)
    broken(later, mentioning: ["line 5"])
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
    #expect(v.count == 1 && v[0].contains("still"), "\(v)")
}

@Test func laterLinesThatAreNotChangesStillShowHowLongTheActivityRan() {
    var l = TestLog.running()
    l.changed(400, "sitting", "laptop", "timeUp")
    l.drew(1002.001)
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
    broken(second)
}

@Test func awayCanOnlyComeFromTheRoutine() {
    for (from, reason) in [("jumping", "ownerAway"), ("dragging", "ownerAway"), ("awaySleep", "ownerAway")] {
        var l = TestLog(); l.started(0); l.began(0, from)
        l.changed(400, from, "awaySleep", reason, idle: 301)
        #expect(!violations(l).isEmpty, "\(from)")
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
        #expect(!violations(log(reason: bad, idle: 0)).isEmpty, "\(bad)")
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
    #expect(r.violations.isEmpty, "\(r.violations)")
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
    #expect(r.violations.isEmpty, "\(r.violations)")
    #expect(r.awaySleeps == 2)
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
    #expect(r.violations.isEmpty, "\(r.violations)")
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
        #expect(!violations(l).isEmpty, "\(reason)")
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
        #expect(!violations(l).isEmpty, "\(reason)")
    }
    var wrongTo = TestLog.running()
    wrongTo.changed(100, "sitting", "jumping", "clicked")
    wrongTo.changed(103.2, "jumping", "laptop", "jumpEnded")
    #expect(!violations(wrongTo).isEmpty)
}

@Test func aJumpStillGoingOnAtTheLastLineIsAViolationWhenItIsTooLong() {
    var l = TestLog.running()
    l.changed(100, "sitting", "jumping", "clicked")
    l.drew(105.2)
    clean(l)
    l.drew(105.201)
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
    l.late(430, gap: 100)
    l.changed(450, "nap", "sitting", "ownerReturned", idle: 0.5, inputs: 3)      // input does not wake a nap, late or not
    broken(l, mentioning: ["nap"])
    var jump = TestLog.running()
    jump.late(10, gap: 100)
    jump.changed(11, "sitting", "jumping", "timeUp")
    #expect(!violations(jump).isEmpty)
    var away = TestLog.running()
    away.late(100, gap: 100)
    away.changed(101, "sitting", "awaySleep", "ownerAway", idle: 100)             // too early, late or not
    broken(away)
    var wrongEnd = TestLog.running()
    wrongEnd.changed(300, "sitting", "awaySleep", "ownerAway", idle: 300)
    wrongEnd.late(600, gap: 100)
    wrongEnd.changed(601, "awaySleep", "sitting", "timeUp", idle: 300)
    broken(wrongEnd)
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
