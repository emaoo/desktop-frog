import AppKit
import FrogArt

/// The see-through window the frog lives in. It never takes keyboard focus.
@MainActor public final class FrogPanel: NSPanel {
    private let frogView = FrogView()

    public init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        ignoresMouseEvents = false      // empty pixels inside the window still get clicks
        isReleasedWhenClosed = false
        contentView = frogView
    }

    public override var canBecomeKey: Bool { false }
    public override var canBecomeMain: Bool { false }

    /// Lets the laptop hang off a screen edge without moving the body.
    public override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    /// Draws `frame` so that the sitting frog's feet are at `anchor`. The window
    /// changes size and picture together. This never puts the window on screen.
    public func draw(_ frame: Frame, bounds: CellRect, anchor: CGPoint) {
        setFrame(Placement.windowFrame(anchor: anchor, bounds: bounds), display: false)
        frogView.show(frame, bounds: bounds)
    }

    /// Draws, then puts the window on screen.
    public func show(_ frame: Frame, bounds: CellRect, anchor: CGPoint) {
        draw(frame, bounds: bounds, anchor: anchor)
        orderFrontRegardless()
    }
}
