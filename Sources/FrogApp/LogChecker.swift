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
    /// Seconds from the last `started` to the last line that could be read.
    public var lasted: TimeInterval

    public init(commit: String? = nil, violations: [String] = [], napsWithInput: Int = 0, awaySleeps: Int = 0,
                lateChecks: Int = 0, lasted: TimeInterval = 0) {
        self.commit = commit; self.violations = violations; self.napsWithInput = napsWithInput
        self.awaySleeps = awaySleeps; self.lateChecks = lateChecks; self.lasted = lasted
    }
}

extension LogReport {
    /// What `--check-log` prints.
    public var summary: String {
        var out = ["Commit: \(commit ?? "unknown")",
                   "Lasted: \(String(format: "%.1f", lasted)) s",
                   "Naps with input: \(napsWithInput)",
                   "Away sleeps: \(awaySleeps)",
                   "Late checks: \(lateChecks)"]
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
        let run = Array(items[start...])
        var previous: Entry?
        var lastReadable = started
        for (k, item) in run.enumerated() {
            switch item {
            case .unreadable(let line):
                fail(line, "this line cannot be read, so what it said is not known.")
                unsure = true
                firstChangeOpen = false
                previous = nil              // no judging the silence around a line whose time is lost
            case .entry(let e):
                if let p = previous { checkTime(from: p, to: e, run: run, at: k) }
                handle(e)
                previous = e
                lastReadable = e
            }
        }
        if !sawBegan { violations.append("No \"began\" line follows the last \"started\": the routine never began.") }
        stillGoingOn(lastLine: lastReadable)
        report.lasted = lastReadable.t - started.t
        report.violations = violations
        return report
    }

    // MARK: Time

    /// Time must not go back, and the log must not go silent for longer than `alive` lines allow,
    /// unless a `late` line says the app itself was stuck for that long.
    mutating func checkTime(from a: Entry, to b: Entry, run: [Item], at k: Int) {
        if b.t < a.t {
            fail(b.line, "time went backward, from \(fmt(a.t)) s to \(fmt(b.t)) s.")
            return
        }
        guard b.t - a.t > silenceLimit + Self.epsilon else { return }
        // The late line is this one, or the one right after it.
        var candidates = [b]
        if k + 1 < run.count, case .entry(let c) = run[k + 1] { candidates.append(c) }
        let explained = candidates.contains { c in
            guard c.event == "late", let gap = number(c.fields["gap"], allowText: true) else { return false }
            return c.t - a.t <= gap + silenceLimit + Self.epsilon
        }
        if !explained {
            fail(b.line, "nothing was logged for \(fmt(b.t - a.t)) s (from line \(a.line)); the longest quiet allowed is \(fmt(silenceLimit)) s.")
        }
    }

    // MARK: Events

    mutating func handle(_ e: Entry) {
        switch e.event {
        case "began": began(e)
        case "changed": changed(e)
        case "late": late(e)
        case "croak": croak(e)
        default: break                      // started, alive, drew, window, becameActive
        }
    }

    mutating func began(_ e: Entry) {
        guard let a = (e.fields["activity"] as? String).flatMap(Activity.init(rawValue:)) else {
            fail(e.line, "the \"began\" line does not say which activity the frog began with.")
            unsure = true
            return
        }
        if sawBegan { fail(e.line, "the routine began a second time.") }
        sawBegan = true
        beganAt = e.t
        activity = a; since = e.t; extra = 0; unsure = false
        firstChangeOpen = true
    }

    mutating func late(_ e: Entry) {
        guard let gap = number(e.fields["gap"], allowText: true), gap > 0 else {
            fail(e.line, "a \"late\" line does not say by how much.")
            return
        }
        report.lateChecks += 1
        extra = max(extra, gap - allowance)
    }

    mutating func croak(_ e: Entry) {
        guard !unsure, let a = activity, !Self.canCroak(a) else { return }
        fail(e.line, "the frog croaked while \(describe(a)).")
    }

    mutating func changed(_ e: Entry) {
        let f = e.fields
        guard let from = (f["from"] as? String).flatMap(Activity.init(rawValue:)),
              let to = (f["to"] as? String).flatMap(Activity.init(rawValue:)),
              let reason = (f["reason"] as? String).flatMap(Reason.init(rawValue:)),
              let idle = number(f["idle"], allowText: true), idle >= 0 else {
            fail(e.line, "this change line is missing something or says something that makes no sense, so it cannot be read.")
            unsure = true; firstChangeOpen = false
            return
        }
        var inputs = 0.0
        if from == .nap {
            guard let n = number(f["inputs"], allowText: true), n >= 0, n == n.rounded() else {
                fail(e.line, "a nap ended without saying how many checks had input, so this line cannot be read.")
                unsure = true; firstChangeOpen = false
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
        checkAwayStart(e, from: from, to: to, reason: reason, idle: idle)
        count(from: from, to: to, reason: reason, inputs: inputs)
        activity = to; since = e.t; extra = 0; unsure = false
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
        let openedAlone = firstChangeOpen && e.t - beganAt <= allowance + Self.epsilon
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
