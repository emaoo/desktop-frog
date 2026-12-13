import AppKit
import FrogArt
import FrogBody
import FrogBrain

/// Connects the frog's window, the menu bar icon and the menu.
@MainActor public final class AppController: NSObject, NSApplicationDelegate {
    private let parts: AppParts
    private let panel = FrogPanel()
    private var statusItem: NSStatusItem?     // held here, or the icon disappears
    /// The menu bar icon and the menu it opens. Read only, for tests.
    public var menuBarButton: NSStatusBarButton? { statusItem?.button }
    public var menuBarMenu: NSMenu? { statusItem?.menu }
    private var frogMenu: FrogMenu?           // held here: a menu's delegate is weak
    public private(set) var isHidden = false  // never remembered between launches
    /// The screen the frog's starting corner is on: the main one, which has the menu bar and is
    /// listed first. A property only so tests can supply another.
    public var startingScreen: () -> ScreenInfo? = {
        NSScreen.screens.first.map { ScreenInfo(frame: $0.frame, visible: $0.visibleFrame) }
    }
    private var anchor: CGPoint?              // where the frog's feet are; set when the app opens
    private var loggedWindow: CGRect?
    private var demo: PoseDemo?               // held here: --show-pose keeps running it
    private var routine: Routine?             // held here: the frog's life; none with --show-pose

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
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(macDidWake),
                                                          name: NSWorkspace.didWakeNotification, object: nil)
        startPlaying()
    }

    @objc private func macDidWake(_ note: Notification) { macWoke() }

    /// The owner clicked the frog. Nothing in the app calls this until Task 9.
    public func clicked() { routine?.clicked() }

    /// The Mac woke from sleep.
    public func macWoke() { routine?.macWoke() }

    @objc private func didBecomeActive(_ note: Notification) { parts.log.write("becameActive", [:]) }

    /// Opening the app again while it runs shows a hidden frog. There is still one frog.
    /// A frog that has been waiting for a screen since the app opened is shown too.
    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if isHidden { toggleHidden() } else if player.isPaused { showFrog() }
        return false
    }

    public func toggleHidden() {
        isHidden.toggle()
        if isHidden {
            player.isPaused = true
            panel.orderOut(nil)
        } else {
            showFrog()
        }
    }

    /// Finds the starting corner of the screens there are now, draws the current picture once and
    /// puts the window on screen. With no screen there is nothing to do yet; the frog waits.
    /// (Task 10 replaces the corner with a remembered position.) While the frog is visible
    /// nothing looks at the screens again.
    private func showFrog() {
        guard let screen = startingScreen() else { return }
        anchor = Placement.start(on: screen)
        player.isPaused = false                  // draws the current picture once, at the new corner
        panel.orderFrontRegardless()
    }

    private func startPlaying() {
        anchor = startingScreen().map(Placement.start(on:))
        if anchor == nil { player.isPaused = true }     // no screen yet: play on, drawing nothing, until one is there
        if let pose = parts.showPose {
            demo = PoseDemo(pose: pose, player: player, schedule: parts.schedule)
            demo?.start()
        } else {
            let routine = Routine(parts: parts, player: player)
            self.routine = routine
            routine.start()                      // opened normally: sitting, then the brain takes over
        }
        if anchor != nil { panel.orderFrontRegardless() }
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
