import Foundation
import ImageIO
import Testing
import FrogApp
import FrogBrain

/// A folder of our own for files these tests write.
private func scratchFolder() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("frog-launcher-tests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

@MainActor @Test func poseSheetWritesAReadableImageAndExitsWithoutOpeningTheApp() throws {
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("sheet.png").path

    let code = Launcher.run(["Frog", "--pose-sheet", path])    // returns at once: no app was started
    #expect(code == 0)

    let source = try #require(CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil))
    #expect(CGImageSourceGetType(source) as String? == "public.png")
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(image.width == 1352 && image.height == 756, "size \(image.width) x \(image.height)")   // every frame, at 4x
}

@MainActor @Test func poseSheetReportsAFileItCannotWrite() throws {
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let missingFolder = folder.appendingPathComponent("no/such/folder/sheet.png").path
    #expect((refusal(["--pose-sheet", missingFolder])?.code ?? 0) != 0)
    #expect(!FileManager.default.fileExists(atPath: missingFolder))
    // a folder cannot be written as a file either
    #expect((refusal(["--pose-sheet", folder.path])?.code ?? 0) != 0)
}

/// What `prepare` decided, without ever starting the app: a refusal comes back as a value, so a
/// refusal that has been broken fails the test at once instead of opening the app for ever.
@MainActor private func refusal(_ options: [String]) -> (code: Int32, message: String)? {
    switch Launcher.prepare(["Frog"] + options) {
    case .exit(let code, let message): return (code, message ?? "")
    case .report(let code, let text): return (code, text)
    case .start: return nil
    }
}

// Invalid options, and combinations that would silently do nothing, must be refused: the launch stops with
// an error and a message instead of starting the app.
@MainActor @Test(arguments: [
    ["--check-log", "{tmp}/x.log"],
    ["--speed", "fast"],
    ["--speed", "0"],
    ["--speed"],
    ["--speed", "--log"],
    ["--speed", "2", "--pose-sheet", "{tmp}/unused.png"],
    ["--speed", "1", "--pose-sheet", "{tmp}/unused.png"],
    ["--speed", "1", "--show-pose", "sitting"],
    ["--show-pose", "sitting", "--speed", "1"],
    ["--check-log", "{tmp}/x.log", "--log", "{tmp}/y.log"],
    ["--check-log", "{tmp}/x.log", "--show-pose", "sitting"],
    ["--check-log", "{tmp}/x.log", "--pose-sheet", "{tmp}/unused.png"],
    ["--log", "--check-log"],
    ["--log", "--check-log", "{tmp}/x.log"],
    ["--log"],
    ["--show-pose", "nap"],
    ["--show-pose", "awaySleep"],
    ["--show-pose"],
    ["--show-pose", "--log"],
    ["--show-pose", "sitting", "--speed", "60"],
    ["--show-pose", "nap", "--pose-sheet", "{tmp}/unused.png"],
    ["--what"],
    ["--pose-sheet"],
])
func invalidOrNotBuiltOptionsAreRefused(_ template: [String]) throws {
    // Every file name lives in a folder of our own, so a refusal that has been broken can leave
    // nothing in the project folder; the folder is removed even then.
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let options = template.map { $0.replacingOccurrences(of: "{tmp}", with: folder.path) }
    let result = refusal(options)
    #expect(result != nil, "started the app for \(template)")
    #expect((result?.code ?? 0) != 0 && !(result?.message.isEmpty ?? true))
    let left = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
    #expect(left.isEmpty, "a refused launch left \(left)")
}

@MainActor @Test func aLogThatCannotBeOpenedStopsTheLaunchWithAReadableMessage() throws {
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let missing = folder.appendingPathComponent("no/such/folder/a.log").path
    for options in [["--log", missing], ["--log", missing, "--show-pose", "jumping"], ["--log", folder.path], ["--log", ""]] {
        let result = refusal(options)
        #expect(result != nil && result?.code != 0, "started the app for \(options)")
        let message = result?.message ?? ""
        #expect(!message.contains("Error Domain") && !message.contains("NSCocoa") && !message.contains("NSError")
                && !message.contains("OpenFailure("), "\(message)")
        #expect(message.hasPrefix("could not open the log: "), "details: \(message)")
    }
    #expect(refusal(["--log", missing])?.message.contains(missing) == true)
    #expect(refusal(["--log", missing])?.message.contains("No such file or directory") == true)
    #expect(refusal(["--log", folder.path])?.message.contains("is a folder") == true)
    #expect(!FileManager.default.fileExists(atPath: missing))
}

@MainActor @Test func validOptionsStartTheApp() throws {
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    guard case .start(let plain) = Launcher.prepare(["Frog"]) else { Issue.record("no options did not start"); return }
    #expect(plain.showPose == nil && !plain.log.isOn)
    guard case .start(let shown) = Launcher.prepare(["Frog", "--show-pose", "laptop"]) else { Issue.record("--show-pose laptop did not start"); return }
    #expect(shown.showPose == .laptop)
    let path = folder.appendingPathComponent("a.log").path
    guard case .start(let logged) = Launcher.prepare(["Frog", "--log", path, "--speed", "1"]) else { Issue.record("--log did not start"); return }
    #expect(logged.log.isOn && FileManager.default.fileExists(atPath: path))
}


@MainActor @Test func aSpeedStartsTheAppWithShrunkTimings() throws {
    guard case .start(let fast) = Launcher.prepare(["Frog", "--speed", "60"]) else { Issue.record("--speed 60 did not start"); return }
    #expect(fast.timings == Timings.standard.spedUp(by: 60))
    #expect(fast.timings.awayAfter == 5 && fast.timings.activityLength == 5.0...10.0 && fast.timings.checkAllowance == 2)
    guard case .start(let slow) = Launcher.prepare(["Frog", "--speed", "0.5"]) else { Issue.record("--speed 0.5 did not start"); return }
    #expect(slow.timings.awayAfter == 600)
    guard case .start(let plain) = Launcher.prepare(["Frog"]) else { Issue.record("no options did not start"); return }
    #expect(plain.timings == .standard)
}

@MainActor @Test func theStartedLineSaysTheSpeedAndTheSeed() throws {
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    guard case .start(let parts) = Launcher.prepare(["Frog", "--log", path, "--speed", "60"]) else { Issue.record("did not start"); return }
    let line = try #require(try JSONSerialization.jsonObject(with: Data(try String(contentsOfFile: path, encoding: .utf8).utf8)) as? [String: Any])
    #expect(line["event"] as? String == "started" && line["speed"] as? String == "60.0")
    #expect(line["seed"] as? String == "\(parts.seed)")
    // two runs do not share a seed
    guard case .start(let other) = Launcher.prepare(["Frog"]) else { return }
    #expect(other.seed != parts.seed)
}

// MARK: --check-log

/// The outcome of `--check-log` on a file with this content, the folder made for it, never the app.
@MainActor private func checkLog(_ content: Data?, _ extra: [String] = []) throws -> (code: Int32, text: String) {
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    if let content { try content.write(to: URL(fileURLWithPath: path)) }
    switch Launcher.prepare(["Frog", "--check-log", path] + extra) {
    case .report(let code, let text): return (code, text)
    case .exit(let code, let message): return (code, message ?? "")
    case .start: Issue.record("--check-log started the app"); return (-1, "")
    }
}

private func goodLog(activityEnd: Double = 400) -> String {
    """
    {"t":0,"event":"started","commit":"abc123","speed":"1.0","seed":"5"}
    {"t":0,"event":"began","activity":"sitting"}
    {"t":60,"event":"alive","activity":"sitting","idle":"1"}
    {"t":120,"event":"alive","activity":"sitting","idle":"1"}
    {"t":180,"event":"alive","activity":"sitting","idle":"1"}
    {"t":240,"event":"alive","activity":"sitting","idle":"1"}
    {"t":300,"event":"alive","activity":"sitting","idle":"1"}
    {"t":360,"event":"alive","activity":"sitting","idle":"1"}
    {"t":\(activityEnd),"event":"changed","from":"sitting","to":"laptop","reason":"timeUp","idle":3.5}

    """
}

@MainActor @Test func checkLogOnAGoodLogExitsZeroAndSaysWhatItSaw() throws {
    let r = try checkLog(Data(goodLog().utf8))
    #expect(r.code == 0)
    #expect(r.text.contains("abc123") && r.text.contains("No rule broken"), "details: \(r.text)")
    #expect(r.text.contains("400"), "how long it lasted: \(r.text)")
    #expect(r.text.contains("Naps with input: 0") && r.text.contains("Away sleeps ended by the owner's return: 0") && r.text.contains("Late checks: 0"), "details: \(r.text)")
    #expect(r.text.contains("Croaks: 0") && r.text.contains("Speed: 1.0"), "details: \(r.text)")
}

@MainActor @Test func checkLogSaysHowManyTimesTheFrogCroaked() throws {
    let text = goodLog(activityEnd: 400) + "{\"t\":401,\"event\":\"croak\"}\n"
    let r = try checkLog(Data(text.utf8))
    #expect(r.code == 0 && r.text.contains("Croaks: 1"), "details: \(r.text)")
}

@MainActor @Test func checkLogChecksTheLogsSpeedAgainstTheOneGiven() throws {
    // T8-M4: a short log marked speed 60 must not pass at speed 1, and the other way round
    let fast = """
    {"t":0,"event":"started","commit":"c","speed":"60.0","seed":"1"}
    {"t":0,"event":"began","activity":"sitting"}
    {"t":8,"event":"changed","from":"sitting","to":"laptop","reason":"timeUp","idle":1}

    """
    let wrong = try checkLog(Data(fast.utf8))                          // checked at speed 1
    #expect(wrong.code == 1 && wrong.text.contains("speed 60") && wrong.text.contains("speed 1"), "details: \(wrong.text)")
    let right = try checkLog(Data(fast.utf8), ["--speed", "60"])
    #expect(right.code == 0, "details: \(right.text)")
    let slow = try checkLog(Data(goodLog().utf8), ["--speed", "60"])   // a 400 s log marked speed 1, checked at 60
    #expect(slow.code == 1 && slow.text.contains("speed"), "details: \(slow.text)")
    // a log that does not say its speed cannot be trusted either
    let silent = goodLog().replacingOccurrences(of: ",\"speed\":\"1.0\"", with: "")
    let none = try checkLog(Data(silent.utf8))
    #expect(none.code == 1 && none.text.contains("does not say"), "details: \(none.text)")
}

@MainActor @Test func checkLogOnABadLogExitsOneAndNamesTheLine() throws {
    let r = try checkLog(Data(goodLog(activityEnd: 250).utf8))
    #expect(r.code == 1)
    #expect(r.text.contains("line 9") && !r.text.contains("No rule broken"), "details: \(r.text)")
}

@MainActor @Test func checkLogOnDamagedEmptyAndCutOffFilesNeverCrashes() throws {
    #expect(try checkLog(Data()).code == 1)                                           // empty: nothing was shown
    #expect(try checkLog(Data([0xFF, 0xFE, 0x00, 0x80, 0x0A, 0xC3])).code == 1)     // not text at all
    let cut = String(goodLog().dropLast(30))
    let r = try checkLog(Data(cut.utf8))
    #expect(r.code == 1 && r.text.contains("line 9"), "details: \(r.text)")
    let invalidUTF8 = Data(goodLog().utf8) + Data([0xC3, 0x28, 0x0A])
    #expect(try checkLog(invalidUTF8).code == 1)
}

@MainActor @Test func checkLogOnAContinuedLogLooksOnlyAtTheLastRun() throws {
    let text = "{\"t\":1,\"event\":\"started\",\"commit\":\"old\"}\ngarbage\n" + goodLog()
    let r = try checkLog(Data(text.utf8))
    #expect(r.code == 0 && r.text.contains("abc123") && !r.text.contains("old"), "details: \(r.text)")
}

@MainActor @Test func checkLogUsesTheSpeedToScaleItsLimits() throws {
    let fast = """
    {"t":0,"event":"started","commit":"c","speed":"60.0","seed":"1"}
    {"t":0,"event":"began","activity":"sitting"}
    {"t":11.9,"event":"changed","from":"sitting","to":"laptop","reason":"timeUp","idle":1}

    """
    #expect(try checkLog(Data(fast.utf8), ["--speed", "60"]).code == 0)
    #expect(try checkLog(Data(fast.utf8)).code == 1)                                   // at speed 1 that is far too short
    #expect(try checkLog(Data(fast.replacingOccurrences(of: "11.9", with: "12.1").utf8), ["--speed", "60"]).code == 1)
}

@MainActor @Test func checkLogOnAFileItCannotReadExitsTwoWithAReadableMessage() throws {
    let missing = try checkLog(nil)
    #expect(missing.code == 2 && missing.text.contains("No such file"), "details: \(missing.text)")
    #expect(!missing.text.contains("NSCocoa") && !missing.text.contains("Error Domain"))
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    guard case .exit(let code, let message) = Launcher.prepare(["Frog", "--check-log", folder.path]) else { Issue.record("not an exit"); return }
    #expect(code == 2 && (message ?? "").contains("folder"), "message: \(message ?? "")")
}

@MainActor @Test func checkLogNeverTouchesTheFile() throws {
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let bytes = Data(goodLog().utf8)
    try bytes.write(to: URL(fileURLWithPath: path))
    _ = Launcher.prepare(["Frog", "--check-log", path])
    #expect(try Data(contentsOf: URL(fileURLWithPath: path)) == bytes)
    #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["a.log"])
}


/// Runs `body` with standard output going to a file, and returns what was written.
@MainActor private func capturingStandardOutput(_ body: () -> Void) throws -> String {
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("out.txt").path
    fflush(stdout)
    let saved = dup(1)
    let fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0o644)
    dup2(fd, 1)
    body()
    fflush(stdout)
    dup2(saved, 1)
    close(fd); close(saved)
    return try String(contentsOfFile: path, encoding: .utf8)
}

@MainActor @Test func theWholeCheckLogRunPrintsTheReportOnStandardOutputAndReturnsTheCode() throws {
    // T8-M9: the last step, `Launcher.run`, which `prepare` does not reach
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let good = folder.appendingPathComponent("good.log").path
    let bad = folder.appendingPathComponent("bad.log").path
    try Data(goodLog().utf8).write(to: URL(fileURLWithPath: good))
    try Data(goodLog(activityEnd: 250).utf8).write(to: URL(fileURLWithPath: bad))
    var code: Int32 = -1
    let out = try capturingStandardOutput { code = Launcher.run(["Frog", "--check-log", good]) }
    #expect(code == 0 && out.contains("No rule broken") && out.contains("abc123") && out.contains("Lasted:"), "\(code): \(out)")
    let badOut = try capturingStandardOutput { code = Launcher.run(["Frog", "--check-log", bad]) }
    #expect(code == 1 && badOut.contains("line 9") && !badOut.contains("No rule broken"), "\(code): \(badOut)")
    let missing = try capturingStandardOutput { code = Launcher.run(["Frog", "--check-log", folder.appendingPathComponent("nope.log").path]) }
    #expect(code == 2 && missing.isEmpty)                              // the message goes to standard error
}
