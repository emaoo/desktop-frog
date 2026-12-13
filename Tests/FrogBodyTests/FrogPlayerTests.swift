import Foundation
import Testing
import FrogArt
import FrogBody

/// A made-up clock and a made-up `schedule`. Moving the clock runs every action
/// that has come due, in order, with the clock set to the moment it was due.
/// Cancelled actions never run.
@MainActor final class FakeTime {
    struct Pending { let id: Int; let due: TimeInterval; let action: @MainActor () -> Void }
    var now: TimeInterval = 0
    private(set) var pending: [Pending] = []
    /// Every time the player asked for something: when it was asked for, and when it falls due.
    private(set) var requests: [(asked: TimeInterval, due: TimeInterval, tolerance: TimeInterval)] = []
    private(set) var cancels = 0
    /// How many actions have actually run.
    private(set) var ran = 0
    private var nextID = 0

    var schedule: Schedule {
        { [self] after, tolerance, action in
            nextID += 1
            let id = nextID
            requests.append((now, now + after, tolerance))
            pending.append(Pending(id: id, due: now + after, action: action))
            return { [self] in
                cancels += 1
                pending.removeAll { $0.id == id }
            }
        }
    }

    func advance(to target: TimeInterval) {
        while let next = pending.filter({ $0.due <= target + 1e-12 }).min(by: { ($0.due, $0.id) < ($1.due, $1.id) }) {
            pending.removeAll { $0.id == next.id }
            now = max(now, next.due)
            ran += 1
            next.action()
        }
        now = target
    }
}

@MainActor final class Drawn {
    struct Draw { let frame: Frame; let bounds: CellRect; let at: TimeInterval }
    var list: [Draw] = []
    var count: Int { list.count }
    var last: Draw? { list.last }
}

@MainActor private func makePlayer(_ time: FakeTime = FakeTime()) -> (FrogPlayer, FakeTime, Drawn) {
    let drawn = Drawn()
    let player = FrogPlayer(clock: { time.now }, schedule: time.schedule,
                            draw: { f, b in drawn.list.append(.init(frame: f, bounds: b, at: time.now)) })
    return (player, time, drawn)
}

private func laptopAt(_ t: TimeInterval) -> Frame { Animator.frame(Scene(pose: .laptop, elapsed: t)) }

@MainActor @Test func samePoseDoesNotRestart() {
    let (player, time, drawn) = makePlayer()
    player.play(.laptop)
    time.advance(to: 0.3)               // the typing hands swapped at 0.25
    #expect(drawn.last?.frame == laptopAt(0.3))
    #expect(laptopAt(0.3) != laptopAt(0.6))     // the two moments really look different
    player.play(.laptop)                // same pose: nothing happens
    #expect(drawn.count == 2)
    time.advance(to: 0.6)               // continues: hands swap back at 0.5; a restart would swap at 0.55
    #expect(drawn.list.map(\.at) == [0, 0.25, 0.5])
    #expect(drawn.last?.frame == laptopAt(0.6))
}

@MainActor @Test func newPoseRestarts() {
    let (player, time, drawn) = makePlayer()
    player.play(.laptop)
    time.advance(to: 0.3)
    player.play(.sitting)
    player.play(.laptop)                // another pose came between: this one begins again
    #expect(drawn.last?.frame == laptopAt(0))
    #expect(laptopAt(0) != laptopAt(0.3))
    time.advance(to: 0.5)               // the hands swap 0.25 s after the new start (0.55 is not yet there)
    #expect(drawn.last?.frame == laptopAt(0))
    time.advance(to: 0.56)
    #expect(drawn.last?.frame == laptopAt(0.25))
}

@MainActor @Test func pausedDrawsNothing() {
    let (player, time, drawn) = makePlayer()
    player.play(.laptop)                // the hands swap every 0.25 s, so a timer is running
    #expect(drawn.count == 1 && time.pending.count == 1)
    player.isPaused = true
    #expect(time.pending.isEmpty)
    for _ in 0..<100 { player.refresh() }
    player.blink(); player.croak(); player.play(.laptop); player.play(.jumping)
    player.still = true; player.still = false; player.maxLift = 3
    time.advance(to: 60)
    #expect(drawn.count == 1)           // only the first, before pausing
    #expect(time.pending.isEmpty)       // and no timer left running while paused
    #expect(time.ran == 0)              // and none of them ran
    #expect(player.isPaused)
}

@MainActor @Test func unpausingDrawsOnce() {
    let (player, time, drawn) = makePlayer()
    player.isPaused = true
    player.play(.laptop)
    for _ in 0..<100 { player.refresh() }
    time.advance(to: 0.3)
    #expect(drawn.count == 0)
    player.isPaused = false
    #expect(drawn.count == 1)
    #expect(drawn.last?.frame == laptopAt(0.3))     // the moment it comes back, not the moment it left
    player.isPaused = false             // already running: nothing more
    #expect(drawn.count == 1)
    #expect(time.pending.count == 1)    // and the beat carries on
    time.advance(to: 0.5)
    #expect(drawn.count == 2)
}

@MainActor @Test func unpausingRedrawsEvenWhenThePictureIsTheSame() {
    let (player, _, drawn) = makePlayer()
    player.play(.sitting)
    player.isPaused = true
    player.isPaused = false
    #expect(drawn.count == 2)           // the window was hidden: it needs the picture again
}

@MainActor @Test func unchangedFrameIsNotRedrawn() {
    let (player, time, drawn) = makePlayer()
    player.play(.sitting)
    for _ in 0..<5 { player.refresh() }
    time.advance(to: 100)
    #expect(drawn.count == 1)           // a sitting frog that isn't blinking is one picture, however long
    #expect(time.pending.isEmpty)
    #expect(time.requests.isEmpty)      // and no timer is ever asked for
}

@MainActor @Test func oneActionAtATime() {
    let (player, time, _) = makePlayer()
    player.play(.laptop)
    #expect(time.pending.count == 1)
    #expect(time.pending[0].due == 0.25)
    player.play(.sleeping)              // a new pose cancels the laptop's action
    #expect(time.pending.count == 1)
    #expect(time.pending[0].due == 0.54)        // the first z appears
    for _ in 0..<10 { player.refresh() }
    #expect(time.pending.count == 1)
    player.blink(); player.croak()
    #expect(time.pending.count == 1)    // sleeping ignores them, and there is still just one timer
    player.play(.laptop)
    player.blink()
    player.croak()
    #expect(time.pending.count == 1)
    #expect(time.pending[0].due == time.now + 0.18)     // the blink ends before the hands swap
    player.isPaused = true
    #expect(time.pending.isEmpty)
    player.isPaused = false
    #expect(time.pending.count == 1)
    player.still = true
    #expect(time.pending.isEmpty)       // nothing changes by itself while still
    player.still = false
    #expect(time.pending.count == 1)
}

@MainActor @Test func aCancelledActionNeverFires() {
    let (player, time, drawn) = makePlayer()
    player.play(.laptop)                // would fire at 0.25
    player.play(.sitting)               // cancels it
    #expect(drawn.count == 2)
    time.advance(to: 5)
    #expect(drawn.count == 2)
    #expect(time.ran == 0)              // it did not even run, and then do nothing
}

@MainActor @Test func blinkPlaysOnceThenStops() {
    let (player, time, drawn) = makePlayer()
    player.play(.sitting)
    time.advance(to: 4)
    player.blink()
    #expect(drawn.count == 2)
    #expect(drawn.last?.frame == Animator.frame(Scene(pose: .sitting, elapsed: 4, sinceBlink: 0)))
    time.advance(to: 10)
    #expect(drawn.list.map(\.at) == [0, 4, 4.18])
    #expect(drawn.last?.frame == Animator.frame(Scene(pose: .sitting, elapsed: 4.18)))
    #expect(time.pending.isEmpty)
}

@MainActor @Test func croakPlaysItsPhases() {
    let (player, time, drawn) = makePlayer()
    player.play(.sitting)
    time.advance(to: 2)
    player.croak()
    time.advance(to: 10)
    // throat puffs at once, relaxes at 0.47, puffs again at 0.68, relaxes at 1.26
    let times = drawn.list.map(\.at)
    let expected: [TimeInterval] = [0, 2, 2.47, 2.68, 3.26]
    #expect(times.count == 5 && zip(times, expected).allSatisfy { abs($0 - $1) < 1e-9 }, "details: \(times)")
    #expect(time.pending.isEmpty)
}

@MainActor @Test func windowChangesWithThePicture() {
    let (player, time, drawn) = makePlayer()
    player.maxLift = 5
    player.play(.jumping)
    #expect(drawn.last?.bounds == Animator.bounds(.jumping, maxLift: 5))
    #expect(Animator.bounds(.jumping, maxLift: 5) != Animator.bounds(.jumping, maxLift: 15))
    player.play(.sleeping)
    #expect(drawn.last?.bounds == Animator.bounds(.sleeping, maxLift: 5))
    #expect(drawn.last?.frame == Animator.frame(Scene(pose: .sleeping, elapsed: 0, maxLift: 5)))
    player.maxLift = 15
    player.play(.jumping)
    #expect(drawn.last?.bounds == Animator.bounds(.jumping, maxLift: 15))
    time.advance(to: 100)
    for d in drawn.list.dropFirst(3) { #expect(d.bounds == Animator.bounds(.jumping, maxLift: 15)) }
}

@MainActor @Test func stillShowsOnePictureAndNoTimers() {
    let (player, time, drawn) = makePlayer()
    player.still = true
    player.play(.dangling)
    time.advance(to: 10)
    #expect(drawn.count == 1)
    #expect(drawn.last?.frame == Animator.frame(Scene(pose: .dangling, elapsed: 0, still: true)))
    #expect(time.requests.isEmpty)
}

@MainActor @Test func pausingMidJumpThenResumingShowsTheCurrentMoment() {
    let (player, time, drawn) = makePlayer()
    player.play(.jumping)
    time.advance(to: 0.7)
    player.isPaused = true
    let before = drawn.count
    time.advance(to: 5)
    #expect(drawn.count == before)
    player.isPaused = false
    #expect(drawn.count == before + 1)
    #expect(drawn.last?.frame == Animator.frame(Scene(pose: .jumping, elapsed: 5)))
    #expect(time.pending.isEmpty)       // the jump is long over: nothing more to draw
}

@MainActor @Test func jumpOnScreen() {
    let (player, time, drawn) = makePlayer()
    player.play(.jumping)
    time.advance(to: 4)

    // Between takeoff (0.576) and landing (1.792): 37 redraws, 1/30 s apart, the last exactly at landing.
    let air = time.requests.map(\.due).filter { $0 > 0.576 + 1e-9 && $0 <= 1.792 + 1e-9 }
    #expect(air.count == 37)
    #expect(abs(air.last! - 1.792) < 1e-9)
    #expect(abs(air.first! - (0.576 + 1.0 / 30)) < 1e-9)
    var previous = 0.576
    for due in air {
        #expect(due - previous <= 1.0 / 30 + 1e-9, "gap \(due - previous) before \(due)")
        previous = due
    }
    // every beat but the last is a full 1/30 s: not a faster rate, not a slower one
    for pair in zip(air, air.dropFirst()).dropLast() { #expect(abs((pair.1 - pair.0) - 1.0 / 30) < 1e-9) }

    // Every picture, and the window around it, is the right one for the moment it was drawn.
    #expect(drawn.count > 30)
    for d in drawn.list {
        #expect(d.frame == Animator.frame(Scene(pose: .jumping, elapsed: d.at)), "at \(d.at)")
        #expect(d.bounds == Animator.bounds(.jumping, maxLift: 15), "at \(d.at)")
    }

    // After landing the beat stops: next the frog stands up (1.984) and the heart goes (2.56). Then nothing.
    let after = time.requests.map(\.due).filter { $0 > 1.792 + 1e-9 }
    #expect(after.count == 2)
    #expect(abs(after[0] - 1.984) < 1e-9 && abs(after[1] - 2.56) < 1e-9)
    #expect(time.pending.isEmpty)
    // before takeoff: crouch at 0.32, then takeoff at 0.576
    let before = time.requests.map(\.due).filter { $0 <= 0.576 + 1e-9 }
    #expect(before.count == 2 && abs(before[0] - 0.32) < 1e-9 && abs(before[1] - 0.576) < 1e-9)
}

@MainActor @Test func aBlinkDoesNotCarryOverToANewPose() {
    let (player, time, drawn) = makePlayer()
    player.play(.sitting)
    player.blink()
    player.croak()
    player.play(.laptop)                // 0.05 s into the blink, but a new pose: eyes open, throat flat
    #expect(drawn.last?.frame == laptopAt(0))
    time.advance(to: 3)
    #expect(drawn.list.allSatisfy { $0.frame != Animator.frame(Scene(pose: .laptop, elapsed: $0.at, sinceBlink: 0)) })
    #expect(drawn.list.dropFirst(3).allSatisfy { $0.frame == laptopAt($0.at) })
}

@MainActor @Test func maxLiftShapesTheWholeJump() {
    let (player, time, drawn) = makePlayer()
    player.maxLift = 5
    player.play(.jumping)
    time.advance(to: 4)
    #expect(drawn.count > 20)
    for d in drawn.list {
        #expect(d.frame == Animator.frame(Scene(pose: .jumping, elapsed: d.at, maxLift: 5)), "at \(d.at)")
    }
    // and it is not the same jump as the full-height one
    #expect(drawn.list.contains { $0.frame != Animator.frame(Scene(pose: .jumping, elapsed: $0.at, maxLift: 15)) })
}

@MainActor @Test func aWaitMayRunLateByATenthOfItSelfAndNeverMoreThanATenthOfASecond() {
    // Worked out by hand: a tenth of the wait, capped at 0.1 s; a jump allows nothing.
    let cases: [(wait: TimeInterval, tolerance: TimeInterval)] = [(0.18, 0.018), (0.5, 0.05), (1, 0.1), (1.0001, 0.1), (5, 0.1), (600, 0.1), (0, 0)]
    for c in cases {
        #expect(abs(FrogPlayer.tolerance(forWait: c.wait, jumping: false) - c.tolerance) < 1e-12, "wait \(c.wait)")
        #expect(FrogPlayer.tolerance(forWait: c.wait, jumping: true) == 0, "wait \(c.wait) in a jump")
    }
    #expect(FrogPlayer.tolerance(forWait: -3, jumping: false) == 0)
}

@MainActor @Test func everyWaitDuringAJumpIsStrict() {
    let (player, time, _) = makePlayer()
    player.play(.jumping)
    time.advance(to: 4)
    #expect(time.requests.count > 40)
    #expect(time.requests.allSatisfy { $0.tolerance == 0 }, "details: \(time.requests)")
}

@MainActor @Test func otherWaitsCarryTheirTolerance() {
    let (player, time, _) = makePlayer()
    player.play(.laptop)                // the hands swap 0.25 s in
    #expect(time.requests.count == 1 && abs(time.requests[0].due - 0.25) < 1e-9 && abs(time.requests[0].tolerance - 0.025) < 1e-9)
    player.blink()                      // the blink ends 0.18 s from now
    #expect(abs(time.requests.last!.tolerance - 0.018) < 1e-9, "details: \(time.requests)")
    player.play(.sleeping)              // the first z, 0.54 s in
    #expect(abs(time.requests.last!.due - 0.54) < 1e-9 && abs(time.requests.last!.tolerance - 0.054) < 1e-9)
    // a jump is strict, and the frog sitting again afterwards is loose again
    player.play(.jumping)
    #expect(time.requests.last!.tolerance == 0)
    time.advance(to: 10)
    player.play(.sitting)
    player.blink()
    #expect(abs(time.requests.last!.tolerance - 0.018) < 1e-9)
}
