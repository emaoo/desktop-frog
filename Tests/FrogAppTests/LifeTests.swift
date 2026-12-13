import Foundation
import Testing
import FrogApp
import FrogBody
import FrogBrain

// The whole chain without a real clock: the app controller, with a made-up clock and a made-up owner, lives
// through hours of life; the log it writes goes to the checker, and what the checker counts is compared with
// what the script of the owner's life says must have happened.

/// One stretch of the owner's life, in seconds.
private enum Phase {
    case typing(Int)                     // typing every second
    case away(Int, wake: Int?)           // not touching anything; the Mac may wake `wake` seconds in
}

private func plan(speed: Double) -> [Phase] {
    func s(_ x: Double) -> Int { max(1, Int((x / speed).rounded())) }
    // At speed 60 the same life is shorter: five seconds of silence are five minutes.
    return [.typing(s(6000)), .away(s(800), wake: nil),
            .typing(s(1200)), .away(s(900), wake: s(450)),          // wakes in the away sleep; away sleeps again later
            .typing(s(1500)), .away(s(700), wake: s(100)),          // wakes before the away sleep began
            .typing(s(1500))]
}

private struct Life {
    var typedAt: [Double] = []           // every moment the owner touched something, including clicks
    var wakes = 0, clicks = 0
    var end = 0
}

@MainActor private func live(speed: Double, seed: UInt64, path: String, clickAt: [Double]) -> Life {
    var life = Life()
    let time = FakeTime()
    let input = FakeInput(time)
    let parts = AppParts.fake(time: time, logPath: path, input: input, timings: Timings.standard.spedUp(by: speed), seed: seed)
    parts.log.write("started", ["commit": "life", "speed": EventLog.number(speed), "seed": "\(seed)"])
    withLaunchedFrog(time: time, parts: parts) { controller, _ in
        var second = 0
        var clicksLeft = clickAt.sorted()
        @MainActor func click(before limit: Double) {
            while let c = clicksLeft.first, c < limit {
                clicksLeft.removeFirst()
                time.advance(to: c)
                input.touch(); life.typedAt.append(c)
                controller.clicked(); life.clicks += 1
            }
        }
        for phase in plan(speed: speed) {
            switch phase {
            case .typing(let n):
                for _ in 0..<n {
                    click(before: Double(second) + 0.5)
                    time.advance(to: Double(second) + 0.5)
                    input.touch(); life.typedAt.append(time.now)
                    click(before: Double(second + 1))
                    time.advance(to: Double(second + 1))
                    second += 1
                }
            case .away(let n, let wake):
                for i in 0..<n {
                    if i == wake {
                        time.advance(to: Double(second) + 0.25)
                        controller.macWoke(); life.wakes += 1
                    }
                    time.advance(to: Double(second + 1))
                    second += 1
                }
            }
        }
        life.end = second
    }
    return life
}

private struct Seen { let t: Double; let from, to, reason: String; let inputs: Int? }
private func changes(_ path: String) throws -> [Seen] {
    try readLog(path).filter { $0["event"] as? String == "changed" }.map {
        Seen(t: $0["t"] as? Double ?? -1, from: $0["from"] as? String ?? "", to: $0["to"] as? String ?? "",
             reason: $0["reason"] as? String ?? "", inputs: ($0["inputs"] as? String).flatMap { Int($0) })
    }
}

private func fileLines(_ path: String) throws -> [String] {
    try String(contentsOfFile: path, encoding: .utf8).split(separator: "\n", omittingEmptySubsequences: false).map(String.init).filter { !$0.isEmpty }
}

private struct Totals { var napsWithInput = 0, napToAway = 0 }

@MainActor private func liveOneLifeAndCheckIt(speed: Double, seed: UInt64) throws -> Totals {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    // two clicks while the owner is typing, at moments that fall in the middle of a second
    let life = live(speed: speed, seed: seed, path: path, clickAt: [2000.0, 5000.0, 7500.0].map { Double(Int($0 / speed)) + 0.25 })
    let report = LogChecker.check(try fileLines(path), timings: Timings.standard.spedUp(by: speed))
    #expect(report.violations.isEmpty, "seed \(seed) speed \(speed): \(report.violations)")
    #expect(report.lateChecks == 0)
    #expect(report.lasted <= Double(life.end) && report.lasted > Double(life.end) - 61, "lasted \(report.lasted) of \(life.end)")

    let all = try changes(path)
    // What the script says: three silences end with the owner coming back after an away sleep
    #expect(report.awaySleeps == 3, "details: \(report.awaySleeps)")
    #expect(all.filter { $0.reason == "macWoke" }.count == life.wakes && life.wakes == 2)
    #expect(all.filter { $0.reason == "clicked" }.count == life.clicks)
    #expect(all.filter { $0.reason == "jumpEnded" }.count == life.clicks)

    // Naps: how many checks saw input, worked out from when the owner touched things, not from the app
    var expectedNapsWithInput = 0
    var begun: Double?
    for c in all {
        if c.to == "nap" { begun = c.t }
        if c.from == "nap", let start = begun {
            if c.reason == "timeUp" || c.reason == "ownerAway" {
                let seen = life.typedAt.filter { $0 > start && $0 <= c.t }.count
                #expect(c.inputs == seen, "a nap from \(start) to \(c.t) had \(seen) inputs, the log says \(String(describing: c.inputs))")
                if seen > 0 { expectedNapsWithInput += 1 }
            }
            begun = nil
        }
    }
    #expect(report.napsWithInput == expectedNapsWithInput, "\(report.napsWithInput) against \(expectedNapsWithInput)")
    return Totals(napsWithInput: report.napsWithInput,
                  napToAway: all.filter { $0.from == "nap" && $0.to == "awaySleep" }.count)
}

@MainActor @Test(arguments: [1.0, 60.0]) func hoursOfMadeUpLifeLeaveALogThatTheCheckerPassesAndCountsCorrectly(speed: Double) throws {
    var sum = Totals()
    for seed in 1...(speed == 1 ? 4 : 10) as ClosedRange<UInt64> {
        let one = try liveOneLifeAndCheckIt(speed: speed, seed: seed)
        sum.napsWithInput += one.napsWithInput
        sum.napToAway += one.napToAway
    }
    // never vacuous: across the lives, the situations the checker must tell apart did happen
    #expect(sum.napToAway > 0, "no nap turned into an away sleep at speed \(speed)")
    #expect(sum.napsWithInput > 0, "no nap had input at speed \(speed)")
}

@MainActor @Test func aLogThatIsContinuedStillChecksTheLastRunOnly() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    _ = live(speed: 60, seed: 1, path: path, clickAt: [])
    let first = try fileLines(path)
    _ = live(speed: 60, seed: 2, path: path, clickAt: [])           // a second run, its clock starting at zero again
    let both = try fileLines(path)
    #expect(both.count > first.count)
    // the first run's lines have no `started` of their own here: the app's live parts write it
    let report = LogChecker.check(both, timings: Timings.standard.spedUp(by: 60))
    #expect(report.violations.isEmpty, "details: \(report.violations)")
}
