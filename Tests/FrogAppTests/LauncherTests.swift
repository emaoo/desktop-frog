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
    #expect(Launcher.run(["Frog", "--pose-sheet", missingFolder]) != 0)
    #expect(!FileManager.default.fileExists(atPath: missingFolder))
    // a folder cannot be written as a file either
    #expect(Launcher.run(["Frog", "--pose-sheet", folder.path]) != 0)
}

// Options that are not built yet must be refused, not silently ignored: the
// run returns at once with an error instead of starting the app.
@MainActor @Test(arguments: [
    ["--check-log", "x.log"],
    ["--speed", "60"],
    ["--speed", "0.5"],
    ["--speed", "2", "--pose-sheet", "unused.png"],
    ["--log", "--check-log"],
    ["--log", "--check-log", "x.log"],
    ["--show-pose", "nap"],
    ["--show-pose", "awaySleep"],
    ["--show-pose"],
    ["--show-pose", "sitting", "--speed", "60"],
    ["--show-pose", "nap", "--pose-sheet", "unused.png"],
])
func optionsNotBuiltYetAreRefused(_ options: [String]) {
    #expect(Launcher.run(["Frog"] + options) != 0)
    #expect(!FileManager.default.fileExists(atPath: "unused.png"))
}

@MainActor @Test func badOptionsAreStillRefused() {
    #expect(Launcher.run(["Frog", "--speed", "fast"]) != 0)
    #expect(Launcher.run(["Frog", "--what"]) != 0)
}

// If the log cannot be opened the app says so and returns, instead of running without it.
@MainActor @Test func aLogThatCannotBeOpenedStopsTheLaunch() throws {
    let folder = try scratchFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let missing = folder.appendingPathComponent("no/such/folder/a.log").path
    #expect(Launcher.run(["Frog", "--log", missing]) != 0)
    #expect(Launcher.run(["Frog", "--log", missing, "--show-pose", "jumping"]) != 0)
    #expect(Launcher.run(["Frog", "--log", folder.path]) != 0)
    #expect(!FileManager.default.fileExists(atPath: missing))
}
