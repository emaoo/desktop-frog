import AppKit
import Testing
import FrogApp

@MainActor private func makeMenu(_ login: FakeLogin, hidden: Bool = false) -> FrogMenu {
    FrogMenu(login: login, isHidden: { hidden }, toggleHidden: {}, quit: {})
}
@MainActor private func titles(_ m: FrogMenu) -> [String] {
    m.menu.items.filter { !$0.isSeparatorItem }.map(\.title)
}

/// Runs a menu item's action the way a click would. (`performActionForItem` does
/// nothing when the shared application has not been started yet in the test run.)
@MainActor private func choose(_ m: FrogMenu, _ index: Int) {
    let item = m.menu.items[index]
    _ = item.target?.perform(item.action!, with: item)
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
    m.menuWillOpen(m.menu)
    #expect(m.menu.items[1].state == .off)
}
