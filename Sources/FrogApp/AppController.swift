import AppKit
import FrogArt
import FrogBody

/// Connects the frog's window, the menu bar icon and the menu.
@MainActor public final class AppController: NSObject, NSApplicationDelegate {
    private let parts: AppParts
    private let panel = FrogPanel()
    private var statusItem: NSStatusItem?     // held here, or the icon disappears
    private var frogMenu: FrogMenu?           // held here: a menu's delegate is weak
    public private(set) var isHidden = false  // never remembered between launches
    private var anchor: CGPoint?              // where the frog's feet are; set when the app opens
    private var loggedWindow: CGRect?
    private var demo: PoseDemo?               // held here: --show-pose keeps running it

    /// Plays the frog's poses in the window. A hidden frog's player is paused, so
    /// nothing is drawn and the window is never brought back by a redraw.
    public private(set) lazy var player = FrogPlayer(clock: parts.clock, schedule: parts.schedule) { [weak self] frame, bounds in
        self?.draw(frame, bounds)
    }

    public init(parts: AppParts) {
        self.parts = parts
        super.init()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = FrogMenu(login: parts.login,
                            isHidden: { [weak self] in self?.isHidden ?? false },
                            toggleHidden: { [weak self] in self?.toggleHidden() },
                            quit: { NSApp.terminate(nil) })
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = FrogMenu.makeIcon()
        item.menu = menu.menu
        frogMenu = menu
        statusItem = item
        NotificationCenter.default.addObserver(self, selector: #selector(didBecomeActive),
                                               name: NSApplication.didBecomeActiveNotification, object: nil)
        startPlaying()
    }

    @objc private func didBecomeActive(_ note: Notification) { parts.log.write("becameActive", [:]) }

    /// Opening the app again while it runs shows a hidden frog. There is still one frog.
    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if isHidden { toggleHidden() }
        return false
    }

    public func toggleHidden() {
        isHidden.toggle()
        if isHidden {
            player.isPaused = true
            panel.orderOut(nil)
        } else {
            player.isPaused = false              // draws the current picture once
            panel.orderFrontRegardless()
        }
    }

    private func startPlaying() {
        // The main screen is the one with the menu bar, which is listed first.
        guard let screen = NSScreen.screens.first else { return }
        anchor = Placement.start(on: ScreenInfo(frame: screen.frame, visible: screen.visibleFrame))
        if let pose = parts.showPose {
            demo = PoseDemo(pose: pose, player: player, schedule: parts.schedule)
            demo?.start()
        } else {
            player.play(.sitting)                // opened normally: sitting, which looks still for now
        }
        panel.orderFrontRegardless()
    }

    /// Called by the player for each new picture.
    private func draw(_ frame: Frame, _ bounds: CellRect) {
        guard let anchor else { return }
        panel.draw(frame, bounds: bounds, anchor: anchor)
        if panel.frame != loggedWindow {
            loggedWindow = panel.frame
            let f = panel.frame
            parts.log.write("window", ["x": "\(f.origin.x)", "y": "\(f.origin.y)",
                                       "w": "\(f.width)", "h": "\(f.height)"])
        }
        parts.log.write("drew", ["pose": "\(player.pose)"])
    }
}
