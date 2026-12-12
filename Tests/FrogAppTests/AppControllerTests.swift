import AppKit
import Testing
import FrogApp

@MainActor @Test func reopeningShowsAHiddenFrog() {
    let c = AppController(parts: .fake())
    c.toggleHidden()
    #expect(c.isHidden)
    _ = c.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
    #expect(c.isHidden == false)
}
