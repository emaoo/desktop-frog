import Foundation
import FrogArt

/// Runs `action` after `after` seconds. `tolerance` is how late it may run, in seconds, and it
/// never runs early: 0 asks for the strictest timer there is, above 0 lets the Mac group the wait
/// with others. The result cancels it, and is safe to call after the action has run.
public typealias Schedule = @MainActor (_ after: TimeInterval, _ tolerance: TimeInterval,
                                        _ action: @escaping @MainActor () -> Void) -> (@MainActor () -> Void)

/// Plays one pose at a time: works out the picture for now, draws it only if it
/// changed, and keeps exactly one timer for the next change. Nothing runs at a
/// constant rate; a sitting frog that isn't blinking has no timer at all.
/// It decides nothing about *when* a pose happens.
@MainActor public final class FrogPlayer {
    private let clock: () -> TimeInterval
    private let schedule: Schedule
    private let draw: (Frame, CellRect) -> Void

    public private(set) var pose = Pose.sitting
    private var poseStart: TimeInterval
    private var blinkStart, croakStart: TimeInterval?
    private var cancelNext: (@MainActor () -> Void)?
    private var hasPlayed = false          // so the first `play(.sitting)` still begins
    private var drawnFrame: Frame?
    private var drawnBounds: CellRect?

    /// While paused nothing is drawn and no timer runs. Unpausing draws the
    /// current picture once, even if it looks the same: the window was hidden.
    public var isPaused = false {
        didSet {
            guard isPaused != oldValue else { return }
            if isPaused { stopTimer() } else { drawnFrame = nil; refresh() }
        }
    }
    /// Reduce Motion: one picture, no changes.
    public var still = false { didSet { if still != oldValue { refresh() } } }
    /// How high a jump goes, in art pixels, 0...15.
    public var maxLift = 15 { didSet { if maxLift != oldValue { refresh() } } }

    public init(clock: @escaping () -> TimeInterval, schedule: @escaping Schedule,
                draw: @escaping (Frame, CellRect) -> Void) {
        self.clock = clock; self.schedule = schedule; self.draw = draw
        poseStart = clock()
    }

    /// The same pose again changes nothing: it keeps its elapsed time. Another pose begins at once.
    public func play(_ new: Pose) {
        guard new != pose || !hasPlayed else { return }
        hasPlayed = true
        pose = new
        poseStart = clock()
        blinkStart = nil; croakStart = nil
        refresh()
    }

    public func blink() { blinkStart = clock(); refresh() }
    public func croak() { croakStart = clock(); refresh() }

    /// Draws if the picture or its window changed, and schedules the one timer for the next change.
    public func refresh() {
        stopTimer()
        guard hasPlayed, !isPaused else { return }
        let now = clock()
        if let b = blinkStart, now - b >= Animator.blinkLength { blinkStart = nil }
        if let c = croakStart, now - c >= Animator.croakLength { croakStart = nil }
        let scene = Scene(pose: pose, elapsed: now - poseStart,
                          sinceBlink: blinkStart.map { now - $0 }, sinceCroak: croakStart.map { now - $0 },
                          maxLift: maxLift, still: still)
        let frame = Animator.frame(scene), bounds = Animator.bounds(pose, maxLift: maxLift)
        if frame != drawnFrame || bounds != drawnBounds {
            drawnFrame = frame; drawnBounds = bounds
            draw(frame, bounds)
        }
        if let delay = Animator.nextChange(scene) {
            let wait = max(0, delay)
            cancelNext = schedule(wait, Self.tolerance(forWait: wait, jumping: pose == .jumping)) { [weak self] in
                self?.cancelNext = nil
                self?.refresh()
            }
        }
    }

    /// How late a wait of `delay` seconds may run: nothing during a jump, whose redraws must be
    /// exact, otherwise a tenth of the wait and at most 0.1 s.
    public static func tolerance(forWait delay: TimeInterval, jumping: Bool) -> TimeInterval {
        jumping ? 0 : min(max(0, delay) / 10, 0.1)
    }

    private func stopTimer() {
        cancelNext?()
        cancelNext = nil
    }
}
