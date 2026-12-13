import Testing
import FrogApp

@MainActor private final class RecordingBackend: StartupBackend {
    var calls: [String] = []
    var current: LoginStatus = .off
    var status: LoginStatus { calls.append("status"); return current }
    func register() throws { calls.append("register") }
    func unregister() throws { calls.append("unregister") }
    func openSettings() { calls.append("openSettings") }
}

@MainActor @Test(arguments: [nil, "", "local.desktop-frog.dev", "local.desktop-frog2", "Local.Desktop-Frog",
                             "local.desktop-frog ", "com.example.other"] as [String?])
func onlyTheRealAppCanUseTheStartupService(id: String?) throws {
    let backend = RecordingBackend()
    backend.current = .on
    let service = SystemLoginService(bundleIdentifier: id, backend: backend)
    #expect(service.status == .unavailable)
    try service.turnOn()
    try service.turnOff()
    service.openSettings()
    #expect(backend.calls.isEmpty, "the system was called: \(backend.calls)")
}

@MainActor @Test func theRealAppPassesEverythingToTheSystem() throws {
    let backend = RecordingBackend()
    let service = SystemLoginService(bundleIdentifier: "local.desktop-frog", backend: backend)
    for status in [LoginStatus.on, .off, .needsApproval] {
        backend.current = status
        #expect(service.status == status)
    }
    try service.turnOn(); try service.turnOff(); service.openSettings()
    #expect(backend.calls == ["status", "status", "status", "register", "unregister", "openSettings"])
}
