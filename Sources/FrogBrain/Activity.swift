/// What the frog is doing.
public enum Activity: String, Sendable { case sitting, laptop, nap, awaySleep, jumping, dragging }

/// Why the activity changed.
public enum Reason: String, Sendable { case timeUp, ownerAway, ownerReturned, clicked, jumpEnded, dragBegan, dropped, macWoke }

/// What the brain reports on a tick.
public enum BrainEvent: Equatable, Sendable {
    case changed(from: Activity, to: Activity, reason: Reason)
    case blink
    case croak
}

/// How busy the owner has been over the last couple of minutes.
public enum OwnerLevel: Sendable { case active, between, quiet }
