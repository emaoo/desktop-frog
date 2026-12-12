import FrogApp

@MainActor final class FakeLogin: LoginService {
    var status: LoginStatus
    var failOnTurnOn = false
    var turnedOn = 0, turnedOff = 0, settingsOpened = 0
    var turnOnAttempts = 0
    struct Refused: Error {}
    init(_ status: LoginStatus = .off) { self.status = status }
    func turnOn() throws {
        turnOnAttempts += 1
        if failOnTurnOn { throw Refused() }
        turnedOn += 1; status = .on
    }
    func turnOff() throws { turnedOff += 1; status = .off }
    func openSettings() { settingsOpened += 1 }
}

extension AppParts {
    /// Updated with each new field of AppParts.
    @MainActor static func fake(login: LoginService = FakeLogin()) -> AppParts {
        AppParts(login: login)
    }
}
