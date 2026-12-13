import Testing
import FrogBrain

/// The app counts a nap's checks with input by asking the brain, so the rule exists once.
@Suite struct BrainInputReportTests {
    @Test func noCheckYetCountsNoInput() {
        #expect(Brain(now: 0, seed: 1).lastTickHadInput == false)
    }

    @Test func aCheckCountsInputExactlyAsTheMeterDoes() {
        var brain = Brain(now: 0, timings: routineOnly(), seed: 1)
        _ = brain.tick(now: 1, secondsSinceInput: 1.0)        // input exactly one check ago counts
        #expect(brain.lastTickHadInput)
        _ = brain.tick(now: 2, secondsSinceInput: 1.01)       // a hair more does not
        #expect(!brain.lastTickHadInput)
        _ = brain.tick(now: 3, secondsSinceInput: 0)
        #expect(brain.lastTickHadInput)
        _ = brain.tick(now: 4, secondsSinceInput: 500)
        #expect(!brain.lastTickHadInput)
    }

    @Test func theGapSinceTheLastCheckIsWhatCounts() {
        var brain = Brain(now: 0, timings: routineOnly(), seed: 1)
        _ = brain.tick(now: 5, secondsSinceInput: 4.9)         // a late check, 5 s after the last
        #expect(brain.lastTickHadInput)
        _ = brain.tick(now: 10, secondsSinceInput: 5.1)
        #expect(!brain.lastTickHadInput)
    }

    @Test func aCallThatIsNotACheckLeavesItAlone() {
        var brain = Brain(now: 0, timings: routineOnly(), seed: 1)
        _ = brain.tick(now: 1, secondsSinceInput: 0.5)
        _ = brain.clicked(now: 1.5)
        #expect(brain.lastTickHadInput)
        _ = brain.macWoke(now: 1.6)
        #expect(brain.lastTickHadInput)
    }
}
