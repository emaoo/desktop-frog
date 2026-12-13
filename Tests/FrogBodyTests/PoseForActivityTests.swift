import Testing
import FrogArt
import FrogBody
import FrogBrain

@Test func everyActivityHasItsPose() {
    #expect(Pose(.sitting) == .sitting)
    #expect(Pose(.laptop) == .laptop)
    #expect(Pose(.jumping) == .jumping)
    #expect(Pose(.dragging) == .dangling)
}

@Test func bothSleepsLookTheSame() {
    #expect(Pose(.nap) == .sleeping)
    #expect(Pose(.awaySleep) == .sleeping)
}

@Test func jumpLengthsAgree() {
    // The animation and the behavior each know how long a jump is; they must not drift apart.
    #expect(Animator.jumpLength == Timings.standard.jumpLength)
}
