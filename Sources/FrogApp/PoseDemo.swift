import Foundation
import FrogArt
import FrogBody

/// `--show-pose NAME`, for development only: holds one pose on the real screen so
/// it can be compared with the reference. The frog's own decisions come in later
/// tasks; none of this is how the real frog behaves.
@MainActor public final class PoseDemo {
    // Development timings only. Behavior timing lives in Timings.swift and animation
    // timing in Animator.swift; these exist so that every pose can be seen soon.
    public static let blinkEvery: TimeInterval = 4          // sitting and laptop
    public static let croakEvery: TimeInterval = 10         // sitting and laptop
    public static let sittingBetweenJumps: TimeInterval = 1 // jumping repeats

    private let pose: Pose
    private let player: FrogPlayer
    private let schedule: Schedule

    public init(pose: Pose, player: FrogPlayer, schedule: @escaping Schedule) {
        self.pose = pose; self.player = player; self.schedule = schedule
    }

    public func start() {
        player.play(pose)
        switch pose {
        case .sitting, .laptop:
            every(Self.blinkEvery) { [player] in player.blink() }
            every(Self.croakEvery) { [player] in player.croak() }
        case .jumping:
            jump()
        case .sleeping, .dangling:
            break
        }
    }

    private func every(_ seconds: TimeInterval, _ action: @escaping @MainActor () -> Void) {
        _ = schedule(seconds, FrogPlayer.tolerance(forWait: seconds, jumping: false)) { [weak self] in
            action()
            self?.every(seconds, action)
        }
    }

    private func jump() {
        player.play(.jumping)
        _ = schedule(Animator.jumpLength, FrogPlayer.tolerance(forWait: Animator.jumpLength, jumping: true)) { [weak self] in
            guard let self else { return }
            player.play(.sitting)
            let rest = Self.sittingBetweenJumps
            _ = schedule(rest, FrogPlayer.tolerance(forWait: rest, jumping: false)) { [weak self] in self?.jump() }
        }
    }
}
