import Foundation
import FrogArt
import FrogBody
import FrogBrain

/// The frog's life: asks the brain what to do once a second (and when a jump ends), plays what it
/// answers, and writes each change to the log. The brain decides; this only connects it to the
/// clock, the owner's input, the player and the log.
@MainActor final class Routine {
    private let parts: AppParts
    private let player: FrogPlayer
    private var brain: Brain
    private let startedAt: TimeInterval
    private var cancelCheck: (@MainActor () -> Void)?
    private var cancelJumpEnd: (@MainActor () -> Void)?
    private var jumpEndWaitedFor: TimeInterval?     // the jump end a timer is waiting for
    private var lastCheck: TimeInterval
    private var lastAlive: TimeInterval
    private var napInputs = 0                       // checks with input during the nap that is going on

    init(parts: AppParts, player: FrogPlayer) {
        self.parts = parts
        self.player = player
        startedAt = parts.clock()
        brain = Brain(now: startedAt, timings: parts.timings, seed: parts.seed)
        lastCheck = startedAt
        lastAlive = startedAt
    }

    func start() {
        parts.log.pinned(to: startedAt) {
            parts.log.write("began", ["activity": brain.activity.rawValue])
            player.play(Pose(brain.activity))
        }
        scheduleCheck()
    }

    // MARK: What happens

    /// The one-second check, and the one at the end of a jump. Only the one-second one schedules the next.
    private func check(regular: Bool) {
        if regular { cancelCheck = nil }
        let now = parts.clock()
        parts.log.pinned(to: now) {
            let gap = now - lastCheck
            if gap > parts.timings.checkAllowance {                 // before anything this check changes
                parts.log.write("late", ["gap": EventLog.number(gap)])
            }
            lastCheck = now
            let events = brain.tick(now: now, secondsSinceInput: readInput())
            // Counted for any activity and dropped at every change, so it is the nap's own count when a nap ends.
            if brain.lastTickHadInput { napInputs += 1 }
            apply(events, at: now)
            if now - lastAlive >= EventLog.aliveEvery {
                // After this check's changes, so it says where the frog is and what the check saw.
                parts.log.write("alive", ["activity": brain.activity.rawValue, "idle": EventLog.number(brain.idle(at: now))])
                lastAlive = now
            }
        }
        if regular { scheduleCheck() }
        scheduleJumpEnd()
    }

    func clicked() { hand { $0.clicked(now: $1) } }
    func macWoke() { hand { $0.macWoke(now: $1) } }

    /// A check that comes more than the allowance after the one before is written down, before anything
    /// it changes. A click or a wake that arrives during a stall is written down too, or what it changes would
    /// be logged with no sign that the app had been stuck. It does not count as a check: the check that
    /// follows measures the whole stall again, and the larger gap is the one the checker goes by.
    private func noteLateness(at now: TimeInterval, isCheck: Bool) {
        let gap = now - lastCheck
        if gap > parts.timings.checkAllowance {
            parts.log.write("late", ["gap": EventLog.number(gap)])
        }
        if isCheck { lastCheck = now }
    }

    private func hand(_ call: (inout Brain, TimeInterval) -> [BrainEvent]) {
        let now = parts.clock()
        parts.log.pinned(to: now) {
            noteLateness(at: now, isCheck: false)
            apply(call(&brain, now), at: now)
        }
        scheduleJumpEnd()
    }

    /// Everything the brain says comes through here: what is played, what is logged.
    private func apply(_ events: [BrainEvent], at now: TimeInterval) {
        for event in events {
            switch event {
            case .changed(let from, let to, let reason):
                var details = ["from": from.rawValue, "to": to.rawValue, "reason": reason.rawValue,
                               "idle": EventLog.number(brain.idle(at: now))]
                if from == .nap { details["inputs"] = "\(napInputs)" }
                parts.log.write("changed", details)
                napInputs = 0
                player.play(Pose(to))
            case .blink:
                player.blink()
            case .croak:
                parts.log.write("croak", [:])
                player.croak()
            }
        }
    }

    /// Seconds since input. A reading that makes no sense is clamped, so the log never gets a number it cannot hold.
    private func readInput() -> TimeInterval {
        let seconds = parts.input.secondsSinceInput()
        return seconds.isNaN ? 0 : min(max(0, seconds), 1e9)
    }

    // MARK: Waiting

    private func scheduleCheck() {
        cancelCheck?()
        cancelCheck = parts.schedule(1, 0.1) { [weak self] in self?.check(regular: true) }
    }

    /// A strict wait for the end of a jump, so it ends on time rather than up to a second late.
    /// A wait that comes a hair early is found again by the check it runs, and scheduled again.
    private func scheduleJumpEnd() {
        guard let end = brain.jumpEndsAt else {
            cancelJumpEnd?(); cancelJumpEnd = nil; jumpEndWaitedFor = nil
            return
        }
        if jumpEndWaitedFor == end { return }
        cancelJumpEnd?()
        jumpEndWaitedFor = end
        cancelJumpEnd = parts.schedule(max(0, end - parts.clock()), 0) { [weak self] in
            guard let self else { return }
            jumpEndWaitedFor = nil
            cancelJumpEnd = nil
            check(regular: false)
        }
    }
}
