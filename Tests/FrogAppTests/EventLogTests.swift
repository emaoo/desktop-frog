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
