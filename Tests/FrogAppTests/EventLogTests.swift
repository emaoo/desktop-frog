import Foundation
import Testing
import FrogApp

@MainActor @Test func noLogPathWritesNothing() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let log = try EventLog(path: nil)
    #expect(!log.isOn)
    log.write("drew", ["pose": "sitting"])
    #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
    // and the app, started without --log, has a log that is off
    let parts = try AppParts.live(try LaunchOptions([]))
    #expect(!parts.log.isOn)
}

@MainActor @Test func logLinesAreJSON() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    var now = 100.0
    let log = try EventLog(path: path, clock: { now })
    #expect(log.isOn)
    log.write("started", ["commit": "abc"])
    now = 100.5
    log.write("drew", ["pose": "jumping"])
    now = 101.25
    log.write("window", ["x": "1.0", "y": "2.0", "w": "80.0", "h": "56.0"])
    let lines = try readLog(path)
    #expect(lines.count == 3)
    #expect(lines.map { $0["event"] as? String } == ["started", "drew", "window"])
    #expect(lines.map { $0["t"] as? Double } == [100, 100.5, 101.25])      // the clock it was given, nothing else
    #expect(lines[0]["commit"] as? String == "abc" && lines[1]["pose"] as? String == "jumping")
    #expect(lines[2]["w"] as? String == "80.0")
}

@MainActor @Test func oneLinePerEventWhateverTheDetails() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let log = try EventLog(path: path, clock: { 1 })
    log.write("odd", ["text": "line one\nline \"two\"\t\\ é 🐸"])
    log.write("next", [:])
    let raw = try String(contentsOfFile: path, encoding: .utf8)
    #expect(raw.split(separator: "\n").count == 2 && raw.hasSuffix("\n"))
    let lines = try readLog(path)
    #expect(lines[0]["text"] as? String == "line one\nline \"two\"\t\\ é 🐸")
}

@MainActor @Test func detailsCannotReplaceTheTimeOrTheEvent() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let log = try EventLog(path: path, clock: { 7 })
    log.write("real", ["t": "fake", "event": "fake"])
    let line = try readLog(path)[0]
    #expect(line["t"] as? Double == 7 && line["event"] as? String == "real")
}

@MainActor @Test func theLogAddsToAnExistingFile() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    try "{\"t\":1,\"event\":\"older\"}\n".write(toFile: path, atomically: true, encoding: .utf8)
    let log = try EventLog(path: path, clock: { 2 })
    log.write("newer", [:])
    let second = try EventLog(path: path, clock: { 3 })       // a second run
    second.write("newest", [:])
    log.write("again", [:])
    #expect(try readLog(path).map { $0["event"] as? String } == ["older", "newer", "newest", "again"])
}

@MainActor @Test func aFileThatCannotBeOpenedThrows() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    #expect(throws: (any Error).self) { try EventLog(path: folder.appendingPathComponent("no/such/folder/a.log").path) }
    #expect(throws: (any Error).self) { try EventLog(path: folder.path) }      // a folder is not a file
    #expect(throws: (any Error).self) { try EventLog(path: "") }
}

@MainActor @Test func theLiveAppLogStartsWithTheCommitAndUsesTheAnimationClock() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let low = ProcessInfo.processInfo.systemUptime
    let parts = try AppParts.live(try LaunchOptions(["--log", path]))
    parts.log.write("later", [:])
    let high = ProcessInfo.processInfo.systemUptime
    let lines = try readLog(path)
    #expect(lines.map { $0["event"] as? String } == ["started", "later"])
    #expect(lines[0]["commit"] as? String == "unknown")           // under swift test there is no app bundle
    for line in lines { #expect((low...high).contains(try #require(line["t"] as? Double))) }
    // the clock the app hands out is the same one
    let reading = parts.clock()
    #expect(reading >= low && reading <= ProcessInfo.processInfo.systemUptime)
    // a second run adds its own started line
    _ = try AppParts.live(try LaunchOptions(["--log", path]))
    #expect(try readLog(path).map { $0["event"] as? String } == ["started", "later", "started"])
}

// MARK: Task 8

@MainActor @Test func numbersReadBackAsTheSameNumber() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let times: [Double] = [0.1 + 0.2, 1e-7, 123_456.789_012_345_678, 4_503_599_627_370_496.5, 7.000_000_000_000_001, 1.0 / 3, 86_400.123_456_789]
    var now = 0.0
    let log = try EventLog(path: path, clock: { now })
    for t in times { now = t; log.write("x", [:]) }
    let back = try readLog(path).map { $0["t"] as? Double }
    #expect(back == times.map { Optional($0) })
}

@MainActor @Test func numbersInDetailsReadBackAsTheSameNumberToo() {
    for v in [0.1 + 0.2, 300.000_000_000_000_06, 1.0 / 3, 1e-9, 12_345.678_901_234_567] {
        #expect(Double(EventLog.number(v)) == v, "\(v) was written as \(EventLog.number(v))")
    }
    #expect(EventLog.number(.infinity) == "0" && EventLog.number(.nan) == "0" && EventLog.number(-.infinity) == "0")
}

private final class Sink: @unchecked Sendable {
    var bytes = Data()
    var failures: [Int] = []        // 0-based write numbers that fail, after taking this many bytes (see `keep`)
    var keep = 0                    // bytes a failing write still manages to add
    private var writes = 0
    struct Full: Error {}
    func callAsFunction(_ data: Data) throws {
        defer { writes += 1 }
        if failures.contains(writes) { bytes.append(data.prefix(keep)); throw Full() }
        bytes.append(data)
    }
    var lines: [String] { String(decoding: bytes, as: UTF8.self).split(separator: "\n", omittingEmptySubsequences: false).map(String.init) }
}

@MainActor @Test(arguments: [0, 5, 1000]) func aWriteThatFailsOrIsCutShortDoesNotSpoilTheNextLine(keep: Int) {
    let sink = Sink()
    sink.failures = [1]; sink.keep = keep
    let log = EventLog(sink: { try sink($0) }, clock: { 1 })
    log.write("a", [:])
    log.write("b", [:])                 // fails after `keep` bytes
    log.write("c", [:])
    log.write("d", [:])
    let events = sink.lines.compactMap { line -> String? in
        guard let o = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] else { return nil }
        return o["event"] as? String
    }
    // c and d are whole lines of their own, whatever was left of b, and no line holds two events
    #expect(events.suffix(2) == ["c", "d"], "details: \(sink.lines)")
    #expect(events.first == "a")
    #expect(sink.lines.filter { $0.contains("\"event\"") }.allSatisfy { $0.components(separatedBy: "\"event\"").count == 2 })
    // a failure that only happens once costs one newline, not one per line
    #expect(sink.lines.filter { $0.isEmpty }.count <= 2, "details: \(sink.lines)")
}

@MainActor @Test func aLineStartsOnItsOwnLineAfterAFileThatEndedMidLine() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    try "{\"t\":1,\"event\":\"older\"}\n{\"t\":2,\"eve".write(toFile: path, atomically: true, encoding: .utf8)
    let log = try EventLog(path: path, clock: { 3 })
    log.write("new", [:])
    log.write("newer", [:])
    let lines = try String(contentsOfFile: path, encoding: .utf8).split(separator: "\n").map(String.init)
    #expect(lines.count == 4, "details: \(lines)")
    #expect(lines[1] == "{\"t\":2,\"eve")
    #expect(lines.suffix(2).allSatisfy { (try? JSONSerialization.jsonObject(with: Data($0.utf8))) != nil })
    // an empty file, and one that ends properly, get no extra blank line
    let clean = folder.appendingPathComponent("b.log").path
    let l2 = try EventLog(path: clean, clock: { 1 })
    l2.write("x", [:])
    #expect(try String(contentsOfFile: clean, encoding: .utf8).hasPrefix("{"))
    let l3 = try EventLog(path: clean, clock: { 2 })
    l3.write("y", [:])
    #expect(try String(contentsOfFile: clean, encoding: .utf8).split(separator: "\n", omittingEmptySubsequences: false).count == 3)
}

@MainActor @Test func aPinnedTimeStampsEveryLineInsideAndNothingAfter() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    var now = 10.0
    let log = try EventLog(path: path, clock: { now })
    let result: Int = log.pinned(to: 5) {
        now = 11
        log.write("in", [:])
        now = 12
        log.write("also", [:])
        return 42
    }
    log.write("out", [:])
    #expect(result == 42)
    #expect(try readLog(path).map { $0["t"] as? Double } == [5, 5, 12])
}
