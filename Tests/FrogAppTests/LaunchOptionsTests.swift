import Testing
import FrogApp

@Test func normalLaunchHasNoDevelopmentOptions() throws {
    let o = try LaunchOptions([])
    #expect(o.speed == 1 && o.log == nil && o.poseSheet == nil && o.checkLog == nil)
}
@Test func readsSpeedAndLog() throws {
    let o = try LaunchOptions(["--speed", "60", "--log", "a.log"])
    #expect(o.speed == 60 && o.log == "a.log")
}
@Test(arguments: [["--speed", "0"], ["--speed", "-1"], ["--speed", "fast"], ["--speed"], ["--what"]])
func rejectsBadOptions(_ a: [String]) { #expect(throws: (any Error).self) { try LaunchOptions(a) } }
