import AppKit
import Testing
import FrogApp
import FrogBody

@MainActor @Test func reopeningShowsAHiddenFrog() {
    let c = AppController(parts: .fake())
    c.toggleHidden()
    #expect(c.isHidden)
    _ = c.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
    #expect(c.isHidden == false)
}

@MainActor private func panels() -> [FrogPanel] { NSApplication.shared.windows.compactMap { $0 as? FrogPanel } }

/// Launches a controller the way the app does and finds its own window, not one
/// left by another test. Closes the window afterwards; the menu bar icon goes
/// when the controller is released.
@MainActor private func withLaunchedFrog(login: FakeLogin = FakeLogin(),
                                         _ body: (AppController, FrogPanel) -> Void) {
    _ = NSApplication.shared
    let before = Set(panels().map(ObjectIdentifier.init))
    let controller = AppController(parts: .fake(login: login))
    controller.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
    let mine = panels().filter { !before.contains(ObjectIdentifier($0)) }
    #expect(mine.count == 1)
    guard let panel = mine.first else { return }
    defer { panel.orderOut(nil); panel.close() }
    body(controller, panel)
}

@MainActor @Test func launchShowsHidingRemovesAndReopeningRestoresTheWindow() {
    withLaunchedFrog { controller, panel in
        #expect(panel.isVisible)                    // opening always shows the frog
        controller.toggleHidden()
        #expect(controller.isHidden && !panel.isVisible)
        _ = controller.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
        #expect(!controller.isHidden && panel.isVisible)
        #expect(panels().filter(\.isVisible).count >= 1)
        controller.toggleHidden()                    // the menu's Show Frog route
        controller.toggleHidden()
        #expect(panel.isVisible)
    }
}

@MainActor private func statusButton(in v: NSView) -> NSStatusBarButton? {
    if let b = v as? NSStatusBarButton { return b }
    for s in v.subviews { if let f = statusButton(in: s) { return f } }
    return nil
}

@MainActor @Test func theMenuBarIconOpensTheMenu() {
    let login = FakeLogin(.off)
    withLaunchedFrog(login: login) { _, _ in
        let buttons = NSApplication.shared.windows.compactMap { $0.contentView }.compactMap { statusButton(in: $0) }
        // Other tests' icons may linger; every one belongs to a controller with its own fake,
        // so look for the one whose click makes this test's fake report a status read.
        let before = login.statusReads
        for button in buttons where login.statusReads == before {
            // Menu tracking blocks until it ends, so end it from a timer that also runs while tracking.
            let escape = Timer(timeInterval: 0.2, repeats: false) { _ in MainActor.assumeIsolated {
                guard let e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                               timestamp: ProcessInfo.processInfo.systemUptime,
                                               windowNumber: 0, context: nil, characters: "\u{1b}",
                                               charactersIgnoringModifiers: "\u{1b}", isARepeat: false,
                                               keyCode: 53) else { return }
                NSApplication.shared.postEvent(e, atStart: true)
            } }
            RunLoop.main.add(escape, forMode: .common)
            button.performClick(nil)
            escape.invalidate()
        }
        #expect(login.statusReads > before)         // the open menu asked the system for the real setting
    }
}
