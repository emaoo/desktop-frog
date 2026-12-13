import Testing
import FrogApp
import FrogArt

@Test func normalLaunchHasNoDevelopmentOptions() throws {
    let o = try LaunchOptions([])
    #expect(o.speed == 1 && o.log == nil && o.poseSheet == nil && o.checkLog == nil && o.showPose == nil)
}
@Test func readsSpeedAndLog() throws {
    let o = try LaunchOptions(["--speed", "60", "--log", "a.log"])
    #expect(o.speed == 60 && o.log == "a.log")
}
@Test(arguments: [["--speed", "0"], ["--speed", "-1"], ["--speed", "fast"], ["--speed"], ["--what"]])
func rejectsBadOptions(_ a: [String]) { #expect(throws: (any Error).self) { try LaunchOptions(a) } }

@Test(arguments: [("sitting", Pose.sitting), ("laptop", .laptop), ("sleeping", .sleeping),
                  ("jumping", .jumping), ("dangling", .dangling)])
func showPoseTakesThePoseNames(name: String, pose: Pose) throws {
    #expect(try LaunchOptions(["--show-pose", name]).showPose == pose)
}
@Test(arguments: ["", "Sitting", "nap", "awaySleep", "sit", "jump ", "all", "--log"])
func showPoseRejectsAnyOtherName(_ name: String) {
    #expect(throws: (any Error).self) { try LaunchOptions(["--show-pose", name]) }
}
@Test func showPoseNeedsAValue() {
    #expect(throws: (any Error).self) { try LaunchOptions(["--show-pose"]) }
}

// An option's name is never taken as another option's value.
@Test(arguments: ["--speed", "--log", "--pose-sheet", "--check-log", "--show-pose"])
func anOptionNameIsNotAValue(_ option: String) {
    for other in ["--log", "--check-log", "--speed", "--what", "--"] {
        #expect(throws: (any Error).self, "\(option) \(other)") { try LaunchOptions([option, other]) }
    }
}
@Test func aValueThatMerelyStartsWithOneDashIsStillAValue() throws {
    #expect(try LaunchOptions(["--log", "-x.log"]).log == "-x.log")
    #expect(try LaunchOptions(["--log", "a--b.log"]).log == "a--b.log")
}
