import CoreGraphics
import Testing
import FrogArt
import FrogBody

let screen = CGRect(x: 0, y: 0, width: 1710, height: 1107)
@Test func startsAboveABottomDock() {
    #expect(Placement.start(on: .init(frame: screen, visible: CGRect(x: 0, y: 65, width: 1710, height: 1004))) == CGPoint(x: 1590, y: 65))
}
@Test func startsBesideARightDock() {
    #expect(Placement.start(on: .init(frame: screen, visible: CGRect(x: 0, y: 0, width: 1640, height: 1069))) == CGPoint(x: 1520, y: 0))
}
@Test func startsOnTheBottomEdgeWithALeftOrHiddenDock() {
    #expect(Placement.start(on: .init(frame: screen, visible: CGRect(x: 70, y: 0, width: 1640, height: 1069))) == CGPoint(x: 1590, y: 0))
    #expect(Placement.start(on: .init(frame: screen, visible: CGRect(x: 0, y: 0, width: 1710, height: 1069))) == CGPoint(x: 1590, y: 0))
}
@Test func windowMovesButTheBodyDoesNot() {
    let a = CGPoint(x: 100, y: 50)
    #expect(Placement.windowFrame(anchor: a, bounds: .init(minX: -24, minY: 0, maxX: 40, maxY: 28)) == CGRect(x: 52, y: 50, width: 128, height: 56))
}
