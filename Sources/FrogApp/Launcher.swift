import AppKit
import FrogArt

public enum Launcher {
    /// Runs the program. `arguments` includes the program's own name first.
    /// Returns the exit code.
    @MainActor public static func run(_ arguments: [String]) -> Int32 {
        let options: LaunchOptions
        do {
            options = try LaunchOptions(Array(arguments.dropFirst()))
        } catch {
            printError("\(error)")
            return 2
        }
        // Built in later tasks; refuse rather than silently start the app without them.
        if options.checkLog != nil {
            printError("--check-log is not available yet")
            return 2
        }
        if options.log != nil {
            printError("--log is not available yet")
            return 2
        }
        if options.speed != 1 {
            printError("--speed is not available yet; only 1 works")
            return 2
        }
        if let path = options.poseSheet {
            return writePoseSheet(to: path)
        }

        let parts: AppParts
        do {
            parts = try AppParts.live(options)
        } catch {
            printError("\(error)")
            return 1
        }

        let app = NSApplication.shared
        let controller = AppController(parts: parts)   // NSApplication.delegate is weak: keep it alive
        app.delegate = controller
        app.setActivationPolicy(.accessory)
        app.run()
        withExtendedLifetime(controller) {}
        return 0
    }

    /// Writes the picture of every pose to `path` and returns, without opening the app.
    private static func writePoseSheet(to path: String) -> Int32 {
        let image = PoseSheet.png(scale: 4)
        guard !image.isEmpty else {
            printError("could not draw the pose sheet")
            return 1
        }
        do {
            try image.write(to: URL(fileURLWithPath: path))
        } catch {
            printError("could not write \(path): \(error.localizedDescription)")
            return 1
        }
        return 0
    }

    private static func printError(_ message: String) {
        FileHandle.standardError.write(Data("Frog: \(message)\n".utf8))
    }
}
