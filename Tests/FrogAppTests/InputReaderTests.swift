import Foundation
import Testing
import FrogApp

@MainActor @Test func theSystemReaderGivesAPlainNumberOfSecondsAndNothingElse() {
    let reader = SystemInputReader()
    let before = ProcessInfo.processInfo.systemUptime
    let a = reader.secondsSinceInput()
    #expect(a.isFinite && a >= 0)
    Thread.sleep(forTimeInterval: 0.05)
    let b = reader.secondsSinceInput()
    let elapsed = ProcessInfo.processInfo.systemUptime - before
    #expect(b.isFinite && b >= 0)
    // However the owner moves in between, the reading cannot have grown by more than the time that passed:
    // a key at any moment can only make it smaller.
    #expect(b <= a + elapsed + 0.01, "\(a) then \(b) after \(elapsed) s")
}

@MainActor @Test func theLiveAppReadsInputFromTheSystemAndAnyOtherSourceIsReplaceable() throws {
    #expect(try AppParts.live(try LaunchOptions([])).input is SystemInputReader)
}
