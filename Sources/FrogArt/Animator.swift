import Foundation

public enum Pose: CaseIterable, Sendable { case sitting, laptop, sleeping, jumping, dangling }

public struct Scene: Equatable, Sendable {
    public var pose: Pose
    public var elapsed: TimeInterval                    // since the pose began
    public var sinceBlink, sinceCroak: TimeInterval?    // nil when not happening
    public var maxLift: Int                             // art pixels, 0...15
    public var still: Bool                              // Reduce Motion
    public init(pose: Pose, elapsed: TimeInterval, sinceBlink: TimeInterval? = nil,
                sinceCroak: TimeInterval? = nil, maxLift: Int = 15, still: Bool = false) {
        self.pose = pose; self.elapsed = elapsed
        self.sinceBlink = sinceBlink; self.sinceCroak = sinceCroak
        self.maxLift = maxLift; self.still = still
    }
}

/// Turns a pose and a time into a picture, and says when the picture next
/// changes. All animation timing lives here. Positions are in cells (half an
/// art pixel); the reference's art-pixel numbers are doubled.
public enum Animator {
    public static let blinkLength = 0.18, croakLength = 1.26, jumpLength = 3.2, airborneRedraw = 1.0 / 30

    /// A time this close to a change counts as having reached it, so tiny
    /// arithmetic errors can't add an extra redraw or make one late.
    private static let tolerance = 1e-6

    // MARK: Timing

    private static let croakPhases = [0.47, 0.68, croakLength]   // on, off, on, then over
    private static let handsSwap = 0.25                          // typing hands, every 0.25 s
    private static let breathSwap = 1.7                          // sleeping body, every 1.7 s
    private static let legsSwap = 0.45                           // dangling legs, every 0.45 s
    private static let zCycle = 4.5
    private static let zChanges = [0.54, 1.44, 2.34, 3.96]       // z 1, 2, 3 appear; all vanish

    // Jump, seconds from the start.
    private static let crouchStart = 0.32, takeoff = 0.576, peak = 1.216, landing = 1.792
    private static let landed = 1.984
    private static let heartAppears = 0.77, heartInPlace = 1.09, heartGone = 2.56
    private static let jumpChanges = [crouchStart, takeoff, landing, landed, heartGone]

    // MARK: Frames

    public static func frame(_ s: Scene) -> Frame {
        switch s.pose {
        case .sitting: Frame(layers: sitting(s, laptop: false))
        case .laptop: Frame(layers: sitting(s, laptop: true))
        case .sleeping: Frame(layers: sleeping(s))
        case .jumping: Frame(layers: jumping(s))
        case .dangling: Frame(layers: dangling(s))
        }
    }

    /// The window the pose needs: it covers every frame, including blinks,
    /// croaks, and the whole path of a jump.
    public static func bounds(_ pose: Pose, maxLift: Int) -> CellRect {
        let moments: [Scene]
        switch pose {
        case .sitting, .laptop:
            moments = [(nil, nil), (0.0, nil), (nil, 0.0), (0.0, 0.0)].flatMap { blink, croak in
                [0.0, handsSwap].map { Scene(pose: pose, elapsed: $0, sinceBlink: blink, sinceCroak: croak) }
            }
        case .sleeping:
            moments = [0, breathSwap, 3.0].map { Scene(pose: pose, elapsed: $0) }
        case .dangling:
            moments = [0, legsSwap].map { Scene(pose: pose, elapsed: $0) }
        case .jumping:
            moments = [0, crouchStart, takeoff, heartAppears, peak, 1.5, landing, landed].map {
                Scene(pose: pose, elapsed: $0, maxLift: maxLift)
            }
        }
        return moments.map { frame($0).bounds }.dropFirst().reduce(frame(moments[0]).bounds) { $0.union($1) }
    }

    /// Seconds until the next redraw is due, or nil if nothing will change by
    /// itself. While airborne the path is worked out continuously, so it is
    /// redrawn on a fixed beat instead.
    public static func nextChange(_ s: Scene) -> TimeInterval? {
        if s.still { return nil }
        var due: [TimeInterval] = []
        switch s.pose {
        case .sitting, .laptop:
            if let b = s.sinceBlink, let n = nextOneShot(b, [blinkLength]) { due.append(n) }
            if let c = s.sinceCroak, let n = nextOneShot(c, croakPhases) { due.append(n) }
            if s.pose == .laptop { due.append(nextRepeat(s.elapsed, every: handsSwap)) }
        case .sleeping:
            due.append(nextRepeat(s.elapsed, every: breathSwap))
            due.append(nextInCycle(s.elapsed, every: zCycle, at: zChanges))
        case .dangling:
            due.append(nextRepeat(s.elapsed, every: legsSwap))
        case .jumping:
            let t = s.elapsed + tolerance
            if t >= takeoff && t < landing { return min(airborneRedraw, landing - s.elapsed) }
            if let next = jumpChanges.first(where: { $0 > t }) { due.append(next - s.elapsed) }
        }
        return due.min()
    }

    // MARK: Pieces

    private static func eyes(_ rows: [String], bottom: Int) -> [Layer] {
        [Layer(rows: rows, x: 4, bottom: bottom), Layer(rows: rows, x: 18, bottom: bottom)]
    }

    private static func sitting(_ s: Scene, laptop: Bool) -> [Layer] {
        var layers = [Layer(rows: Sprites.idle, x: 0, bottom: 0)]
        if !s.still {
            if let b = s.sinceBlink, b + tolerance >= 0, b + tolerance < blinkLength {
                layers += eyes(Sprites.shutEye, bottom: 20)
            }
            if let c = s.sinceCroak, throatIsPuffed(c) {
                layers.append(Layer(rows: Sprites.puff, x: -2, bottom: 6))
            }
        }
        if laptop {
            layers.append(Layer(rows: Sprites.laptop, x: -24, bottom: 0))
            let second = !s.still && secondHalf(s.elapsed, every: handsSwap)
            layers.append(Layer(rows: Sprites.hands, x: -4, bottom: second ? 4 : 2))
        }
        return layers
    }

    private static func throatIsPuffed(_ since: TimeInterval) -> Bool {
        let t = since + tolerance
        return (t >= 0 && t < croakPhases[0]) || (t >= croakPhases[1] && t < croakPhases[2])
    }

    private static func sleeping(_ s: Scene) -> [Layer] {
        let lower = Array(Sprites.sleep.suffix(3)), upper = Array(Sprites.sleep.prefix(7))
        let breathedIn = !s.still && secondHalf(s.elapsed, every: breathSwap)
        var layers = [Layer(rows: lower, x: 0, bottom: 0),
                      Layer(rows: upper, x: 0, bottom: breathedIn ? 4 : 6)]
        // Half-size z's, at half art pixels: (19, 9), (21.5, 12), (20.5, 15.5).
        let places = [(38, 18), (43, 24), (41, 31)]
        let count = s.still ? 3 : zCount(s.elapsed)
        for (x, bottom) in places.prefix(count) {
            layers.append(Layer(rows: Sprites.z, x: x, bottom: bottom, pixel: 1))
        }
        return layers
    }

    private static func zCount(_ elapsed: TimeInterval) -> Int {
        let local = position(elapsed, every: zCycle).local
        if local < zChanges[0] { return 0 }
        if local < zChanges[1] { return 1 }
        if local < zChanges[2] { return 2 }
        return local < zChanges[3] ? 3 : 0
    }

    private static func dangling(_ s: Scene) -> [Layer] {
        let second = !s.still && secondHalf(s.elapsed, every: legsSwap)
        return [Layer(rows: Sprites.hang, x: 0, bottom: 8),
                Layer(rows: second ? Sprites.legsB : Sprites.legsA, x: 0, bottom: 0)]
            + eyes(Sprites.wideEye, bottom: 24)
    }

    private static func jumping(_ s: Scene) -> [Layer] {
        let happy = [Layer(rows: Sprites.idle, x: 0, bottom: 0)] + eyes(Sprites.happyEye, bottom: 20)
        if s.still { return happy + [heart(bottom: 34)] }

        let t = s.elapsed + tolerance
        var layers: [Layer]
        if t < crouchStart || t >= landed { layers = happy }
        else if t < takeoff || t >= landing { layers = [Layer(rows: Sprites.squash, x: 0, bottom: 0)] }
        else {
            let lift = liftInCells(s.elapsed, maxLift: s.maxLift)
            layers = [Layer(rows: Sprites.hang, x: 0, bottom: 8 + lift),
                      Layer(rows: Sprites.legsA, x: 0, bottom: lift)]
                + eyes(Sprites.happyEye, bottom: 26 + lift)
        }
        if t >= heartAppears && t < heartGone {
            // rises evenly from 3 art pixels (6 cells) low
            let progress = min(1, max(0, (s.elapsed - heartAppears) / (heartInPlace - heartAppears)))
            layers.append(heart(bottom: 34 - Int((6 * (1 - progress)).rounded())))
        }
        return layers
    }

    private static func heart(bottom: Int) -> Layer { Layer(rows: Sprites.heart, x: 40, bottom: bottom) }

    /// Height of the body above the ground, in cells. Rises like
    /// `1 - (1 - t)²` and falls like `1 - t²`, so it hangs at the top.
    private static func liftInCells(_ elapsed: TimeInterval, maxLift: Int) -> Int {
        let h = Double(min(15, max(0, maxLift)))
        if elapsed < peak {
            let t = max(0, (elapsed - takeoff) / (peak - takeoff))
            return Int((2 * h * (1 - (1 - t) * (1 - t))).rounded())
        }
        let t = min(1, (elapsed - peak) / (landing - peak))
        return Int((2 * h * (1 - t * t)).rounded())
    }

    // MARK: Repeating timelines

    /// Where `elapsed` is in a repeating cycle. The tolerance is added before
    /// anything is compared, so every change in the app agrees on which side
    /// of a boundary a time is, however many cycles have gone by.
    private static func position(_ elapsed: TimeInterval, every period: TimeInterval) -> (cycle: Double, local: Double) {
        let t = max(0, elapsed) + tolerance
        let cycle = (t / period).rounded(.down)
        return (cycle, t - cycle * period)
    }

    /// For a picture that swaps every `interval`: false for the 1st, 3rd, ... interval.
    private static func secondHalf(_ elapsed: TimeInterval, every interval: TimeInterval) -> Bool {
        position(elapsed, every: interval).cycle.truncatingRemainder(dividingBy: 2) == 1
    }

    /// Seconds until a picture that swaps every `interval` swaps again.
    private static func nextRepeat(_ elapsed: TimeInterval, every interval: TimeInterval) -> TimeInterval {
        (position(elapsed, every: interval).cycle + 1) * interval - max(0, elapsed)
    }

    /// Seconds until the next of `changes`, which are offsets within a cycle of `period`.
    private static func nextInCycle(_ elapsed: TimeInterval, every period: TimeInterval,
                                    at changes: [TimeInterval]) -> TimeInterval {
        let (cycle, local) = position(elapsed, every: period)
        if let next = changes.first(where: { $0 > local }) { return cycle * period + next - max(0, elapsed) }
        return (cycle + 1) * period + changes[0] - max(0, elapsed)
    }

    /// Seconds until the next of `phases` that has not been reached yet, for a
    /// thing that began `since` seconds ago and happens once.
    private static func nextOneShot(_ since: TimeInterval, _ phases: [TimeInterval]) -> TimeInterval? {
        let t = since + tolerance
        return phases.first(where: { $0 > t }).map { $0 - since }
    }
}
