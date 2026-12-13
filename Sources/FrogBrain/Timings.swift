/// Every number that shapes the frog's behavior lives here, so it is easy to adjust.
public struct Timings: Sendable, Equatable {
    public static let standard = Timings()

    public var activityLength = 300.0...600.0, croakGap = 300.0...600.0
    public var awayAfter = 300.0, activityWindow = 120.0, activeShare = 0.5, jumpLength = 3.2
    public var sittingBlinkGap = 4.0...7.0, laptopBlinkGap = 7.0...12.0
    /// Real seconds the app's once-a-second check may run late.
    public var checkAllowance = 2.0

    public init() {}

    /// How likely the routine is to pick `a` for an owner at level `l`. Only the
    /// three routine activities are ever picked, so the others weigh nothing.
    public func weight(_ a: Activity, _ l: OwnerLevel) -> Double {
        switch (l, a) {
        case (.active, .sitting): 2
        case (.active, .laptop): 4
        case (.active, .nap): 1
        case (.between, .sitting), (.between, .laptop), (.between, .nap): 1
        case (.quiet, .sitting): 2
        case (.quiet, .laptop): 1
        case (.quiet, .nap): 4
        default: 0
        }
    }

    /// The gap between blinks while doing `a`, or nil if it doesn't blink.
    public func blinkGap(for a: Activity) -> ClosedRange<Double>? {
        switch a {
        case .sitting: sittingBlinkGap
        case .laptop: laptopBlinkGap
        default: nil
        }
    }

    /// For testing: shrinks the long waits by `factor`. Blinks and jumps keep their real speed.
    public func spedUp(by factor: Double) -> Timings {
        var t = self
        t.activityLength = activityLength.lowerBound / factor...activityLength.upperBound / factor
        t.croakGap = croakGap.lowerBound / factor...croakGap.upperBound / factor
        t.awayAfter = awayAfter / factor
        t.activityWindow = activityWindow / factor
        return t
    }
}
