import Foundation
import Testing
import FrogArt
import FrogBody
import FrogApp

@MainActor private final class Seen { var draws: [(frame: Frame, at: TimeInterval)] = [] }

/// Starts a demo and keeps it alive for the body, as the app does.
@MainActor private func withDemo(_ pose: Pose, _ body: (FakeTime, Seen) -> Void) {
    let time = FakeTime(), seen = Seen()
    let player = FrogPlayer(clock: { time.now }, schedule: time.schedule, draw: { f, _ in seen.draws.append((f, time.now)) })
    let demo = PoseDemo(pose: pose, player: player, schedule: time.schedule)
    demo.start()
    withExtendedLifetime(demo) { body(time, seen) }
}

private func near(_ a: [TimeInterval], _ b: [TimeInterval]) -> Bool {
    a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-9 }
}

@MainActor @Test func theDevelopmentTimingsAreTheOnesAskedFor() {
    #expect(PoseDemo.blinkEvery == 4 && PoseDemo.croakEvery == 10 && PoseDemo.sittingBetweenJumps == 1)
}

@MainActor @Test func sittingBlinksEveryFourSecondsAndCroaksEveryTen() {
    withDemo(.sitting) { time, seen in
    time.advance(to: 13)
    // start; blink at 4 and 8 (each 0.18 long); croak at 10 (changes at 0.47, 0.68, 1.26); blink at 12
    #expect(near(seen.draws.map(\.at), [0, 4, 4.18, 8, 8.18, 10, 10.47, 10.68, 11.26, 12, 12.18]), "details: \(seen.draws.map(\.at))")
    #expect(seen.draws[1].frame == Animator.frame(Scene(pose: .sitting, elapsed: 4, sinceBlink: 0)))
    #expect(seen.draws[5].frame == Animator.frame(Scene(pose: .sitting, elapsed: 10, sinceCroak: 0)))
    }
}

@MainActor @Test func laptopBlinksAndCroaksToo() {
    withDemo(.laptop) { time, seen in
    time.advance(to: 11)
    #expect(seen.draws.contains { abs($0.at - 4) < 1e-9
        && $0.frame == Animator.frame(Scene(pose: .laptop, elapsed: 4, sinceBlink: 0)) })
    #expect(seen.draws.contains { abs($0.at - 10) < 1e-9
        && $0.frame == Animator.frame(Scene(pose: .laptop, elapsed: 10, sinceCroak: 0)) })
    }
}

@MainActor @Test func jumpingRepeatsWithOneSecondOfSittingBetween() {
    withDemo(.jumping) { time, seen in
    @MainActor func frame(at t: TimeInterval) -> Frame? { seen.draws.last { $0.at <= t + 1e-9 }?.frame }
    let sitting = Animator.frame(Scene(pose: .sitting, elapsed: 0))
    let readyToJump = Animator.frame(Scene(pose: .jumping, elapsed: 0))
    #expect(sitting != readyToJump)
    time.advance(to: 3.1)
    #expect(frame(at: 3.1) == Animator.frame(Scene(pose: .jumping, elapsed: 3.1)))
    time.advance(to: 3.2)               // the jump is over; one second of sitting
    #expect(frame(at: 3.2) == sitting)
    time.advance(to: 4.1)
    #expect(frame(at: 4.1) == sitting)
    time.advance(to: 4.2)               // and again
    #expect(frame(at: 4.2) == readyToJump)
    time.advance(to: 4.2 + 0.576 + 0.7)
    #expect(frame(at: 4.2 + 0.576 + 0.7) == Animator.frame(Scene(pose: .jumping, elapsed: 0.7 + 0.576)))   // in the air
    time.advance(to: 7.4)
    #expect(frame(at: 7.4) == sitting)
    time.advance(to: 8.4)
    #expect(frame(at: 8.4) == readyToJump)
    }
}

@MainActor @Test func sleepingAndDanglingJustPlay() {
    for pose in [Pose.sleeping, .dangling] {
        withDemo(pose) { time, seen in
        time.advance(to: 40)
        #expect(!seen.draws.isEmpty)
        #expect(seen.draws.allSatisfy { d in
            d.frame == Animator.frame(Scene(pose: pose, elapsed: d.at)) })      // no blink or croak ever shows
        #expect(time.pending.count == 1)        // only the player's own next change
        }
    }
}

@MainActor @Test func theDemosOwnWaitsFollowTheSameToleranceRule() {
    withDemo(.jumping) { time, _ in
        time.advance(to: 5)
        // the jump's 3.2 s is strict, the 1 s of sitting may be 0.1 s late
        #expect(time.requests.contains { $0.after == 3.2 && $0.tolerance == 0 }, "details: \(time.requests)")
        #expect(time.requests.contains { $0.after == 1 && abs($0.tolerance - 0.1) < 1e-12 }, "details: \(time.requests)")
    }
    withDemo(.sitting) { time, _ in
        #expect(time.requests.contains { $0.after == 4 && abs($0.tolerance - 0.1) < 1e-12 }, "details: \(time.requests)")
        #expect(time.requests.contains { $0.after == 10 && abs($0.tolerance - 0.1) < 1e-12 }, "details: \(time.requests)")
    }
}
