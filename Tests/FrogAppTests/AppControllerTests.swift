import AppKit
import Testing
import FrogApp
import FrogArt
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
@MainActor private func withLaunchedFrog(login: FakeLogin = FakeLogin(), time: FakeTime = FakeTime(),
                                         logPath: String? = nil, showPose: Pose? = nil,
                                         _ body: (AppController, FrogPanel) -> Void) {
    _ = NSApplication.shared
    let before = Set(panels().map(ObjectIdentifier.init))
    let controller = AppController(parts: .fake(login: login, time: time, logPath: logPath, showPose: showPose))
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

private func events(_ path: String) throws -> [String] { try readLog(path).map { $0["event"] as? String ?? "?" } }

@MainActor @Test func aHiddenFrogStaysHiddenWhateverIsPlayed() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let time = FakeTime()
    withLaunchedFrog(time: time, logPath: path) { controller, panel in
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
        player.play(.sleeping)
        time.advance(to: 20)
        player.still = true; player.still = false
        player.refresh()
        #expect(!panel.isVisible, "the window came back by itself")
        #expect((try? readLog(path).count) == linesWhenHidden, "something was drawn while hidden")
        #expect(time.pending.isEmpty)
        controller.toggleHidden()                           // Show Frog
        #expect(panel.isVisible)
        let shown = (try? events(path)) ?? []
        // The current picture, once. It is the sleeping frog, whose window differs from the sitting
        // frog's, so its window frame is logged just before it.
        #expect(Array(shown.dropFirst(linesWhenHidden)) == ["window", "drew"], "\(shown)")
        time.advance(to: 30)
        #expect(panel.isVisible)
    }
}

@MainActor @Test func theLogShowsWhatWasDrawnAndWhereTheWindowIs() throws {
    let folder = try tempFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("a.log").path
    let time = FakeTime()
    withLaunchedFrog(time: time, logPath: path) { controller, panel in
        let first = (try? readLog(path)) ?? []
        #expect(first.map { $0["event"] as? String } == ["window", "drew"])
        #expect(first[1]["pose"] as? String == "sitting")           // opened normally: sitting
        // the window's frame, as logged, is where the panel really is
        let w = first[0]
        let logged = CGRect(x: Double(w["x"] as? String ?? "") ?? -1, y: Double(w["y"] as? String ?? "") ?? -1,
                            width: Double(w["w"] as? String ?? "") ?? -1, height: Double(w["h"] as? String ?? "") ?? -1)
        #expect(logged == panel.frame)
        // 84 x 56 points: the 80-point frog plus 4 for the throat's puff. The frog's feet stay at the starting corner.
        let screen = try! #require(NSScreen.screens.first)
        let start = Placement.start(on: ScreenInfo(frame: screen.frame, visible: screen.visibleFrame))
        #expect(logged == CGRect(x: start.x - 4, y: start.y, width: 84, height: 56))

        time.now = 5
        controller.player.play(.dangling)
        let more = (try? readLog(path)) ?? []
        #expect(more.map { $0["event"] as? String } == ["window", "drew", "window", "drew"])
        #expect(more[3]["pose"] as? String == "dangling" && more[3]["t"] as? Double == 5)
        #expect(more[2]["x"] as? String != nil && more[2]["w"] as? String != more[0]["w"] as? String
                || more[2]["h"] as? String != more[0]["h"] as? String)      // another pose, another window

        // the same frame again is not logged again
        controller.player.play(.dangling)
        controller.player.refresh()
        #expect(((try? readLog(path)) ?? []).count == 4)
        // the same window with another picture (the legs swap 0.45 s in): a drew and no window
        time.advance(to: 5.5)
        #expect(((try? events(path)) ?? []) == ["window", "drew", "window", "drew", "drew"])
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

@MainActor @Test func normalLaunchPlaysSittingWithNoLog() {
    let time = FakeTime()
    withLaunchedFrog(time: time) { controller, panel in
        #expect(controller.player.pose == .sitting)
        time.advance(to: 100)
        #expect(panel.isVisible && time.pending.isEmpty)        // looks still: nothing scheduled
    }
}
