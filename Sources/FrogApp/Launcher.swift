import AppKit
import FrogArt
import FrogBrain

public enum Launcher {
    /// What to do with the command line: stop (with an exit code and the message to print) or start the app.
    public enum Outcome {
        case exit(Int32, message: String?)
        /// Print `text` on standard output and exit with the code; for `--check-log`.
        case report(Int32, text: String)
        case start(AppParts)
    }

    /// Runs the program. `arguments` includes the program's own name first.
    /// Returns the exit code.
    @MainActor public static func run(_ arguments: [String]) -> Int32 {
        switch prepare(arguments) {
        case .exit(let code, let message):
            if let message { printError(message) }
            return code
        case .report(let code, let text):
            print(text)
            return code
        case .start(let parts):
            let app = NSApplication.shared
            let controller = AppController(parts: parts)   // NSApplication.delegate is weak: keep it alive
            app.delegate = controller
            app.setActivationPolicy(.accessory)
            app.run()
            withExtendedLifetime(controller) {}
            return 0
        }
    }

    /// Everything `run` does before it starts the app, so tests can check every refusal without
    /// starting it. Opens the log, if one was asked for, and writes the pose sheet, if one was.
    @MainActor public static func prepare(_ arguments: [String]) -> Outcome {
        let options: LaunchOptions
        do {
            options = try LaunchOptions(Array(arguments.dropFirst()))
        } catch {
            return .exit(2, message: "\(error)")
        }
        if options.checkLog != nil, options.log != nil || options.poseSheet != nil || options.showPose != nil {
            return .exit(2, message: "--check-log only reads a log; it cannot be combined with --log, --pose-sheet or --show-pose")
        }
        if let path = options.checkLog {
            return checkLog(path, speed: options.speed)
        }
        if options.speedGiven, options.poseSheet != nil || options.showPose != nil {
            return .exit(2, message: "--speed does nothing with --pose-sheet or --show-pose")
        }
        if let path = options.poseSheet {
            return writePoseSheet(to: path)
        }
        do {
            return .start(try AppParts.live(options))
        } catch {
            return .exit(1, message: "could not open the log: \(error.localizedDescription)")
        }
    }

    /// Reads a log and says whether the frog kept its rules. Never starts the app, never changes the file.
    private static func checkLog(_ path: String, speed: Double) -> Outcome {
        var isFolder: ObjCBool = false
        if FileManager.default.fileExists(atPath: path, isDirectory: &isFolder), isFolder.boolValue {
            return .exit(2, message: "could not read \(path): it is a folder, not a file")
        }
        let data: Data
        do {
            data = try Data(contentsOf: URL(fileURLWithPath: path))
        } catch {
            let reason = (error as NSError).userInfo[NSUnderlyingErrorKey].flatMap { ($0 as? NSError).map { String(cString: strerror(Int32($0.code))) } }
                ?? error.localizedDescription
            return .exit(2, message: "could not read \(path): \(reason)")
        }
        // Damaged bytes become replacement characters, which the checker reports as unreadable lines.
        let text = String(decoding: data, as: UTF8.self)
        var lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        if lines.last == "" { lines.removeLast() }
        var result = LogChecker.check(lines, timings: Timings.standard.spedUp(by: speed))
        // The limits are scaled by the speed given here, so a log from a run at another speed is not judged by them.
        if let logged = result.speed {
            if abs(logged - speed) > 1e-9 * max(1, abs(speed)) {
                result.violations.append("the log says the frog ran at speed \(logged), but it was checked at speed \(speed) (see --speed).")
            }
        } else {
            result.violations.append("the log does not say which speed the frog ran at, so its limits cannot be trusted (see --speed).")
        }
        return .report(result.violations.isEmpty ? 0 : 1, text: result.summary)
    }

    /// Writes the picture of every pose to `path` and returns, without opening the app.
    private static func writePoseSheet(to path: String) -> Outcome {
        let image = PoseSheet.png(scale: 4)
        guard !image.isEmpty else { return .exit(1, message: "could not draw the pose sheet") }
        do {
            try image.write(to: URL(fileURLWithPath: path))
        } catch {
            return .exit(1, message: "could not write \(path): \(error.localizedDescription)")
        }
        return .exit(0, message: nil)
    }

    private static func printError(_ message: String) {
        FileHandle.standardError.write(Data("Frog: \(message)\n".utf8))
    }
}
