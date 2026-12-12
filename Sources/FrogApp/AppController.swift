import AppKit
import FrogArt
import FrogBody

/// Replaced in Task 3. For now the app shows one still frog in the corner.
@MainActor public final class AppController: NSObject, NSApplicationDelegate {
    private let panel = FrogPanel()

    public override init() { super.init() }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        // The main screen is the one with the menu bar, which is listed first.
        guard let screen = NSScreen.screens.first else { return }
        let anchor = Placement.start(on: ScreenInfo(frame: screen.frame, visible: screen.visibleFrame))
        let frame = Frame(layers: [Layer(rows: Sprites.idle, x: 0, bottom: 0)])
        panel.show(frame, bounds: frame.bounds, anchor: anchor)
    }
}
