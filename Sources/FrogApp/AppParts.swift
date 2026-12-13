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

    /// One-shot timer that still runs while a menu is open. A run loop `Timer` is too loose for
    /// redraws 1/30 s apart. Measured on this Mac with 60 chained 1/30 s waits: in a plain program
    /// it lands 41.7 ms apart (1/24 s) and, inside a running NSApplication like this one, 35.4 ms
    /// apart at the median, about 2 ms late each time with 6 to 9 ms worst cases.
    /// With `tolerance` 0 the wait is done by a strict dispatch timer without leeway, which was
    /// about 0.1 ms late (33.4 ms median). With a tolerance above 0 it is an ordinary dispatch
    /// timer with that much leeway, so the Mac may run it up to about the tolerance late, never
    /// early, and group it with other work. The action then runs on the main run loop in every
    /// common mode, which includes the menu's.
    public static let liveSchedule: Schedule = { after, tolerance, action in
        let token = Token()
        let timer = startTimer(after: after, tolerance: tolerance) {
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
    private nonisolated static func startTimer(after: TimeInterval, tolerance: TimeInterval,
                                               onMainLoop: @escaping @Sendable () -> Void) -> DispatchSourceTimer {
        let strict = !(tolerance > 0)
        let timer = DispatchSource.makeTimerSource(flags: strict ? .strict : [],
                                                   queue: DispatchQueue.global(qos: .userInteractive))
        timer.schedule(deadline: .now() + max(0, after),
                       leeway: strict ? .nanoseconds(0) : .nanoseconds(Int(min(tolerance, 3600) * 1e9)))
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
