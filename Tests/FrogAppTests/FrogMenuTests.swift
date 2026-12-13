import AppKit
import Testing
import FrogApp

@MainActor private final class Clicks { var hide = 0, quit = 0 }

@MainActor private func makeMenu(_ login: FakeLogin, hidden: Bool = false, clicks: Clicks = Clicks()) -> FrogMenu {
    FrogMenu(login: login, isHidden: { hidden }, toggleHidden: { clicks.hide += 1 }, quit: { clicks.quit += 1 })
}
@MainActor private func titles(_ m: FrogMenu) -> [String] {
    m.menu.items.filter { !$0.isSeparatorItem }.map(\.title)
}

/// Chooses a menu item through AppKit, as a click would. performActionForItem
/// does nothing until the shared application exists, so create it first.
@MainActor private func choose(_ m: FrogMenu, _ index: Int) {
    _ = NSApplication.shared
    m.menu.performActionForItem(at: index)
}

@MainActor @Test func menuHasThreeItemsInOrder() {
    let m = makeMenu(FakeLogin())
    m.menuWillOpen(m.menu)
    #expect(titles(m) == ["Hide Frog", "Open When Mac Starts", "Quit Frog"])
}

@MainActor @Test func hideBecomesShow() {
    let m = makeMenu(FakeLogin(), hidden: true)
    m.menuWillOpen(m.menu)
    #expect(titles(m).first == "Show Frog")
}

@MainActor @Test func checkmarkFollowsTheRealSetting() {
    let login = FakeLogin(.on)
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    #expect(m.menu.items[1].state == .on)
    login.status = .off          // the owner turned it off in System Settings
    m.menuWillOpen(m.menu)
    #expect(m.menu.items[1].state == .off)
}

@MainActor @Test func needsApprovalOpensSettings() {
    let login = FakeLogin(.needsApproval)
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts (Allow in System Settings…)")
    choose(m, 1)
    #expect(login.settingsOpened == 1 && login.turnedOn == 0 && login.turnedOff == 0)
}

@MainActor @Test func failureLeavesItOff() {
    let login = FakeLogin(.off)
    login.failOnTurnOn = true
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    #expect(login.turnOnAttempts == 1)
    m.menuWillOpen(m.menu)
    #expect(m.menu.items[1].state == .off)
}

@MainActor @Test func choosingTurnsTheSettingOnThenOff() {
    let login = FakeLogin(.off)
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    #expect(login.turnedOn == 1 && login.turnedOff == 0)
    m.menuWillOpen(m.menu)
    #expect(m.menu.items[1].state == .on)
    choose(m, 1)
    #expect(login.turnedOn == 1 && login.turnedOff == 1)
    m.menuWillOpen(m.menu)
    #expect(m.menu.items[1].state == .off)
}

@MainActor @Test func realAppItemsStayEnabledWithNoChangeToTheirTitles() {
    for (status, title, state) in [(LoginStatus.on, "Open When Mac Starts", NSControl.StateValue.on),
                                   (.off, "Open When Mac Starts", .off),
                                   (.needsApproval, "Open When Mac Starts (Allow in System Settings…)", .off)] {
        let m = makeMenu(FakeLogin(status))
        m.menuWillOpen(m.menu)
        #expect(m.menu.items[1].isEnabled && m.menu.items[1].title == title && m.menu.items[1].state == state)
    }
}

@MainActor @Test func notAvailableInTheDevelopmentCopy() {
    let login = FakeLogin(.unavailable)
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    let item = m.menu.items[1]
    #expect(item.title == "Open When Mac Starts (Not in Frog Dev)")
    #expect(!item.isEnabled)
    #expect(item.state == .off)
    choose(m, 1)                // AppKit does not run a greyed item...
    // ...and if something sent the action anyway, nothing would happen
    let item1 = m.menu.items[1]
    _ = item1.target?.perform(item1.action, with: item1)
    #expect(login.turnedOn == 0 && login.turnedOff == 0 && login.settingsOpened == 0 && login.turnOnAttempts == 0)
    #expect(m.menu.items[0].isEnabled && m.menu.items[3].isEnabled)     // Hide and Quit still work
    // and it comes back to life if the status ever becomes real, with no stale grey
    login.status = .off
    m.menuWillOpen(m.menu)
    #expect(m.menu.items[1].isEnabled && m.menu.items[1].title == "Open When Mac Starts")
}

@MainActor @Test func hideAndQuitItemsCallTheirOwnClosures() {
    let clicks = Clicks()
    let m = makeMenu(FakeLogin(), clicks: clicks)
    m.menuWillOpen(m.menu)
    choose(m, 0)
    #expect(clicks.hide == 1 && clicks.quit == 0)
    choose(m, 3)
    #expect(clicks.hide == 1 && clicks.quit == 1)
}

@MainActor @Test func iconCoversExactlyTheArtRows() {
    // Art is 20 columns by 14 rows, centred in a square: 3 empty rows above and below at 1x.
    let expected = [1: 3...14, 2: 5...30]
    for rep in FrogMenu.makeIcon().representations.compactMap({ $0 as? NSBitmapImageRep }) {
        let scale = rep.pixelsWide / 18
        var rows = Set<Int>()
        for y in 0..<rep.pixelsHigh { for x in 0..<rep.pixelsWide
            where (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0 { rows.insert(y) } }
        #expect(rows.min() == expected[scale]?.lowerBound && rows.max() == expected[scale]?.upperBound,
                "scale \(scale): rows \(rows.min() ?? -1)...\(rows.max() ?? -1)")
    }
}

// MARK: When macOS refuses a startup change (T3-M4)

private let refusedTitle = "Open When Mac Starts (Couldn't Change, Try Again)"

@MainActor @Test func aRefusedTurnOnSaysSoWhenTheMenuNextOpensAndTheCheckmarkStaysOff() {
    let login = FakeLogin(.off)
    login.failOnTurnOn = true
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts")             // nothing refused yet
    choose(m, 1)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == refusedTitle, "titles: \(titles(m))")
    #expect(m.menu.items[1].state == .off && m.menu.items[1].isEnabled)
}

@MainActor @Test func aRefusedTurnOffSaysSoAndTheCheckmarkStaysOn() {
    let login = FakeLogin(.on)
    login.failOnTurnOff = true
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    #expect(login.turnOffAttempts == 1)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == refusedTitle, "titles: \(titles(m))")
    #expect(m.menu.items[1].state == .on && m.menu.items[1].isEnabled)
}

@MainActor @Test func theNoteStaysThroughSeveralOpensAndChoosingItTriesAgain() {
    let login = FakeLogin(.off)
    login.failOnTurnOn = true
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    for _ in 0..<3 { m.menuWillOpen(m.menu); #expect(titles(m)[1] == refusedTitle) }
    choose(m, 1)                                                 // refused again: still the note
    #expect(login.turnOnAttempts == 2)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == refusedTitle && m.menu.items[1].state == .off)
    login.failOnTurnOn = false
    choose(m, 1)                                                 // and now it works
    #expect(login.turnOnAttempts == 3 && login.turnedOn == 1)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts" && m.menu.items[1].state == .on, "titles: \(titles(m))")
}

@MainActor @Test func theNoteGoesAwayOnceTheOtherWayIsChosenAndSucceeds() {
    let login = FakeLogin(.off)
    login.failOnTurnOn = true
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    login.status = .on                  // the owner turned it on in System Settings
    login.failOnTurnOff = false
    choose(m, 1)                        // the menu now offers to turn it off, and that works
    #expect(login.turnedOff == 1)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts" && m.menu.items[1].state == .off, "titles: \(titles(m))")
}

@MainActor @Test(arguments: [true, false])
func theNoteGoesAwayWhenTheRealSettingChangedSinceTheRefusal(startsOn: Bool) {
    let start: LoginStatus = startsOn ? .on : .off, then: LoginStatus = startsOn ? .off : .on
    let login = FakeLogin(start)
    login.failOnTurnOn = true; login.failOnTurnOff = true
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == refusedTitle)
    login.status = then                 // the owner did it in System Settings
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts", "titles: \(titles(m))")
    #expect(m.menu.items[1].state == (then == .on ? .on : .off))
    login.status = start                // and if it changes back later, the old refusal is not brought back
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts", "titles: \(titles(m))")
}

@MainActor @Test func approvalAndUnavailableKeepTheirOwnTitlesAfterARefusal() {
    let login = FakeLogin(.off)
    login.failOnTurnOn = true
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    login.status = .needsApproval
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts (Allow in System Settings…)", "titles: \(titles(m))")
    choose(m, 1)
    #expect(login.settingsOpened == 1)
    login.status = .unavailable
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts (Not in Frog Dev)" && !m.menu.items[1].isEnabled, "titles: \(titles(m))")
}

@MainActor @Test func aRefusalChangesNothingElseInTheMenu() {
    let login = FakeLogin(.on)
    login.failOnTurnOff = true
    let clicks = Clicks()
    let m = makeMenu(login, clicks: clicks)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    m.menuWillOpen(m.menu)
    #expect(titles(m) == ["Hide Frog", refusedTitle, "Quit Frog"], "titles: \(titles(m))")
    #expect(m.menu.items.count == 4 && m.menu.items[0].isEnabled && m.menu.items[3].isEnabled)
    #expect(clicks.hide == 0 && clicks.quit == 0 && login.settingsOpened == 0)
}

@MainActor @Test func theNoteIsAskedOfTheSystemNotRememberedAsTheSetting() {
    // Only that a change was refused is kept; what the setting is comes from the system at every open.
    let login = FakeLogin(.off)
    login.failOnTurnOn = true
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    let before = login.statusReads
    m.menuWillOpen(m.menu)
    #expect(login.statusReads > before)
}

@MainActor @Test(arguments: [true, false])
func aRefusalThatLeavesTheSystemSayingApprovalOrUnavailableKeepsThatTitleNotTheNote(approval: Bool) {
    // the system refuses, and what it now says is itself a status with its own title
    let login = FakeLogin(.off)
    login.failOnTurnOn = true
    login.statusAfterRefusal = approval ? .needsApproval : .unavailable
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    m.menuWillOpen(m.menu)
    let want = approval ? "Open When Mac Starts (Allow in System Settings…)" : "Open When Mac Starts (Not in Frog Dev)"
    #expect(titles(m)[1] == want, "titles: \(titles(m))")
    #expect(m.menu.items[1].isEnabled == approval)
}

// MARK: Fix round 1 (IG-I4): a refusal when the setting changed anyway

@MainActor @Test(arguments: [true, false])
func aRefusalAfterWhichTheSettingIsWhatWasAskedForSaysNothing(turnOn: Bool) {
    // macOS says it refused, but the system now shows the setting the owner chose: nothing failed
    let login = FakeLogin(turnOn ? .off : .on)
    login.failOnTurnOn = true; login.failOnTurnOff = true
    login.statusAfterRefusal = turnOn ? .on : .off
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts", "titles: \(titles(m))")
    #expect(m.menu.items[1].state == (turnOn ? .on : .off))
}

@MainActor @Test func aRefusalThatLeavesTheSettingAsItWasStillSaysSoEvenIfItIsAskedAgainAndWorks() {
    let login = FakeLogin(.off)
    login.failOnTurnOn = true
    login.statusAfterRefusal = .off
    let m = makeMenu(login)
    m.menuWillOpen(m.menu)
    choose(m, 1)
    m.menuWillOpen(m.menu)
    #expect(titles(m)[1] == "Open When Mac Starts (Couldn't Change, Try Again)")
}
