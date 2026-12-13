import Foundation
import Testing
import FrogArt

// MARK: - Helpers

private func scene(_ pose: Pose, _ t: Double, blink: Double? = nil, croak: Double? = nil,
                   maxLift: Int = 15, still: Bool = false) -> Scene {
    Scene(pose: pose, elapsed: t, sinceBlink: blink, sinceCroak: croak, maxLift: maxLift, still: still)
}
private func frame(_ pose: Pose, _ t: Double, blink: Double? = nil, croak: Double? = nil,
                   maxLift: Int = 15) -> Frame {
    Animator.frame(scene(pose, t, blink: blink, croak: croak, maxLift: maxLift))
}
private func layers(_ f: Frame, _ rows: [String]) -> [Layer] { f.layers.filter { $0.rows == rows } }
private func only(_ f: Frame, _ rows: [String]) -> Layer? {
    let found = layers(f, rows)
    return found.count == 1 ? found[0] : nil
}
private func zCount(_ f: Frame) -> Int { f.layers.filter { $0.pixel == 1 }.count }
/// The jumping frog's body height in cells: the hanging body rides 8 cells
/// above its feet; the squash and the sitting body stand on the ground.
private func bodyHeight(_ f: Frame) -> Int? {
    if let hang = only(f, Sprites.hang) { return hang.bottom - 8 }
    if let squash = only(f, Sprites.squash) { return squash.bottom }
    if let idle = only(f, Sprites.idle) { return idle.bottom }
    return nil
}
private let happyIdle = Frame(layers: [
    Layer(rows: Sprites.idle, x: 0, bottom: 0),
    Layer(rows: Sprites.happyEye, x: 4, bottom: 20),
    Layer(rows: Sprites.happyEye, x: 18, bottom: 20),
])
private func heart(bottom: Int) -> Layer { Layer(rows: Sprites.heart, x: 40, bottom: bottom) }
private func seconds(from: Double, to: Double, step: Double) -> [Double] {
    var out: [Double] = []; var i = 0.0
    while from + i * step < to - 1e-12 { out.append(from + i * step); i += 1 }
    return out
}

// MARK: - Position and shape

@Test(arguments: [Pose.sitting, .laptop])
func bodyNeverShifts(_ pose: Pose) {
    for t in seconds(from: 0, to: 20, step: 0.05) {
        // plain, blinking, croaking and both at once
        for (blink, croak) in [(nil, nil), (0.05, nil), (nil, 0.1), (0.1, 0.8)] as [(Double?, Double?)] {
            let idle = only(frame(pose, t, blink: blink, croak: croak), Sprites.idle)
            #expect(idle?.x == 0 && idle?.bottom == 0, "\(pose) at \(t) s, blink \(String(describing: blink)), croak \(String(describing: croak))")
        }
    }
}

@Test(arguments: Pose.allCases.filter { $0 != .jumping })
func windowStaysClose(_ pose: Pose) {
    var union: CellRect?
    for t in seconds(from: 0, to: 20, step: 0.05) {
        let b = Animator.frame(scene(pose, t)).bounds
        union = union.map { $0.union(b) } ?? b
    }
    let u = union!
    let b = Animator.bounds(pose, maxLift: 15)
    // 4 cells are 8 points. The window must hold every frame, with no more than that to spare.
    #expect(b.minX <= u.minX && u.minX - b.minX <= 4, "\(pose) left: window \(b.minX), art \(u.minX)")
    #expect(b.minY <= u.minY && u.minY - b.minY <= 4, "\(pose) bottom: window \(b.minY), art \(u.minY)")
    #expect(b.maxX >= u.maxX && b.maxX - u.maxX <= 4, "\(pose) right: window \(b.maxX), art \(u.maxX)")
    #expect(b.maxY >= u.maxY && b.maxY - u.maxY <= 4, "\(pose) top: window \(b.maxY), art \(u.maxY)")
}

@Test(arguments: Pose.allCases, [0, 4, 15])
func boundsCoverEveryFrameIncludingBlinkAndCroak(_ pose: Pose, _ maxLift: Int) {
    let b = Animator.bounds(pose, maxLift: maxLift)
    let length = pose == .jumping ? 3.3 : 20.0
    for t in seconds(from: 0, to: length, step: 0.01) {
        for (blink, croak) in [(nil, nil), (0.05, nil), (nil, 0.1), (nil, 0.9)] as [(Double?, Double?)] {
            let f = frame(pose, t, blink: blink, croak: croak, maxLift: maxLift).bounds
            #expect(f.minX >= b.minX && f.minY >= b.minY && f.maxX <= b.maxX && f.maxY <= b.maxY,
                    "\(pose) lift \(maxLift) at \(t) s sticks out of its window")
        }
    }
}

@Test func blinkShutsTheEyesForTheBlinkLength() {
    for pose in [Pose.sitting, .laptop] {
        for s in [0.0, 0.1, 0.17] {
            let f = frame(pose, 5, blink: s)
            #expect(layers(f, Sprites.shutEye).map { [$0.x, $0.bottom] } == [[4, 20], [18, 20]], "\(pose) at blink \(s)")
        }
        #expect(layers(frame(pose, 5, blink: 0.18), Sprites.shutEye).isEmpty, "\(pose) blink ends at 0.18")
        #expect(layers(frame(pose, 5), Sprites.shutEye).isEmpty)
    }
    // everything at once, in drawing order
    let busy = frame(.laptop, 0.1, blink: 0.05, croak: 0.1)
    #expect(busy.layers.map(\.rows) == [Sprites.idle, Sprites.shutEye, Sprites.shutEye, Sprites.puff, Sprites.laptop, Sprites.hands])
    #expect(Animator.blinkLength == 0.18 && Animator.croakLength == 1.26 && Animator.jumpLength == 3.2)
    #expect(Animator.airborneRedraw == 1.0 / 30)
}

@Test func croakPuffsTheThroatOnOffOn() {
    func puff(_ s: Double) -> Layer? { only(frame(.sitting, 5, croak: s), Sprites.puff) }
    for s in [0.0, 0.3, 0.46, 0.68, 1.0, 1.25] {
        let p = puff(s)
        #expect(p?.x == -2 && p?.bottom == 6, "puff on at \(s)")
    }
    for s in [0.47, 0.6, 0.67, 1.26, 2.0] { #expect(puff(s) == nil, "puff off at \(s)") }
}

@Test func typingHandsSwapEveryQuarterSecond() {
    func hands(_ t: Double) -> Layer? { only(frame(.laptop, t), Sprites.hands) }
    for (t, bottom) in [(0.0, 2), (0.24, 2), (0.25, 4), (0.49, 4), (0.5, 2), (0.75, 4), (100.0, 2), (100.25, 4)] {
        #expect(hands(t)?.x == -4 && hands(t)?.bottom == bottom, "hands at \(t)")
    }
    let f = frame(.laptop, 0)
    #expect(only(f, Sprites.laptop)?.x == -24 && only(f, Sprites.laptop)?.bottom == 0)
    #expect(f.layers == [Layer(rows: Sprites.idle, x: 0, bottom: 0), Layer(rows: Sprites.laptop, x: -24, bottom: 0),
                         Layer(rows: Sprites.hands, x: -4, bottom: 2)], "whole layers, in drawing order")
}

@Test func sleepingFrogBreathesEvery1_7Seconds() {
    func upper(_ t: Double) -> Layer? { only(frame(.sleeping, t), Array(Sprites.sleep.prefix(7))) }
    for (t, bottom) in [(0.0, 6), (1.69, 6), (1.7, 4), (3.39, 4), (3.4, 6), (5.0, 6), (5.1, 4), (340.0, 6), (341.7, 4), (3400.0, 6)] {
        #expect(upper(t)?.x == 0 && upper(t)?.bottom == bottom, "upper body at \(t)")
    }
    // whole layers, in drawing order, in both breathing states
    let lower = Array(Sprites.sleep.suffix(3)), upper = Array(Sprites.sleep.prefix(7))
    #expect(frame(.sleeping, 0.1).layers == [Layer(rows: lower, x: 0, bottom: 0), Layer(rows: upper, x: 0, bottom: 6)])
    #expect(frame(.sleeping, 8.7).layers == [Layer(rows: lower, x: 0, bottom: 0), Layer(rows: upper, x: 0, bottom: 4)])
}

@Test func dangling() {
    func legs(_ t: Double) -> [String]? { frame(.dangling, t).layers[1].rows }
    #expect(legs(0) == Sprites.legsA && legs(0.449) == Sprites.legsA)
    #expect(legs(0.45) == Sprites.legsB && legs(0.899) == Sprites.legsB)
    #expect(frame(.dangling, 0.45).layers[1] == Layer(rows: Sprites.legsB, x: 0, bottom: 0))
    #expect(legs(0.9) == Sprites.legsA && legs(90.0) == Sprites.legsA && legs(90.45) == Sprites.legsB)
    let f = frame(.dangling, 0)
    #expect(f.layers == [
        Layer(rows: Sprites.hang, x: 0, bottom: 8),
        Layer(rows: Sprites.legsA, x: 0, bottom: 0),
        Layer(rows: Sprites.wideEye, x: 4, bottom: 24),
        Layer(rows: Sprites.wideEye, x: 18, bottom: 24),
    ])
}

// MARK: - The jump

@Test func jumpPositions() {
    let times = [0.576, 0.736, 1.056, 1.216, 1.36, 1.648, 1.792]
    #expect(times.map { bodyHeight(frame(.jumping, $0)) } == [0, 13, 28, 30, 28, 13, 0])

    // never falls before the peak, never rises after
    var previous = 0
    for t in seconds(from: 0.576, to: 1.216, step: 0.001) {
        let h = bodyHeight(frame(.jumping, t))!
        #expect(h >= previous, "fell at \(t)"); previous = h
    }
    for t in seconds(from: 1.216, to: 1.792, step: 0.001) {
        let h = bodyHeight(frame(.jumping, t))!
        #expect(h <= previous, "rose at \(t)"); previous = h
    }
    // the peak follows maxLift, in art pixels, and no higher than 15
    #expect(bodyHeight(frame(.jumping, 1.216, maxLift: 4)) == 8)
    #expect(bodyHeight(frame(.jumping, 1.216, maxLift: 0)) == 0)
    #expect(bodyHeight(frame(.jumping, 1.216, maxLift: 99)) == 30)
    let peak = seconds(from: 0, to: 3.2, step: 0.001).map { bodyHeight(frame(.jumping, $0, maxLift: 4))! }.max()
    #expect(peak == 8)

    // rounding to the nearest cell, not down: worked out separately at every millisecond
    for lift in [15, 9, 4, 1] {
        for t in seconds(from: 0.576, to: 1.792, step: 0.001) {
            let curve = t < 1.216 ? 1 - pow(1 - (t - 0.576) / 0.64, 2) : 1 - pow((t - 1.216) / 0.576, 2)
            let exact = 2 * Double(lift) * curve
            if abs(exact - exact.rounded(.down) - 0.5) < 1e-6 { continue }   // exactly halfway: either cell is right
            let expected = Int(exact.rounded())
            #expect(bodyHeight(frame(.jumping, t, maxLift: lift)) == expected, "lift \(lift) at \(t)")
        }
    }

    // everything in the air rises together
    for t in [0.6, 0.736, 1.056, 1.216, 1.5, 1.79] {
        let f = frame(.jumping, t)
        let lift = bodyHeight(f)!
        // whole layers, so a sideways slip of any one of them is seen too
        #expect(Array(f.layers.prefix(4)) == [
            Layer(rows: Sprites.hang, x: 0, bottom: 8 + lift),
            Layer(rows: Sprites.legsA, x: 0, bottom: lift),
            Layer(rows: Sprites.happyEye, x: 4, bottom: 26 + lift),
            Layer(rows: Sprites.happyEye, x: 18, bottom: 26 + lift),
        ], "air layers at \(t)")
    }
}

@Test func jumpEndpoints() {
    #expect(frame(.jumping, 0) == happyIdle)
    #expect(frame(.jumping, 0.319) == happyIdle)
    #expect(frame(.jumping, 3.2) == happyIdle)
    #expect(frame(.jumping, 5) == happyIdle)

    let squash = Layer(rows: Sprites.squash, x: 0, bottom: 0)
    #expect(frame(.jumping, 0.32) == Frame(layers: [squash]))
    #expect(frame(.jumping, 0.575) == Frame(layers: [squash]))
    #expect(only(frame(.jumping, 0.576), Sprites.hang) != nil)
    #expect(only(frame(.jumping, 0.576), Sprites.squash) == nil)
    #expect(only(frame(.jumping, 1.791), Sprites.hang) != nil)
    // landing: the squash again, on the ground, with the heart still showing
    #expect(frame(.jumping, 1.792) == Frame(layers: [squash, heart(bottom: 34)]))
    #expect(frame(.jumping, 1.983) == Frame(layers: [squash, heart(bottom: 34)]))
    #expect(frame(.jumping, 1.984) == Frame(layers: happyIdle.layers + [heart(bottom: 34)]))
}

@Test func theHeartRisesIntoPlaceThenGoes() {
    func heartBottom(_ t: Double) -> Int? { only(frame(.jumping, t), Sprites.heart)?.bottom }
    #expect(heartBottom(0.76) == nil && heartBottom(0.5) == nil)
    for (t, bottom) in [(0.77, 28), (1.09, 34), (2.0, 34)] {
        #expect(only(frame(.jumping, t), Sprites.heart) == heart(bottom: bottom), "whole heart layer at \(t)")
    }
    #expect(heartBottom(0.77) == 28)                    // 3 art pixels (6 cells) low
    #expect(heartBottom(1.09) == 34 && heartBottom(1.5) == 34 && heartBottom(2.55) == 34)
    #expect(heartBottom(2.56) == nil && heartBottom(3.0) == nil)
    // evenly: one step at a time, never going back down
    var previous = 28
    for t in seconds(from: 0.77, to: 1.09, step: 0.001) {
        let b = heartBottom(t)!
        #expect(b >= previous && b - previous <= 1, "uneven at \(t)"); previous = b
    }
    #expect(heartBottom(0.93) == 31)                    // halfway
    // the heart does not ride along with the jump
    for t in [0.8, 1.216, 1.7] { #expect(only(frame(.jumping, t, maxLift: 15), Sprites.heart)?.x == 40) }
    // it is always the last layer
    for t in seconds(from: 0, to: 3.3, step: 0.01) {
        let f = frame(.jumping, t)
        if let i = f.layers.firstIndex(where: { $0.rows == Sprites.heart }) { #expect(i == f.layers.count - 1) }
    }
}

@Test func airborneCadence() {
    let landing = 1.792
    var times = seconds(from: 0.576, to: landing, step: 0.0123)
    times += [0.576, 1.7, 1.77, 1.78, 1.79, 1.791, 1.7915]
    for t in times {
        let n = Animator.nextChange(scene(.jumping, t))
        let expected = min(1.0 / 30, landing - t)   // written out, not read from Animator
        #expect(n != nil && abs(n! - expected) < 1e-9, "at \(t): \(String(describing: n)), expected \(expected)")
        if let n { #expect(t + n <= landing + 1e-9, "skips past the landing at \(t)") }
    }
    // just before and after the air
    #expect(abs(Animator.nextChange(scene(.jumping, 0.5))! - 0.076) < 1e-9)
    #expect(abs(Animator.nextChange(scene(.jumping, 1.8))! - 0.184) < 1e-9)
}

// MARK: - Boundaries reached a hair early

/// A time within a millionth of a second of a change counts as having reached
/// it: the new picture shows, and no sliver of a redraw is asked for.
private let early = 5e-7

@Test func jumpBoundariesAreReachedHalfAMicrosecondEarly() {
    // (boundary, the time until the next real change after it; nil for none)
    let boundaries: [(Double, Double?)] = [
        (0.32, 0.256), (0.576, 1.0 / 30), (1.792, 0.192), (1.984, 0.576), (2.56, nil),
    ]
    for (b, next) in boundaries {
        let s = scene(.jumping, b - early)
        let n = Animator.nextChange(s)
        if let next {
            #expect(n != nil && abs(n! - next) < 1e-4, "next change after \(b): \(String(describing: n)), expected \(next)")
        } else {
            #expect(n == nil, "nothing is due after \(b)")
        }
        // the picture is the one that shows a moment after the boundary
        let after = Animator.frame(scene(.jumping, b + 0.0005))
        if b == 0.576 {
            #expect(Animator.frame(s).layers.first?.rows == Sprites.hang && after.layers.first?.rows == Sprites.hang)
        } else {
            #expect(Animator.frame(s) == after, "picture at \(b) - 0.5 µs")
        }
    }
    // the heart appears 6 cells low
    #expect(only(Animator.frame(scene(.jumping, 0.77 - early)), Sprites.heart) == heart(bottom: 28))
}

@Test func blinkCroakAndSwapBoundariesAreReachedHalfAMicrosecondEarly() {
    #expect(layers(frame(.sitting, 5, blink: 0.18 - early), Sprites.shutEye).isEmpty)
    #expect(Animator.nextChange(scene(.sitting, 5, blink: 0.18 - early)) == nil)
    func puffed(_ s: Double) -> Bool { only(frame(.sitting, 5, croak: s), Sprites.puff) != nil }
    #expect(!puffed(0.47 - early) && puffed(0.68 - early) && !puffed(1.26 - early))
    for (s, next) in [(0.47, 0.21), (0.68, 0.58), (1.26, nil)] as [(Double, Double?)] {
        let n = Animator.nextChange(scene(.sitting, 5, croak: s - early))
        if let next { #expect(n != nil && abs(n! - next) < 1e-4, "after croak \(s): \(String(describing: n))") }
        else { #expect(n == nil, "nothing is due after croak \(s)") }
    }
    // repeating swaps and z's, too
    #expect(only(frame(.laptop, 0.25 - early), Sprites.hands)?.bottom == 4)
    #expect(only(frame(.sleeping, 1.7 - early), Array(Sprites.sleep.prefix(7)))?.bottom == 4)
    #expect(frame(.dangling, 0.45 - early).layers[1].rows == Sprites.legsB)
    #expect(zCount(frame(.sleeping, 0.54 - early)) == 1 && zCount(frame(.sleeping, 3.96 - early)) == 0)
    #expect(Animator.nextChange(scene(.laptop, 0.25 - early))! > 0.2)
}

// MARK: - z's

@Test func zsAppearOneByOne() {
    let times = [0.2, 1.0, 2.0, 3.0, 4.2]
    #expect(times.map { zCount(frame(.sleeping, $0)) } == [0, 1, 2, 3, 0])
    // exactly on each change, and the same after many repeats of the 4.5 s cycle
    for cycle in [0.0, 4.5, 450.0, 4500.0] {
        let at: [(Double, Int)] = [(0.53, 0), (0.54, 1), (1.43, 1), (1.44, 2), (2.33, 2), (2.34, 3), (3.95, 3), (3.96, 0), (4.49, 0)]
        for (offset, count) in at {
            #expect(zCount(frame(.sleeping, cycle + offset)) == count, "cycle \(cycle) offset \(offset)")
        }
    }
    let f = frame(.sleeping, 3.0)
    #expect(f.layers.filter { $0.pixel == 1 }.map { [$0.x, $0.bottom] } == [[38, 18], [43, 24], [41, 31]])
    #expect(f.layers.filter { $0.pixel == 1 }.allSatisfy { $0.rows == Sprites.z })
    #expect(f.layers.suffix(3).allSatisfy { $0.pixel == 1 }, "z's are drawn last")
}

// MARK: - Reduce Motion

@Test(arguments: Pose.allCases)
func stillMeansStill(_ pose: Pose) {
    let base = scene(pose, 0, still: true)
    for t in [0.0, 0.3, 1.0, 2.0, 5.0, 100.0] {
        for (blink, croak) in [(nil, nil), (0.05, nil), (nil, 0.1)] as [(Double?, Double?)] {
            let s = scene(pose, t, blink: blink, croak: croak, still: true)
            #expect(Animator.nextChange(s) == nil, "\(pose) at \(t)")
            #expect(Animator.frame(s) == Animator.frame(base), "\(pose) at \(t) changed")
        }
    }
}

@Test func aStillJumpShowsTheHeartAndHappyFaceForItsWholeLength() {
    let expected = Frame(layers: happyIdle.layers + [heart(bottom: 34)])
    for t in seconds(from: 0, to: 3.3, step: 0.01) {
        for lift in [0, 15] {
            #expect(Animator.frame(scene(.jumping, t, maxLift: lift, still: true)) == expected, "at \(t)")
        }
    }
}

// MARK: - Redraw times

/// What the outside world does: blinks and croaks start at fixed times.
private let blinkStarts = [3.0, 7.2, 12.0]
private let croakStarts = [7.0, 15.0]
private func sceneWithEvents(_ pose: Pose, _ t: Double) -> Scene {
    guard pose == .sitting || pose == .laptop else { return scene(pose, t) }
    return scene(pose, t,
                 blink: blinkStarts.filter { $0 <= t }.last.map { t - $0 },
                 croak: croakStarts.filter { $0 <= t }.last.map { t - $0 })
}

@Test(arguments: Pose.allCases)
func nextChangeIsNeverLate(_ pose: Pose) {
    let length = pose == .jumping ? 3.2 : 20.0
    let outside = (pose == .sitting || pose == .laptop) ? blinkStarts + croakStarts : []
    var checked = 0
    for i in 0...Int(length / 0.005) {
        let t = Double(i) * 0.005
        if pose == .jumping && t >= 0.576 && t < 1.792 { continue }     // airborne: redrawn on a fixed beat
        let now = Animator.frame(sceneWithEvents(pose, t))
        let nextOutside = outside.filter { $0 > t }.min() ?? .infinity
        if let n = Animator.nextChange(sceneWithEvents(pose, t)) {
            #expect(n > 0, "\(pose) at \(t) gave \(n)")
            guard t + n + 0.001 < nextOutside else { continue }
            if n > 0.001 {
                #expect(Animator.frame(sceneWithEvents(pose, t + n - 0.001)) == now, "\(pose) changed before \(t) + \(n)")
            }
            #expect(Animator.frame(sceneWithEvents(pose, t + n + 0.001)) != now, "\(pose) did not change at \(t) + \(n)")
        } else {
            // nothing is due: the picture holds until the outside world changes it
            let until = min(t + 1.0, nextOutside - 0.001)
            if until > t {
                #expect(Animator.frame(sceneWithEvents(pose, until)) == now, "\(pose) changed after nil at \(t)")
            }
        }
        checked += 1
    }
    #expect(checked > 300)
}

@Test func theQuietPosesTellTheTruthAboutWhenTheyChange() {
    // sitting has nothing due on its own; laptop and sleeping always have something
    #expect(Animator.nextChange(scene(.sitting, 3)) == nil)
    #expect(Animator.nextChange(scene(.sitting, 3, blink: 0.1)).map { abs($0 - 0.08) < 1e-9 } == true)
    #expect(Animator.nextChange(scene(.sitting, 3, croak: 0.1)).map { abs($0 - 0.37) < 1e-9 } == true)
    #expect(Animator.nextChange(scene(.sitting, 3, croak: 0.5)).map { abs($0 - 0.18) < 1e-9 } == true)
    #expect(Animator.nextChange(scene(.sitting, 3, croak: 0.7)).map { abs($0 - 0.56) < 1e-9 } == true)
    #expect(Animator.nextChange(scene(.sitting, 3, blink: 0.18, croak: 1.26)) == nil)
    #expect(Animator.nextChange(scene(.laptop, 0.1)).map { abs($0 - 0.15) < 1e-9 } == true)
    #expect(Animator.nextChange(scene(.dangling, 0.1)).map { abs($0 - 0.35) < 1e-9 } == true)
    #expect(Animator.nextChange(scene(.sleeping, 0.1)).map { abs($0 - 0.44) < 1e-9 } == true)
    #expect(Animator.nextChange(scene(.jumping, 0.1)).map { abs($0 - 0.22) < 1e-9 } == true)
    #expect(Animator.nextChange(scene(.jumping, 2.7)) == nil)
}
