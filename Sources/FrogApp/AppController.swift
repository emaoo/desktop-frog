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
        showFrog()
    }

    /// Opening the app again while it runs shows a hidden frog. There is still one frog.
    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if isHidden { toggleHidden() }
        return false
    }

    public func toggleHidden() {
        isHidden.toggle()
        if isHidden { panel.orderOut(nil) } else { showFrog() }
    }

    private func showFrog() {
        // The main screen is the one with the menu bar, which is listed first.
        guard let screen = NSScreen.screens.first else { return }
        let anchor = Placement.start(on: ScreenInfo(frame: screen.frame, visible: screen.visibleFrame))
        let frame = Frame(layers: [Layer(rows: Sprites.idle, x: 0, bottom: 0)])
        panel.show(frame, bounds: frame.bounds, anchor: anchor)
    }
}
