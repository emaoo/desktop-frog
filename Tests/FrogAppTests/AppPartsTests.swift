import AppKit
import Testing
import FrogApp

/// Runs the main run loop in one mode until `done` or the time is up.
@MainActor private func spin(_ mode: RunLoop.Mode, for seconds: TimeInterval, until done: () -> Bool = { false }) {
    let end = Date(timeIntervalSinceNow: seconds)
    while !done() && Date() < end { RunLoop.main.run(mode: mode, before: min(end, Date(timeIntervalSinceNow: 0.01))) }
}

@MainActor @Test func theLiveScheduleFiresOnceAndNotEarly() {
    let schedule = AppParts.liveSchedule
    let clock = AppParts.liveClock
    let start = clock()
    var firedAt: [TimeInterval] = []
    _ = schedule(0.1, 0) { firedAt.append(clock()) }
    spin(.default, for: 1) { !firedAt.isEmpty }
    spin(.default, for: 0.2)
    #expect(firedAt.count == 1)
    #expect((firedAt.first ?? 0) - start >= 0.1)
    #expect((firedAt.first ?? 99) - start < 0.3)
}

@MainActor @Test func aCancelledLiveActionNeverFires() {
    var fired = 0
    let cancel = AppParts.liveSchedule(0.05, 0) { fired += 1 }
    cancel()
    spin(.default, for: 0.3)
    #expect(fired == 0)
    cancel()                    // cancelling twice is harmless
}

@MainActor @Test func theLiveScheduleKeepsWorkingWhileAMenuIsOpen() {
    // Menus run the loop in the event-tracking mode. Everything else in the app has to keep going.
    _ = NSApplication.shared            // the app has AppKit loaded, which is what makes this a run loop mode of its own
    var fired = false
    _ = AppParts.liveSchedule(0.05, 0) { fired = true }
    spin(.eventTracking, for: 1) { fired }
    #expect(fired)
}

@MainActor @Test func theLiveScheduleIsPreciseEnoughForThirtyRedrawsASecond() {
    let clock = AppParts.liveClock
    let beat = 1.0 / 30
    var stamps = [clock()]
    func next() {
        _ = AppParts.liveSchedule(beat, 0) {
            stamps.append(clock())
            if stamps.count < 31 { next() }
        }
    }
    next()
    spin(.default, for: 3) { stamps.count >= 31 }
    #expect(stamps.count == 31)
    let gaps = zip(stamps, stamps.dropFirst()).map { $1 - $0 }.sorted()
    #expect((gaps.first ?? 0) >= beat - 0.0005, "shortest gap \(gaps.first ?? 0)")
    let median = gaps[gaps.count / 2]
    #expect(median >= beat && median < beat + 0.003, "median gap \(median), all \(gaps)")
}

@MainActor @Test func anActionAlreadyQueuedWhenItIsCancelledNeverRuns() {
    _ = NSApplication.shared
    var fired = 0
    let cancel = AppParts.liveSchedule(0.02, 0) { fired += 1 }
    Thread.sleep(forTimeInterval: 0.15)         // the timer has gone off and its action is waiting in the run loop
    cancel()
    spin(.default, for: 0.2)
    #expect(fired == 0)
}

@MainActor @Test func theLiveAppWiresTheDevelopmentCopyOutOfTheStartupSetting() throws {
    // Under swift test the bundle is not the real app, so the real startup service must not be used.
    #expect(try AppParts.live(try LaunchOptions([])).login.status == .unavailable)
}

@MainActor @Test func theLiveAppPassesShowPoseOn() throws {
    #expect(try AppParts.live(try LaunchOptions([])).showPose == nil)
    #expect(try AppParts.live(try LaunchOptions(["--show-pose", "laptop"])).showPose == .laptop)
    #expect(try AppParts.live(try LaunchOptions(["--show-pose", "dangling"])).showPose == .dangling)
}

@MainActor @Test func aLooseWaitIsNeverEarlyAndRunsBeforeALaterOneAndMenusDoNotStopIt() {
    // Nothing here depends on how busy the machine is: "never early" holds however late it runs, and the
    // loose wait (due by 0.3 s) is compared with a strict one asked for at 1.5 s by ORDER, not by duration.
    _ = NSApplication.shared
    let clock = AppParts.liveClock
    for mode in [RunLoop.Mode.default, .eventTracking] {
        let start = clock()
        var order: [String] = []
        var looseAt: TimeInterval?
        _ = AppParts.liveSchedule(1.5, 0) { order.append("strict") }
        _ = AppParts.liveSchedule(0.2, 0.1) { order.append("loose"); looseAt = clock() }
        spin(mode, for: 5) { order.count == 2 }
        #expect(order == ["loose", "strict"], "details: \(order)")
        #expect((looseAt ?? 0) - start >= 0.2, "fired early: \((looseAt ?? 0) - start)")
    }
}

@MainActor @Test func aLooseWaitCanBeCancelledToo() {
    var fired = 0
    let cancel = AppParts.liveSchedule(0.05, 0.1) { fired += 1 }
    cancel()
    spin(.default, for: 0.4)
    #expect(fired == 0)
}
