import Foundation

/// The development log: one JSON object per line, added to the end of the file.
/// It is off unless the app is started with `--log PATH`. It records what the
/// frog drew and where its window is, never what the owner types or which apps they use.
@MainActor public final class EventLog {
    /// Where bytes go, or nil when the log is off. One call adds one whole line (or fails).
    private let sink: ((Data) throws -> Void)?
    private let clock: () -> TimeInterval
    private var pinnedTime: TimeInterval?
    /// True when the file may end in the middle of a line: after a write that failed, or in a file
    /// a cut-off run left behind. The next line then starts with a newline of its own.
    private var mayEndMidLine = false

    /// Real seconds between `alive` lines, whatever `--speed` is, so silence can be told from a quiet frog.
    public nonisolated static let aliveEvery: TimeInterval = 60

    /// Why a log file could not be opened, in words the owner can read.
    public struct OpenFailure: Error, LocalizedError {
        public let path, reason: String
        public var errorDescription: String? { "\(path): \(reason)" }
    }

    public var isOn: Bool { sink != nil }

    /// `nil` turns the log off. Otherwise the file is created if missing and never
    /// emptied; this throws if it cannot be opened for adding to.
    public init(path: String?, clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) throws {
        self.clock = clock
        guard let path else { sink = nil; return }
        var isFolder: ObjCBool = false
        if FileManager.default.fileExists(atPath: path, isDirectory: &isFolder), isFolder.boolValue {
            throw OpenFailure(path: path, reason: "it is a folder, not a file")
        }
        let fd = open(path, O_RDWR | O_APPEND | O_CREAT, 0o644)
        guard fd >= 0 else {
            throw OpenFailure(path: path, reason: String(cString: strerror(errno)))
        }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        sink = { try handle.write(contentsOf: $0) }
        // A cut-off run may have left a half line at the end.
        var last: UInt8 = 0x0A
        if pread(fd, &last, 1, max(0, lseek(fd, 0, SEEK_END) - 1)) == 1, last != 0x0A { mayEndMidLine = true }
    }

    /// A log that sends its lines to `sink` instead of a file. For tests, which make writes fail.
    public init(sink: @escaping (Data) throws -> Void, clock: @escaping () -> TimeInterval) {
        self.sink = sink
        self.clock = clock
    }

    /// A number as text that reads back as the same number. A number that is not one (never
    /// expected) is written as 0 rather than breaking the line.
    public static func number(_ value: Double) -> String { value.isFinite ? "\(value)" : "0" }

    /// Runs `body` with every line it writes stamped `time`, so what one check changes and
    /// draws is stamped alike, instead of a few microseconds apart.
    public func pinned<T>(to time: TimeInterval, _ body: () -> T) -> T {
        let before = pinnedTime
        pinnedTime = time
        defer { pinnedTime = before }
        return body()
    }

    /// Adds `{"t": seconds, "event": event, ...details}` as one line. `t` and `event` cannot be replaced by details.
    public func write(_ event: String, _ details: [String: String]) {
        guard let sink else { return }
        var object: [String: Any] = details
        object["event"] = event
        object.removeValue(forKey: "t")
        // `t` is added by hand: the number must read back exactly as the clock gave it.
        guard var body = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
              body.last == UInt8(ascii: "}") else { return }
        body.removeLast()
        body.append(Data((body.count > 1 ? ",\"t\":" : "\"t\":").utf8))
        body.append(Data(Self.number(pinnedTime ?? clock()).utf8))
        body.append(Data("}\n".utf8))
        var line = Data()
        if mayEndMidLine { line.append(0x0A) }
        line.append(body)
        do {
            try sink(line)                  // one write: lines from two runs never mix
            mayEndMidLine = false
        } catch {
            mayEndMidLine = true            // some of it may have been written
        }
    }
}
