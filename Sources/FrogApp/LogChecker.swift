import Foundation
import FrogBrain

/// What `LogChecker` found in a log.
public struct LogReport: Equatable, Sendable {
    /// The build that wrote the last run, from its `started` line.
    public var commit: String?
    /// Every rule broken, as a sentence with the line number.
    public var violations: [String]
    /// Naps that had input at one check or more and ended by time or by five quiet minutes.
    public var napsWithInput: Int
    /// Away sleeps that began and ended with the owner coming back, in the last run.
    public var awaySleeps: Int
    /// How many times the one-second check came late.
    public var lateChecks: Int
    /// How many croaks the log shows.
    public var croaks: Int
    /// The `--speed` the last run says it had, from its `started` line.
    public var speed: Double?
    /// Seconds from the last `started` to the last line that could be read.
    public var lasted: TimeInterval
    /// The biggest late gap that could be believed, in seconds; 0 if there was none.
    public var longestLate: TimeInterval
    /// Seconds from the last line only a check, a click or a wake writes to the last readable line.
    public var quietAtEnd: TimeInterval

    public init(commit: String? = nil, violations: [String] = [], napsWithInput: Int = 0, awaySleeps: Int = 0,
                lateChecks: Int = 0, croaks: Int = 0, speed: Double? = nil, lasted: TimeInterval = 0,
                longestLate: TimeInterval = 0, quietAtEnd: TimeInterval = 0) {
        self.commit = commit; self.violations = violations; self.napsWithInput = napsWithInput
        self.awaySleeps = awaySleeps; self.lateChecks = lateChecks; self.croaks = croaks; self.speed = speed
        self.lasted = lasted; self.longestLate = longestLate; self.quietAtEnd = quietAtEnd
    }
}

extension LogReport {
    /// What `--check-log` prints.
    public var summary: String {
        var out = ["Commit: \(commit ?? "unknown")",
                   "Lasted: \(String(format: "%.1f", lasted)) s",
                   "Naps with input: \(napsWithInput)",
                   "Away sleeps ended by the owner's return: \(awaySleeps)",
                   "Late checks: \(lateChecks)",
                   "Longest late check: \(String(format: "%.1f", longestLate)) s",
                   "Quiet at the end: \(String(format: "%.1f", quietAtEnd)) s",
                   "Croaks: \(croaks)",
                   "Speed: \(speed.map { String($0) } ?? "not given")"]
        if violations.isEmpty {
            out.append("No rule broken")
        } else {
            out.append("\(violations.count) rule\(violations.count == 1 ? "" : "s") broken:")
            out += violations.map { "- \($0)" }
        }
        return out.joined(separator: "\n")
    }
}

/// Checks a development log against the rules the frog is built to keep. A log that passes is the
/// evidence that the frog behaved, so it complains rather than guesses: anything it cannot read, it
/// reports. It never stops on what is in the file, whatever that is.
public enum LogChecker {
    /// `lines` are the lines of the whole file. Only the last run in it is checked, because a log
    /// file is added to, not replaced. `timings` are the ones the run used (see `--speed`);
    /// `Timings.checkAllowance` is in real seconds whatever the speed.
    public static func check(_ lines: [String], timings: Timings) -> LogReport {
        var checker = Checker(timings: timings)
        return checker.run(lines)
    }
}

// MARK: - Reading lines

private struct Entry {
    let line: Int                       // 1-based, in the whole file
    let t: Double
    let event: String
    let fields: [String: Any]
}

private enum Item {
    case entry(Entry)
    case unreadable(line: Int)          // damaged, or not something the app writes
}

/// A number that is a real number, from JSON as a number or, if `allowText`, as text.
private func number(_ value: Any?, allowText: Bool) -> Double? {
    if let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() {
        return n.doubleValue.isFinite ? n.doubleValue : nil
    }
    if allowText, let s = value as? String, let d = Double(s.trimmingCharacters(in: .whitespaces)), d.isFinite { return d }
    return nil
}

/// One line as an entry, nil for a blank line (which the app writes itself after a failed write),
/// or `.unreadable`.
private func parse(_ text: String, number line: Int) -> Item? {
    if text.allSatisfy({ $0.isWhitespace }) { return nil }
    guard let object = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any],
          let t = number(object["t"], allowText: false),
          let event = object["event"] as? String else { return .unreadable(line: line) }
    return .entry(Entry(line: line, t: t, event: event, fields: object))
}

// MARK: - Checking

private struct Checker {
    let timings: Timings
    var violations: [String] = []
    var report = LogReport()

    // Where the frog was, according to the log so far.
    var activity: Activity?
    var since = 0.0                     // when it began
    var extra = 0.0                     // extra time `late` lines allow the current activity
    var unsure = false                  // a damaged line may have hidden a change
    var sawBegan = false
    var beganAt = 0.0
    var firstChangeOpen = false         // nothing after `began` yet but plain lines
    var awayStartSeen = false
    // `alive` lines: the time of `began` or the last one, nil while unjudged (after a damaged line).
    var aliveRef: Double?
    var aliveExtra = 0.0                // extra quiet that `late` lines allow since the last `alive`
    var lastCheckLine = 0.0             // the last line only a check writes: began, alive or late
    var lastHand: Double?               // the last click, drag, drop or Mac wake
    var jumpOrDragEndedAt: Double?      // the check that ended one: the five-minute rule waits a check
    // Croaks: awake time since the last one, which neither sleep counts.
    var awakeSum = 0.0, moveSum = 0.0   // moveSum: the part spent in a jump or drag, when a croak must wait
    var segStart: Double?               // when the awake stretch now going on began
    var segMoves = false
    var lateSinceCroak = 0.0
    var croakLowerSkipped = false       // after a damaged line the count is not whole: its next croak is not judged
    var croakUpperReported = false
    var lineTimes: [Double] = []        // every readable line's time so far, for what a stall cannot have allowed
    var lateSpans: [(from: Double, to: Double)] = []   // what each believable late line says it covers
    var lastCheckWrite = 0.0            // the last line any check, click or wake writes (not only alive)

    /// Differences this small are the arithmetic of making and reading numbers, not the frog.
    static let epsilon = 1e-6

    init(timings: Timings) { self.timings = timings }

    var allowance: Double { timings.checkAllowance }
    var silenceLimit: Double { EventLog.aliveEvery + allowance }

    mutating func fail(_ line: Int, _ text: String) { violations.append("line \(line): \(text)") }

    mutating func run(_ lines: [String]) -> LogReport {
        var items: [Item] = []
        for (i, text) in lines.enumerated() {
            if let item = parse(text, number: i + 1) { items.append(item) }
        }
        guard let start = items.lastIndex(where: { if case .entry(let e) = $0 { e.event == "started" } else { false } }),
              case .entry(let started) = items[start] else {
            violations.append("The log has no \"started\" line, so it does not show a run of the frog.")
            report.violations = violations
            return report
        }
        report.commit = started.fields["commit"] as? String
        report.speed = number(started.fields["speed"], allowText: true)
        lastCheckLine = started.t
        lastCheckWrite = started.t
        let run = Array(items[start...])
        var previous: Entry?
        var lastReadable = started
        var seen: [Entry] = []
        for item in run {
            switch item {
            case .unreadable(let line):
                fail(line, "this line cannot be read, so what it said is not known.")
                unsure = true
                firstChangeOpen = false
                previous = nil              // no judging time around a line whose time is lost
                lostCount()
            case .entry(let e):
                if let p = previous { checkTime(from: p, to: e) }
                defer { lineTimes.append(e.t) }
                if Self.writtenByACheck(e.event) { lastCheckWrite = e.t }
                // A croak is judged before it resets the count; anything else after it is handled, because a
                // `late` line written in the same check explains the very stretch it is judged against.
                if e.event == "croak", sawBegan, !unsure { checkCroakUpper(at: e.t, line: e.line) }
                handle(e)
                if Self.writtenByACheck(e.event), e.event != "croak", sawBegan, !unsure { checkCroakUpper(at: e.t, line: e.line) }
                previous = e
                lastReadable = e
                seen.append(e)
            }
        }
        if !sawBegan { violations.append("No \"began\" line follows the last \"started\": the routine never began.") }
        // The end of the log is judged at its last line. The one exception: a few pictures, all written in one
        // moment after a long silence, are what a stall leaves when the app is quit before its next check can
        // say so, so they prove nothing about how long the frog went on. The frog's own animation going on for a
        // while without a single check line leaves a picture every second or two, never such a silence.
        var end = lastReadable
        let burst = seen.reversed().prefix { lastReadable.t - $0.t < 1 }
        if burst.count <= 5, burst.count < seen.count, !burst.contains(where: { Self.writtenByACheck($0.event) }),
           let first = burst.last {
            let before = seen[seen.count - burst.count - 1]
            if first.t - before.t > 5 { end = before }
        }
        stillGoingOn(lastLine: end)
        if sawBegan, !unsure { checkCroakUpper(at: end.t, line: end.line) }
        if let ref = aliveRef, end.t - ref > silenceLimit + aliveExtra + Self.epsilon {
            fail(end.line, "the log goes on for \(fmt(end.t - ref)) s after its last alive line (or after began) with no alive line; the longest is \(fmt(silenceLimit + aliveExtra)) s.")
        }
        report.lasted = lastReadable.t - started.t
        report.quietAtEnd = max(0, lastReadable.t - lastCheckWrite)
        report.violations = violations
        return report
    }

    // MARK: Time

    /// Time must not go back.
    mutating func checkTime(from a: Entry, to b: Entry) {
        if b.t < a.t { fail(b.line, "time went backward, from \(fmt(a.t)) s to \(fmt(b.t)) s.") }
    }

    /// A damaged line may have been anything, so counts that depended on knowing every line start over, unjudged.
    mutating func lostCount() {
        aliveRef = nil
        awakeSum = 0; moveSum = 0; segStart = nil; segMoves = false
        lateSinceCroak = 0; croakLowerSkipped = true; croakUpperReported = false
    }

    // MARK: Croaks

    private func awake(at t: Double) -> (total: Double, moves: Double) {
        var total = awakeSum, moves = moveSum
        if let s = segStart { total += t - s; if segMoves { moves += t - s } }
        return (total, moves)
    }

    /// An awake stretch must not go without a croak for longer than the upper limit plus the allowance.
    /// Time in a jump or a drag is left out: a croak that falls due then waits until it is over.
    mutating func checkCroakUpper(at t: Double, line: Int) {
        guard !croakUpperReported else { return }
        let (total, moves) = awake(at: t)
        let longest = timings.croakGap.upperBound + allowance + lateSinceCroak
        if total - moves > longest + Self.epsilon {
            croakUpperReported = true
            fail(line, "the frog has been awake for \(fmt(total - moves)) s without a croak; the longest allowed is \(fmt(longest)) s.")
        }
    }

    /// Closes the awake stretch that was going on at `t` and opens the one for `to`.
    mutating func switchAwake(to a: Activity, at t: Double) {
        if let s = segStart { awakeSum += t - s; if segMoves { moveSum += t - s } }
        let awakeNow = a != .nap && a != .awaySleep
        segStart = awakeNow ? t : nil
        segMoves = a == .jumping || a == .dragging
    }

    // MARK: Events

    mutating func handle(_ e: Entry) {
        switch e.event {
        case "began": began(e)
        case "changed": changed(e)
        case "late": late(e)
        case "croak": croak(e)
        case "alive": alive(e)
        case "started", "drew", "window", "becameActive": break
        default:
            fail(e.line, "\"\(e.event)\" is not an event the frog writes.")
        }
    }

    mutating func began(_ e: Entry) {
        guard let a = (e.fields["activity"] as? String).flatMap(Activity.init(rawValue:)) else {
            fail(e.line, "the \"began\" line does not say which activity the frog began with.")
            unsure = true
            return
        }
        if sawBegan { fail(e.line, "the routine began a second time.") }
        if a != .sitting { fail(e.line, "the routine began with the frog \(describe(a)); it always begins sitting.") }
        sawBegan = true
        beganAt = e.t
        activity = a; since = e.t; extra = 0; unsure = false
        firstChangeOpen = true
        aliveRef = e.t; aliveExtra = 0; lastCheckLine = e.t
        awakeSum = 0; moveSum = 0; lateSinceCroak = 0; croakLowerSkipped = false; croakUpperReported = false
        segStart = nil
        switchAwake(to: a, at: e.t)
    }

    mutating func late(_ e: Entry) {
        guard let gap = number(e.fields["gap"], allowText: true), gap > 0 else {
            fail(e.line, "a \"late\" line does not say by how much.")
            return
        }
        // A check cannot have been late by more than the time since the last line that only a check
        // writes without being late: began or alive. (A click or wake after a stall writes a `late` line
        // too, and the check after it another that covers the same stall: so late lines are not that reference.)
        // A gap longer than that was never possible, and it excuses nothing.
        let possible = e.t - lastCheckLine
        if gap > possible + Self.epsilon {
            fail(e.line, "this line says a check was \(fmt(gap)) s late, but only \(fmt(possible)) s have passed since the last line a check writes.")
            return
        }
        // A stall stops the whole app, so its pictures stop too. Lines in the middle of a long stall mean it never was one.
        // (Except in what an earlier late line covers: a click or wake that ended the stall wrote it, and the check after
        // it measures the same stretch again. Lines in that part are judged by the earlier line; the rest still count.)
        let earlier = lateSpans
        lateSpans.append((e.t - gap, e.t))
        if gap > 5 * allowance {
            let from = e.t - gap + 2 * allowance, to = e.t - 2 * allowance
            let inside = lineTimes.reversed().first { t in
                t < to && t > from && !earlier.contains { $0.from <= t && t <= $0.to }
            }
            if let inside {
                fail(e.line, "this line says the app was stuck for \(fmt(gap)) s, but something was written at \(fmt(inside)) s, in the middle of it.")
                return
            }
        }
        report.lateChecks += 1
        report.longestLate = max(report.longestLate, gap)
        let more = max(0, gap - allowance)
        extra = max(extra, more)
        aliveExtra = max(aliveExtra, more)
        lateSinceCroak = max(lateSinceCroak, more)
    }

    mutating func alive(_ e: Entry) {
        guard let a = (e.fields["activity"] as? String).flatMap(Activity.init(rawValue:)),
              let idle = number(e.fields["idle"], allowText: true), idle >= 0 else {
            fail(e.line, "an \"alive\" line must say the frog's activity and idle time, and this one does not, so it cannot be read.")
            unsure = true; firstChangeOpen = false
            lostCount()
            return
        }
        lastCheckLine = e.t
        if let ref = aliveRef, e.t - ref > silenceLimit + aliveExtra + Self.epsilon {
            fail(e.line, "\(fmt(e.t - ref)) s since the last alive line (or began); the longest allowed is \(fmt(silenceLimit + aliveExtra)) s.")
        }
        aliveRef = e.t; aliveExtra = 0
        checkIdleAgainstHands(e, idle: idle)
        guard !unsure, let known = activity else { return }
        if known != a {
            fail(e.line, "this alive line says the frog is \(describe(a)), but the log says it is \(describe(known)).")
            return
        }
        // The five-minute rule is applied at every check, so by the end of one the frog must be where the idle time says.
        // The one thing that waits a check is the rule itself, after a jump or a drag has just ended.
        if known == .jumping || known == .dragging || jumpOrDragEndedAt == e.t { return }
        let away = timings.awayAfter
        if known == .awaySleep, idle < away - Self.epsilon {
            fail(e.line, "the frog is in an away sleep with only \(fmt(idle)) s without input; it should have woken (away is \(fmt(away)) s).")
        } else if known != .awaySleep, idle >= away - Self.epsilon {
            fail(e.line, "the frog is \(describe(known)) with \(fmt(idle)) s without input; after \(fmt(away)) s it must be in an away sleep.")
        }
    }

    /// Idle time cannot be longer than the time since the owner's last click, drag, drop or the Mac waking.
    mutating func checkIdleAgainstHands(_ e: Entry, idle: Double) {
        if let h = lastHand, idle > e.t - h + Self.epsilon {
            fail(e.line, "the line says \(fmt(idle)) s without input, but the last click, drag or wake was only \(fmt(e.t - h)) s ago.")
        }
    }

    mutating func croak(_ e: Entry) {
        report.croaks += 1
        if !unsure, let a = activity, !Self.canCroak(a) {
            fail(e.line, "the frog croaked while \(describe(a)).")
        }
        if !unsure, !croakLowerSkipped {
            let (total, _) = awake(at: e.t)
            let shortest = timings.croakGap.lowerBound
            if total < shortest - Self.epsilon {
                fail(e.line, "the frog croaked after only \(fmt(total)) s awake; the shortest gap is \(fmt(shortest)) s.")
            }
        }
        awakeSum = 0; moveSum = 0
        if segStart != nil { segStart = e.t }
        lateSinceCroak = 0; croakLowerSkipped = false; croakUpperReported = false
    }

    mutating func changed(_ e: Entry) {
        let f = e.fields
        guard let from = (f["from"] as? String).flatMap(Activity.init(rawValue:)),
              let to = (f["to"] as? String).flatMap(Activity.init(rawValue:)),
              let reason = (f["reason"] as? String).flatMap(Reason.init(rawValue:)),
              let idle = number(f["idle"], allowText: true), idle >= 0 else {
            fail(e.line, "this change line is missing something or says something that makes no sense, so it cannot be read.")
            unsure = true; firstChangeOpen = false
            lostCount()
            return
        }
        var inputs = 0.0
        if from == .nap {
            guard let n = number(f["inputs"], allowText: true), n >= 0, n == n.rounded() else {
                fail(e.line, "a nap ended without saying how many checks had input, so this line cannot be read.")
                unsure = true; firstChangeOpen = false
                lostCount()
                return
            }
            inputs = n
        }
        if !sawBegan {
            fail(e.line, "the frog changed before the routine began.")
            unsure = true
        }
        let known = !unsure && activity != nil
        let tracked = known && activity == from       // the log and the line agree on what is ending
        if known, let a = activity, a != from {
            fail(e.line, "the line says the frog was \(describe(from)), but until now it was \(describe(a)).")
        }
        if !Self.legal(from, to, reason) {
            fail(e.line, "the frog cannot change from \(describe(from)) to \(describe(to)) because of \(reason.rawValue).")
        }
        if tracked { checkEnding(e, from: from, reason: reason, idle: idle) }
        // The five-minute rule comes before the routine, so time can never be up once idle has reached it.
        if reason == .timeUp, idle >= timings.awayAfter - Self.epsilon {
            fail(e.line, "an activity ended because its time was up with \(fmt(idle)) s without input; after \(fmt(timings.awayAfter)) s the frog must go to sleep instead.")
        }
        checkAwayStart(e, from: from, to: to, reason: reason, idle: idle)
        checkIdleAgainstHands(e, idle: idle)
        count(from: from, to: to, reason: reason, inputs: inputs)
        // A jump that ended late leaves the next away sleep just as late, and only by that much.
        var carried = 0.0
        if tracked, from == .jumping, reason == .jumpEnded { carried = max(0, e.t - since - timings.jumpLength) }
        jumpOrDragEndedAt = (from == .jumping || from == .dragging) ? e.t : nil
        if [.clicked, .dragBegan, .dropped, .macWoke].contains(reason) { lastHand = e.t }
        switchAwake(to: to, at: e.t)
        activity = to; since = e.t; extra = carried; unsure = false
        firstChangeOpen = false
    }

    /// How long the activity that is ending lasted, and why it ended.
    mutating func checkEnding(_ e: Entry, from: Activity, reason: Reason, idle: Double) {
        let d = e.t - since
        switch from {
        case .sitting, .laptop, .nap:
            let longest = timings.activityLength.upperBound + allowance + extra
            if d > longest + Self.epsilon {
                fail(e.line, "\(from.rawValue) lasted \(fmt(d)) s; the longest allowed is \(fmt(longest)) s.")
            }
            let shortest = timings.activityLength.lowerBound
            if reason == .timeUp, d < shortest - Self.epsilon {
                fail(e.line, "\(from.rawValue) ended when its time was up after only \(fmt(d)) s; the shortest is \(fmt(shortest)) s.")
            }
        case .jumping:
            let longest = timings.jumpLength + allowance + extra
            if d > longest + Self.epsilon { fail(e.line, "the jump lasted \(fmt(d)) s; the longest allowed is \(fmt(longest)) s.") }
            if d < timings.jumpLength - Self.epsilon { fail(e.line, "the jump ended after \(fmt(d)) s, before its \(fmt(timings.jumpLength)) s were over.") }
        case .awaySleep:
            let most = allowance + extra
            if reason == .ownerReturned, idle > most + Self.epsilon {
                fail(e.line, "the away sleep ended \(fmt(idle)) s after the last input; the longest allowed is \(fmt(most)) s.")
            }
        case .dragging:
            break
        }
    }

    /// Away sleep begins once input has been absent for `awayAfter`, give or take the allowance.
    mutating func checkAwayStart(_ e: Entry, from: Activity, to: Activity, reason: Reason, idle: Double) {
        guard to == .awaySleep, reason == .ownerAway else { return }
        let least = timings.awayAfter
        if idle < least - Self.epsilon {
            fail(e.line, "away sleep began after only \(fmt(idle)) s without input; it needs \(fmt(least)) s.")
        }
        // Opened with nobody there: the first check sees input from long ago.
        let openedAlone = firstChangeOpen && e.t - beganAt <= allowance + (activity == from && !unsure ? extra : 0) + Self.epsilon
        let most = least + allowance + (activity == from && !unsure ? extra : 0)
        if !openedAlone, idle > most + Self.epsilon {
            fail(e.line, "away sleep began only after \(fmt(idle)) s without input; it should begin by \(fmt(most)) s.")
        }
    }

    mutating func count(from: Activity, to: Activity, reason: Reason, inputs: Double) {
        if from == .nap, inputs > 0, reason == .timeUp || reason == .ownerAway { report.napsWithInput += 1 }
        if from == .awaySleep, reason == .ownerReturned, awayStartSeen { report.awaySleeps += 1 }
        if to == .awaySleep { awayStartSeen = true } else if from == .awaySleep { awayStartSeen = false }
    }

    /// A frog that is still in a routine activity at the last line must not have been in it too long.
    mutating func stillGoingOn(lastLine: Entry) {
        guard !unsure, let a = activity else { return }
        let d = lastLine.t - since
        let longest: Double
        switch a {
        case .sitting, .laptop, .nap: longest = timings.activityLength.upperBound + allowance + extra
        case .jumping: longest = timings.jumpLength + allowance + extra
        case .awaySleep, .dragging: return
        }
        if d > longest + Self.epsilon {
            fail(lastLine.line, "the frog is still \(describe(a)) at the end of the log after \(fmt(d)) s; the longest allowed is \(fmt(longest)) s.")
        }
    }

    // MARK: Rules

    /// Lines that show a check, a click or a wake has run, as opposed to the frog's pictures.
    static func writtenByACheck(_ event: String) -> Bool {
        ["began", "alive", "late", "changed", "croak"].contains(event)
    }

    static func canCroak(_ a: Activity) -> Bool { a == .sitting || a == .laptop }
    private static func routine(_ a: Activity) -> Bool { a == .sitting || a == .laptop || a == .nap }

    /// Which changes the brain can make, and for which reason.
    static func legal(_ from: Activity, _ to: Activity, _ reason: Reason) -> Bool {
        let free = routine(from) || from == .awaySleep          // not in a jump or a drag
        switch reason {
        case .timeUp: return routine(from) && routine(to) && from != to
        case .ownerAway: return routine(from) && to == .awaySleep
        case .ownerReturned: return from == .awaySleep && to == .sitting
        case .clicked: return free && to == .jumping
        case .dragBegan: return free && to == .dragging
        case .jumpEnded: return from == .jumping && to == .sitting
        case .dropped: return from == .dragging && to == .sitting
        case .macWoke: return free && to == .sitting
        }
    }

    private func describe(_ a: Activity) -> String {
        switch a {
        case .awaySleep: "in an away sleep"
        case .nap: "napping"
        case .sitting: "sitting"
        case .laptop: "at the laptop"
        case .jumping: "jumping"
        case .dragging: "being dragged"
        }
    }

    private func fmt(_ x: Double) -> String { x.isFinite ? String(format: "%.3f", x).replacingOccurrences(of: "\\.?0+$", with: "", options: .regularExpression) : "\(x)" }
}
