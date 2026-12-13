import Testing
import Foundation
import FrogArt
import FrogBody
import FrogApp
import FrogBrain

@MainActor final class FakeLogin: LoginService {
    private var current: LoginStatus
    /// How many times the app asked for the real status (it asks each time the menu opens).
    private(set) var statusReads = 0
    var status: LoginStatus { get { statusReads += 1; return current } set { current = newValue } }
    var failOnTurnOn = false, failOnTurnOff = false
    /// What the system says right after it refuses a change (it may say something new, like "needs approval").
    var statusAfterRefusal: LoginStatus?
    var turnedOn = 0, turnedOff = 0, settingsOpened = 0
    var turnOnAttempts = 0, turnOffAttempts = 0
    struct Refused: Error {}
    init(_ status: LoginStatus = .off) { current = status }
    func turnOn() throws {
        turnOnAttempts += 1
        if failOnTurnOn { if let s = statusAfterRefusal { status = s }; throw Refused() }
        turnedOn += 1; status = .on
    }
    func turnOff() throws {
        turnOffAttempts += 1
        if failOnTurnOff { if let s = statusAfterRefusal { status = s }; throw Refused() }
        turnedOff += 1; status = .off
    }
    func openSettings() { settingsOpened += 1 }
}

/// A made-up clock and a made-up `schedule`. Moving the clock runs every action
/// that has come due, in order. Cancelled actions never run.
@MainActor final class FakeTime {
    struct Pending { let id: Int; let due: TimeInterval; let tolerance: TimeInterval; let action: @MainActor () -> Void }
    var now: TimeInterval = 0
    private(set) var pending: [Pending] = []
    /// How much later than asked a loose wait (tolerance above 0) really runs, as the Mac does and as a stalled app
    /// does. Strict waits are never late. Nil: exactly on time.
    var lateness: ((TimeInterval) -> TimeInterval)?
    /// Every wait anyone asked for: how long, and how late it may run.
    private(set) var requests: [(after: TimeInterval, tolerance: TimeInterval)] = []
    private var nextID = 0

    var schedule: Schedule {
        { [self] after, tolerance, action in
            nextID += 1
            let id = nextID
            requests.append((after, tolerance))
            pending.append(Pending(id: id, due: now + after + (tolerance > 0 ? max(0, lateness?(after) ?? 0) : 0), tolerance: tolerance, action: action))
            return { [self] in pending.removeAll { $0.id == id } }
        }
    }

    /// Runs what has come due up to `target`, in order. With `maxActions`, stops after that many (the app
    /// being quit between two of them) and leaves the clock where it was.
    func advance(to target: TimeInterval, maxActions: Int = .max) {
        var ran = 0
        while let next = pending.filter({ $0.due <= target + 1e-12 }).min(by: { ($0.due, $0.id) < ($1.due, $1.id) }) {
            if ran >= maxActions { return }
            pending.removeAll { $0.id == next.id }
            now = max(now, next.due)
            next.action()
            ran += 1
        }
        now = target
    }
}

extension AppParts {
    /// Updated with each new field of AppParts. The log, if any, reads the same fake clock.
    @MainActor static func fake(login: LoginService = FakeLogin(), time: FakeTime = FakeTime(),
                                logPath: String? = nil, showPose: Pose? = nil,
                                input: InputReading? = nil, timings: Timings = .standard, seed: UInt64 = 1) -> AppParts {
        // Unwrapped: a path the test made itself that cannot be opened is the test's own mistake.
        let log = try! EventLog(path: logPath, clock: { time.now })
        return AppParts(login: login, clock: { time.now }, schedule: time.schedule, log: log,
                        input: input ?? FakeInput(time), timings: timings, seed: seed, showPose: showPose)
    }
}

/// A folder of our own for files a test writes.
func tempFolder() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("frog-tests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// Each line of a log, parsed. Fails the test (by crashing the parse) on a line that is not a JSON object.
func readLog(_ path: String) throws -> [[String: Any]] {
    let text = try String(contentsOfFile: path, encoding: .utf8)
    return try text.split(separator: "\n", omittingEmptySubsequences: true).map { line in
        try #require(try JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
    }
}

/// A made-up owner: the seconds since the last input, from the made-up clock.
@MainActor final class FakeInput: InputReading {
    private let time: FakeTime
    /// When the owner last did something. Nil: never, so a very long time ago.
    var lastInput: TimeInterval?
    private(set) var reads = 0
    init(_ time: FakeTime, lastInput: TimeInterval? = 0) { self.time = time; self.lastInput = lastInput }
    func secondsSinceInput() -> TimeInterval { reads += 1; return lastInput.map { time.now - $0 } ?? 1e9 }
    /// The owner types now, or `ago` seconds ago.
    func touch(ago: TimeInterval = 0) { lastInput = time.now - ago }
}
