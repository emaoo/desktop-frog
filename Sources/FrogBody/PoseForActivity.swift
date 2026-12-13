import FrogArt
import FrogBrain

extension Pose {
    /// The picture for what the brain says the frog is doing. A nap and an away sleep look the
    /// same: only the rule for waking differs, so the picture must not change or restart between them.
    public init(_ activity: Activity) {
        switch activity {
        case .sitting: self = .sitting
        case .laptop: self = .laptop
        case .nap, .awaySleep: self = .sleeping
        case .jumping: self = .jumping
        case .dragging: self = .dangling
        }
    }
}
