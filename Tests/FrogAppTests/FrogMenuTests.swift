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
