import AppKit
import Testing
import FrogArt
import FrogBody

@MainActor @Test func drawingNeverPutsTheWindowOnScreenButShowingDoes() {
    _ = NSApplication.shared
    let panel = FrogPanel()
    defer { panel.orderOut(nil); panel.close() }
    let frame = Frame(layers: [Layer(rows: Sprites.idle, x: 0, bottom: 0)])
    let bounds = Animator.bounds(.sitting, maxLift: 15)
    panel.draw(frame, bounds: bounds, anchor: CGPoint(x: 100, y: 100))
    #expect(!panel.isVisible)           // a hidden frog stays hidden
    #expect(panel.frame == CGRect(x: 96, y: 100, width: 84, height: 56))    // and the window is still set
    panel.show(frame, bounds: bounds, anchor: CGPoint(x: 100, y: 100))
    #expect(panel.isVisible)
    panel.orderOut(nil)
    panel.draw(frame, bounds: bounds, anchor: CGPoint(x: 100, y: 100))
    #expect(!panel.isVisible)
}

@MainActor @Test func theWindowKeepsItsFeetStillWhenItsSizeChanges() {
    _ = NSApplication.shared
    let panel = FrogPanel()
    defer { panel.orderOut(nil); panel.close() }
    let anchor = CGPoint(x: 300, y: 50)
    let sitting = Frame(layers: [Layer(rows: Sprites.idle, x: 0, bottom: 0)])
    panel.draw(sitting, bounds: Animator.bounds(.sitting, maxLift: 15), anchor: anchor)
    #expect(panel.frame == CGRect(x: 296, y: 50, width: 84, height: 56))     // the puff reaches 4 points left of the feet
    let jump = Animator.bounds(.jumping, maxLift: 15)
    panel.draw(Animator.frame(Scene(pose: .jumping, elapsed: 1.216)), bounds: jump, anchor: anchor)
    // the frame's origin is the anchor plus the bounds' own corner, 2 points a cell: the body is not moved
    #expect(panel.frame.origin == CGPoint(x: anchor.x + Double(jump.minX) * 2, y: anchor.y + Double(jump.minY) * 2))
    #expect(panel.frame.height > 56)
    panel.draw(sitting, bounds: Animator.bounds(.sitting, maxLift: 15), anchor: anchor)
    #expect(panel.frame == CGRect(x: 296, y: 50, width: 84, height: 56))     // and back again, the feet where they were
}
