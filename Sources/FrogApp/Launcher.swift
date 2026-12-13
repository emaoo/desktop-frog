import AppKit
import FrogArt

public enum Launcher {
    /// What to do with the command line: stop (with an exit code and the message to print) or start the app.
    public enum Outcome {
        case exit(Int32, message: String?)
        case start(AppParts)
    }

    /// Runs the program. `arguments` includes the program's own name first.
    /// Returns the exit code.
    @MainActor public static func run(_ arguments: [String]) -> Int32 {
        switch prepare(arguments) {
        case .exit(let code, let message):
            if let message { printError(message) }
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
        // Built in later tasks; refuse rather than silently start the app without them.
        if options.checkLog != nil {
            return .exit(2, message: "--check-log is not available yet")
        }
        if options.speed != 1 {
            return .exit(2, message: "--speed is not available yet; only 1 works")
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
