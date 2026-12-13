import Foundation
import FrogArt
import FrogBody

/// Everything the app gets from outside, so tests can replace it.
@MainActor public struct AppParts {
    public var login: LoginService
    /// Seconds from one clock that only goes forward. The frog animates by it and the log is stamped by it.
    public var clock: () -> TimeInterval
    public var schedule: Schedule
    public var log: EventLog
    /// `--show-pose`: hold this pose instead of the frog's own behavior.
    public var showPose: Pose?

    public init(login: LoginService, clock: @escaping () -> TimeInterval, schedule: @escaping Schedule,
                log: EventLog, showPose: Pose? = nil) {
        self.login = login; self.clock = clock; self.schedule = schedule; self.log = log; self.showPose = showPose
    }

    public static let liveClock: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }

    /// One-shot timer, exact enough for redraws 1/30 s apart and still running while a menu is open.
    /// A run loop timer is not exact enough on this Mac (it lands 1/24 s apart, not 1/30), so
    /// the wait is done by a strict dispatch timer without leeway. Its action then runs on the
    /// main run loop in every common mode, which includes the menu's.
    public static let liveSchedule: Schedule = { after, action in
        let token = Token()
        let timer = startTimer(after: after) {
            MainActor.assumeIsolated {
                guard !token.cancelled else { return }
                action()
            }
        }
        return {
            token.cancelled = true
            timer.cancel()
        }
    }

    /// Runs `onMainLoop` once, on the main run loop in every common mode, `after` seconds from now.
    /// Not isolated to the main actor: the wait happens on another thread.
    private nonisolated static func startTimer(after: TimeInterval,
                                               onMainLoop: @escaping @Sendable () -> Void) -> DispatchSourceTimer {
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: DispatchQueue.global(qos: .userInteractive))
        timer.schedule(deadline: .now() + max(0, after), leeway: .nanoseconds(0))
        timer.setEventHandler {
            timer.cancel()
            let main = CFRunLoopGetMain()
            CFRunLoopPerformBlock(main, CFRunLoopMode.commonModes.rawValue, onMainLoop)
            CFRunLoopWakeUp(main)
        }
        timer.resume()
        return timer
    }

    @MainActor private final class Token { var cancelled = false }

    /// Throws if the log file cannot be opened. Each run's log begins with `started`.
    public static func live(_ options: LaunchOptions) throws -> AppParts {
        let log = try EventLog(path: options.log, clock: liveClock)
        let commit = Bundle.main.object(forInfoDictionaryKey: "FrogBuildCommit") as? String ?? "unknown"
        log.write("started", ["commit": commit])
        return AppParts(login: SystemLoginService(), clock: liveClock, schedule: liveSchedule,
                        log: log, showPose: options.showPose)
    }
}
