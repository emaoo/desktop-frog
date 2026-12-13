import Foundation

/// The development log: one JSON object per line, added to the end of the file.
/// It is off unless the app is started with `--log PATH`. It records what the
/// frog drew and where its window is, never what the owner types or which apps they use.
@MainActor public final class EventLog {
    private let handle: FileHandle?
    private let clock: () -> TimeInterval

    /// Why a log file could not be opened, in words the owner can read.
    public struct OpenFailure: Error, LocalizedError {
        public let path, reason: String
        public var errorDescription: String? { "\(path): \(reason)" }
    }

    public var isOn: Bool { handle != nil }

    /// `nil` turns the log off. Otherwise the file is created if missing and never
    /// emptied; this throws if it cannot be opened for adding to.
    public init(path: String?, clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) throws {
        self.clock = clock
        guard let path else { handle = nil; return }
        var isFolder: ObjCBool = false
        if FileManager.default.fileExists(atPath: path, isDirectory: &isFolder), isFolder.boolValue {
            throw OpenFailure(path: path, reason: "it is a folder, not a file")
        }
        let fd = open(path, O_WRONLY | O_APPEND | O_CREAT, 0o644)
        guard fd >= 0 else {
            throw OpenFailure(path: path, reason: String(cString: strerror(errno)))
        }
        handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    }

    /// Adds `{"t": seconds, "event": event, ...details}` as one line. `t` and `event` cannot be replaced by details.
    public func write(_ event: String, _ details: [String: String]) {
        guard let handle else { return }
        var object: [String: Any] = details
        object["t"] = clock()
        object["event"] = event
        guard var line = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else { return }
        line.append(0x0A)
        try? handle.write(contentsOf: line)         // one write: lines from two runs never mix
    }
}
