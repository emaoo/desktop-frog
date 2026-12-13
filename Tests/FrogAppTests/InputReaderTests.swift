import Foundation
import Testing
import FrogApp

@MainActor @Test func theSystemReaderGivesAPlainNumberOfSecondsAndNothingElse() {
    let reader = SystemInputReader()
    let a = reader.secondsSinceInput()
    #expect(a.isFinite && a >= 0)
    Thread.sleep(forTimeInterval: 0.05)
    let b = reader.secondsSinceInput()
    #expect(b.isFinite && b >= 0)
    // with no input in between, time only grows (unless the owner touched something just then)
    #expect(b >= a || b < 0.05)
}

@MainActor @Test func theLiveAppReadsInputFromTheSystemAndAnyOtherSourceIsReplaceable() throws {
    #expect(try AppParts.live(try LaunchOptions([])).input is SystemInputReader)
}
