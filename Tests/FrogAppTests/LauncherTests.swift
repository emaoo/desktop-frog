import Foundation
import ImageIO
import Testing
import FrogApp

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
    case .start: return nil
    }
}

// Options that are not built yet must be refused, and so must invalid ones: the launch stops with
// an error and a message instead of starting the app.
@MainActor @Test(arguments: [
    ["--check-log", "{tmp}/x.log"],
    ["--speed", "60"],
    ["--speed", "0.5"],
    ["--speed", "fast"],
    ["--speed", "0"],
    ["--speed"],
    ["--speed", "--log"],
    ["--speed", "2", "--pose-sheet", "{tmp}/unused.png"],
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
        #expect(message.hasPrefix("could not open the log: "), "\(message)")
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
