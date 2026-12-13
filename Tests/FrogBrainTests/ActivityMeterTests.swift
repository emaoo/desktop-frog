import Testing
import FrogBrain

/// A meter filled with one record per second at 0, 1, ... n-1; the first `withInput` have input.
private func filled(seconds n: Int, withInput: Int) -> ActivityMeter {
    var meter = ActivityMeter(window: 120, activeShare: 0.5)
    for i in 0..<n { meter.record(hadInput: i < withInput, at: Double(i)) }
    return meter
}

@Suite struct ActivityMeterTests {
    @Test func sixtyOfOneTwentyIsActive() {
        #expect(filled(seconds: 120, withInput: 60).level(at: 119) == .active)
    }
    @Test func fiftyNineOfOneTwentyIsBetween() {
        #expect(filled(seconds: 120, withInput: 59).level(at: 119) == .between)
    }
    @Test func oneSecondOfInputIsBetween() {
        #expect(filled(seconds: 120, withInput: 1).level(at: 119) == .between)
    }
    @Test func noInputIsQuiet() {
        #expect(filled(seconds: 120, withInput: 0).level(at: 119) == .quiet)
    }
    @Test func emptyMeterIsBetween() {
        #expect(ActivityMeter(window: 120, activeShare: 0.5).level(at: 0) == .between)
    }
    @Test func allInputIsActive() {
        #expect(filled(seconds: 120, withInput: 120).level(at: 119) == .active)
    }

    @Test func inputFrom121SecondsAgoIsForgotten() {
        var meter = ActivityMeter(window: 120, activeShare: 0.5)
        meter.record(hadInput: true, at: 0)
        for t in 1...121 { meter.record(hadInput: false, at: Double(t)) }
        #expect(meter.level(at: 121) == .quiet)
    }
    @Test func aRecordExactlyOneWindowOldIsForgotten() {
        var meter = ActivityMeter(window: 120, activeShare: 0.5)
        for t in 0...120 { meter.record(hadInput: t == 0, at: Double(t)) }   // the input is 120 s old
        #expect(meter.level(at: 120) == .quiet)
        var fresh = ActivityMeter(window: 120, activeShare: 0.5)
        for t in 0...119 { fresh.record(hadInput: t == 0, at: Double(t)) }   // 119 s old: still counts
        #expect(fresh.level(at: 119) == .between)
    }
    @Test func theWindowIsExactlyTheLastTwoMinutes() {
        // 121 records one second apart: the first has just left, 120 remain.
        // 60 recent records with input out of 120 is active; one fewer is not.
        var meter = ActivityMeter(window: 120, activeShare: 0.5)
        for t in 0...120 { meter.record(hadInput: t > 60, at: Double(t)) }   // inputs at 61...120 = 60
        #expect(meter.level(at: 120) == .active)
        var fewer = ActivityMeter(window: 120, activeShare: 0.5)
        for t in 0...120 { fewer.record(hadInput: t > 61, at: Double(t)) }   // 59
        #expect(fewer.level(at: 120) == .between)
    }
    @Test func shareIsOfRecordedSecondsNotOfTheWholeWindow() {
        // Only 10 seconds recorded, 5 with input: half of what was seen.
        var meter = ActivityMeter(window: 120, activeShare: 0.5)
        for t in 0..<10 { meter.record(hadInput: t < 5, at: Double(t)) }
        #expect(meter.level(at: 9) == .active)
    }
    @Test func askingLaterForgetsOldRecords() {
        var meter = ActivityMeter(window: 120, activeShare: 0.5)
        for t in 0..<10 { meter.record(hadInput: true, at: Double(t)) }
        #expect(meter.level(at: 9) == .active)
        #expect(meter.level(at: 200) == .between)    // everything has aged out: empty
        meter.record(hadInput: false, at: 200)
        #expect(meter.level(at: 200) == .quiet)
    }
    @Test func clearEmptiesTheMeter() {
        var meter = filled(seconds: 120, withInput: 120)
        meter.clear()
        #expect(meter.level(at: 119) == .between)
        meter.record(hadInput: false, at: 120)
        #expect(meter.level(at: 120) == .quiet)
    }
    @Test func aLongRunKeepsOnlyTheWindow() {
        // Many hours of mixed input; the answer depends only on the last two minutes.
        var meter = ActivityMeter(window: 120, activeShare: 0.5)
        for t in 0..<100_000 { meter.record(hadInput: true, at: Double(t)) }
        for t in 100_000..<100_120 { meter.record(hadInput: false, at: Double(t)) }
        #expect(meter.level(at: 100_119) == .quiet)
    }
    @Test func aDifferentShareAndWindowAreUsed() {
        var meter = ActivityMeter(window: 10, activeShare: 0.25)
        for t in 0..<10 { meter.record(hadInput: t < 3, at: Double(t)) }     // 3 of 10 >= 0.25
        #expect(meter.level(at: 9) == .active)
        var low = ActivityMeter(window: 10, activeShare: 0.25)
        for t in 0..<10 { low.record(hadInput: t < 2, at: Double(t)) }       // 2 of 10 < 0.25
        #expect(low.level(at: 9) == .between)
    }
}
