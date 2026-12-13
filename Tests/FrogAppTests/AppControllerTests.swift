import AppKit
import Testing
import FrogApp
import FrogArt
import FrogBody
import FrogBrain

@MainActor @Test func reopeningShowsAHiddenFrog() {
    let c = AppController(parts: .fake())
    c.startingScreen = { farScreen }            // far from every real screen: nothing flashes
    defer { if !c.isHidden { c.toggleHidden() } }
    c.toggleHidden()
    #expect(c.isHidden)
    _ = c.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
    #expect(c.isHidden == false)
}

@MainActor @Test func theAppsOwnStartingScreenIsTheMainScreen() {
    // Looks at the default without launching anything, so no window is shown.
    let main = NSScreen.screens.first.map { ScreenInfo(frame: $0.frame, visible: $0.visibleFrame) }
    #expect(AppController(parts: .fake()).startingScreen() == main)
}

/// A screen a test can change (or take away) while the app runs.
@MainActor final class ScreenBox {
    var screen: ScreenInfo?
    init(_ screen: ScreenInfo?) { self.screen = screen }
}
// Every screen a test makes up lies 40 000 points from the origin, far outside any real screen.
let far: CGFloat = 40_000
let bigScreen = ScreenInfo(frame: CGRect(x: far, y: far, width: 1000, height: 800),
                                   visible: CGRect(x: far, y: far + 30, width: 1000, height: 770))
let smallScreen = ScreenInfo(frame: CGRect(x: far, y: far, width: 600, height: 500),
                                     visible: CGRect(x: far, y: far, width: 600, height: 480))
let farScreen = bigScreen
// The frog's feet are 40 points in from the right edge of the visible area and 80 wide; the window
// reaches 4 points further left for the throat's puff.
private let bigWindow = CGRect(x: far + 876, y: far + 30, width: 84, height: 56)
private let smallWindow = CGRect(x: far + 476, y: far, width: 84, height: 56)

@MainActor func panels() -> [FrogPanel] { NSApplication.shared.windows.compactMap { $0 as? FrogPanel } }

/// True if any part of `frame` is on a real screen.
@MainActor func touchesARealScreen(_ frame: CGRect) -> Bool {
    !frame.isEmpty && NSScreen.screens.contains { $0.frame.intersects(frame) }
}

/// Remembers every time a window moved or changed size onto a real screen, however briefly.
@MainActor final class RealScreenWatcher {
    private(set) var offenders: [CGRect] = []
    private var tokens: [NSObjectProtocol] = []
    init(_ window: NSWindow) {
        for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification] {
            tokens.append(NotificationCenter.default.addObserver(forName: name, object: window, queue: nil) { [weak self, weak window] _ in
                MainActor.assumeIsolated {
                    guard let frame = window?.frame else { return }
                    if touchesARealScreen(frame) { self?.offenders.append(frame) }
                }
            })
        }
    }
    func stop() { tokens.forEach(NotificationCenter.default.removeObserver); tokens = [] }
}

/// Launches a controller the way the app does and finds its own window, not one
/// left by another test. The frog starts on a made-up screen far from every real one, and the
/// test fails if its window is on a real screen at any moment (a watcher sees every move and resize). Closes the window afterwards; the menu bar
/// icon goes when the controller is released.
@MainActor func withLaunchedFrog(login: FakeLogin = FakeLogin(), time: FakeTime = FakeTime(),
                                 logPath: String? = nil, showPose: Pose? = nil, screens: ScreenBox? = nil,
                                 input: InputReading? = nil, timings: Timings = .standard, seed: UInt64 = 1,
                                 parts: AppParts? = nil,
                                 _ body: (AppController, FrogPanel) -> Void) {
    _ = NSApplication.shared
    let before = Set(panels().map(ObjectIdentifier.init))
    let controller = AppController(parts: parts ?? .fake(login: login, time: time, logPath: logPath, showPose: showPose,
                                                          input: input, timings: timings, seed: seed))
    let box = screens ?? ScreenBox(farScreen)
    controller.startingScreen = { box.screen }
    controller.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
    let mine = panels().filter { !before.contains(ObjectIdentifier($0)) }
    #expect(mine.count == 1)
    guard let panel = mine.first else { return }
    defer { panel.orderOut(nil); panel.close() }
    let watcher = RealScreenWatcher(panel)         // sees every move and resize, not only the first and last frame
    #expect(!touchesARealScreen(panel.frame), "the frog's window is on a real screen: \(panel.frame)")
    body(controller, panel)
    #expect(!touchesARealScreen(panel.frame), "the frog's window ended on a real screen: \(panel.frame)")
    watcher.stop()
    #expect(watcher.offenders.isEmpty, "the frog's window was on a real screen at some moment: \(watcher.offenders)")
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

@MainActor @Test func theMenuBarIconIsConnectedToOurMenuAndOpeningItAsksTheSystem() {
    // The menu is NOT opened for real. Real menu tracking makes AppKit stop the main run loop
    // (`-[NSMenuTrackingSession _performPreDispatchDismissalActions]` posts an event at the start of
    // the queue, which calls CFRunLoopStop on the main loop), and that made `swift test` exit early with
    // code 0 and no summary. Instead: the icon's status item holds our menu, and the menu's own
    // opening hook, which AppKit calls before showing it, asks the system for the real setting.
    let login = FakeLogin(.off)
    withLaunchedFrog(login: login) { controller, _ in
        let button = controller.menuBarButton
        let menu = controller.menuBarMenu
        #expect(button != nil && button?.image != nil)              // the icon is there, with its picture
        #expect(menu?.items.map(\.title).contains("Quit Frog") == true || menu?.items.last?.title.contains("Quit") == true,
                "\(menu?.items.map(\.title) ?? [])")
        #expect(menu?.items.contains { $0.title.contains("Hide") || $0.title.contains("Show") } == true)
        let before = login.statusReads
        menu?.delegate?.menuWillOpen?(menu!)
        #expect(login.statusReads > before)         // opening it asks the system for the real setting
        // and what it asked for is what it shows
        login.status = .on
        menu?.delegate?.menuWillOpen?(menu!)
        #expect(menu?.items.contains { $0.state == .on } == true)
    }
}

private func events(_ path: String) throws -> [String] { try readLog(path).map { $0["event"] as? String ?? "?" } }

@MainActor @Test func aHiddenFrogStaysHiddenWhateverIsPlayed() throws {
    // The brain keeps running while hidden (Task 11 changes that), so the routine changes activity
    // several times. None of it may be drawn or bring the window back.
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, logPath: path, input: input, timings: Timings.standard.spedUp(by: 60)) { controller, panel in
        #expect(panel.isVisible)
        controller.toggleHidden()
        #expect(!panel.isVisible)
        let linesWhenHidden = (try? readLog(path).count) ?? -1
        let player = controller.player
        player.blink(); player.croak()
        player.play(.laptop)
        time.advance(to: 3)
        player.play(.jumping)
        time.advance(to: 8)
        player.still = true; player.still = false
        player.refresh()
        for k in 8..<400 {                      // an owner who types all the time, over 6 minutes of routine at speed 60
            time.advance(to: Double(k) + 0.5); input.touch(); time.advance(to: Double(k + 1))
        }
        controller.clicked()                    // even a jump, hidden
        time.advance(to: 410)
        #expect(!panel.isVisible, "the window came back by itself")
        let hidden = Array(((try? events(path)) ?? []).dropFirst(linesWhenHidden))
        #expect(hidden.filter { $0 == "changed" }.count >= 5, "the routine hardly ran: \(hidden)")
        #expect(!hidden.contains("drew") && !hidden.contains("window"), "something was drawn while hidden")
        let before = (try? readLog(path).count) ?? 0
        controller.toggleHidden()                           // Show Frog
        #expect(panel.isVisible)
        let shown = Array(((try? events(path)) ?? []).dropFirst(before))
        // The current picture, once, with its window if that changed.
        #expect(shown == ["window", "drew"] || shown == ["drew"], "\(shown)")
        time.advance(to: 430)
        #expect(panel.isVisible)
    }
}

@MainActor @Test func theLogShowsWhatWasDrawnAndWhereTheWindowIs() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let time = FakeTime()
    withLaunchedFrog(time: time, logPath: path) { controller, panel in
        let all = (try? readLog(path)) ?? []
        let first = all.filter { ["window", "drew"].contains($0["event"] as? String ?? "") }
        #expect(all.map { $0["event"] as? String } == ["began", "window", "drew"])
        #expect(first.map { $0["event"] as? String } == ["window", "drew"])
        #expect(first[1]["pose"] as? String == "sitting")           // opened normally: sitting
        // the window's frame, as logged, is where the panel really is
        let w = first[0]
        let logged = CGRect(x: Double(w["x"] as? String ?? "") ?? -1, y: Double(w["y"] as? String ?? "") ?? -1,
                            width: Double(w["w"] as? String ?? "") ?? -1, height: Double(w["h"] as? String ?? "") ?? -1)
        #expect(logged == panel.frame)
        // 84 x 56 points: the 80-point frog plus 4 for the throat's puff. The frog's feet stay at the starting corner.
        let start = Placement.start(on: farScreen)
        #expect(logged == CGRect(x: start.x - 4, y: start.y, width: 84, height: 56))

        time.now = 5
        controller.player.play(.dangling)
        let more = ((try? readLog(path)) ?? []).filter { ["window", "drew"].contains($0["event"] as? String ?? "") }
        #expect(more.map { $0["event"] as? String } == ["window", "drew", "window", "drew"])
        #expect(more[3]["pose"] as? String == "dangling" && more[3]["t"] as? Double == 5)
        #expect(more[2]["x"] as? String != nil && more[2]["w"] as? String != more[0]["w"] as? String
                || more[2]["h"] as? String != more[0]["h"] as? String)      // another pose, another window

        // the same frame again is not logged again
        controller.player.play(.dangling)
        controller.player.refresh()
        let pictures = { ((try? events(path)) ?? []).filter { $0 == "window" || $0 == "drew" } }
        #expect(pictures().count == 4)
        // the same window with another picture (the legs swap 0.45 s in): a drew and no window
        time.advance(to: 5.5)
        #expect(pictures() == ["window", "drew", "window", "drew", "drew"])
    }
}

@MainActor @Test func becomingActiveIsLogged() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    withLaunchedFrog(logPath: path) { _, _ in
        let before = ((try? events(path)) ?? []).count
        NotificationCenter.default.post(name: NSApplication.didBecomeActiveNotification, object: NSApplication.shared)
        let after = (try? events(path)) ?? []
        #expect(after.count == before + 1 && after.last == "becameActive")
        #expect((try? readLog(path))?.last?.count == 2)             // t and event: nothing about which app
    }
}

@MainActor @Test func showPoseHoldsThatPoseOnTheRealWindow() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let time = FakeTime()
    withLaunchedFrog(time: time, logPath: path, showPose: .sleeping) { _, panel in
        time.advance(to: 10)
        let poses = ((try? readLog(path)) ?? []).filter { $0["event"] as? String == "drew" }.map { $0["pose"] as? String }
        #expect(!poses.isEmpty && poses.allSatisfy { $0 == "sleeping" })
        #expect(panel.isVisible)
    }
}

@MainActor @Test func normalLaunchSitsShowsItsWindowAndOnlyWaitsForTheNextCheck() {
    let time = FakeTime()
    let input = FakeInput(time)
    withLaunchedFrog(time: time, input: input) { controller, panel in
        #expect(controller.player.pose == .sitting && panel.isVisible)
        // Sitting with nothing to animate: the one-second check is the only thing waiting, and it is loose by 0.1 s.
        #expect(time.pending.count == 1)
        #expect(time.pending.first?.due == 1 && time.pending.first?.tolerance == 0.1)
        for k in 1...100 {
            time.advance(to: Double(k) + 0.5); input.touch(); time.advance(to: Double(k + 1))
            // never more than the check and the player's one timer, and a hair-thin window never shows another
            #expect(time.pending.count <= 2, "\(time.pending.count) waits at \(k)")
        }
        #expect(panel.isVisible)
    }
}

@MainActor @Test(arguments: [false, true]) func showingAgainFindsTheStartingCornerOfTheScreensThatAreThereNow(reopen: Bool) throws {
    let screens = ScreenBox(bigScreen)
    withLaunchedFrog(screens: screens) { controller, panel in
        #expect(panel.frame == bigWindow)
        controller.toggleHidden()
        screens.screen = smallScreen            // the monitor was unplugged, or the resolution changed
        #expect(panel.frame == bigWindow)       // nothing moves while hidden
        if reopen {
            _ = controller.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
        } else {
            controller.toggleHidden()           // Show Frog
        }
        #expect(!controller.isHidden && panel.isVisible)
        #expect(panel.frame == smallWindow)
    }
}

@MainActor @Test func aVisibleFrogIsNotMovedWhenTheScreenChanges() {
    let screens = ScreenBox(bigScreen)
    let time = FakeTime()
    withLaunchedFrog(time: time, showPose: .laptop, screens: screens) { controller, panel in
        let before = panel.frame
        screens.screen = smallScreen
        time.advance(to: 12)                    // pictures change; the corner is not looked up again
        _ = controller.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: true)
        #expect(panel.frame.origin == before.origin)
    }
}

@MainActor @Test(arguments: [false, true]) func aFrogOpenedWithNoScreenAppearsOnceThereIsOne(hideFirst: Bool) throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let screens = ScreenBox(nil)
    withLaunchedFrog(logPath: path, screens: screens) { controller, panel in
        #expect(!panel.isVisible)               // no screen: no empty window on screen
        #expect(((try? events(path)) ?? []) == ["began"])       // the routine began; nothing was drawn
        screens.screen = bigScreen
        if hideFirst {
            controller.toggleHidden()           // Hide Frog, then Show Frog
            #expect(!panel.isVisible)
            controller.toggleHidden()
        } else {
            _ = controller.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
        }
        #expect(panel.isVisible)
        #expect(panel.frame == bigWindow)       // a real frog, in its place
        #expect(((try? events(path)) ?? []) == ["began", "window", "drew"])
    }
}

@MainActor @Test func theDemoKeepsRunningPastItsFirstStep() throws {
    // A jump is 3.2 s, then 1 s of sitting, then another jump: this only happens if the app keeps the demo.
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let time = FakeTime()
    withLaunchedFrog(time: time, logPath: path, showPose: .jumping) { _, _ in
        time.advance(to: 9)
        var poses: [String] = []
        for case let line in (try? readLog(path)) ?? [] where line["event"] as? String == "drew" {
            let pose = line["pose"] as? String ?? "?"
            if poses.last != pose { poses.append(pose) }
        }
        #expect(poses == ["jumping", "sitting", "jumping", "sitting", "jumping"], "\(poses)")
    }
}


@MainActor @Test func theRealScreenWatcherSeesAWindowMovingOntoARealScreenEvenIfItLeavesAtOnce() throws {
    // The window is never shown here, so nothing flashes; the watcher must still notice the frame.
    _ = NSApplication.shared
    guard let screen = NSScreen.screens.first else { return }
    let panel = FrogPanel()
    defer { panel.close() }
    let watcher = RealScreenWatcher(panel)
    defer { watcher.stop() }
    panel.setFrame(CGRect(x: screen.frame.minX + 10, y: screen.frame.minY + 10, width: 84, height: 56), display: false)
    panel.setFrame(CGRect(x: far, y: far, width: 84, height: 56), display: false)     // gone again before anyone could look
    #expect(!touchesARealScreen(panel.frame))
    #expect(!watcher.offenders.isEmpty, "the watcher missed a move onto a real screen")
}
