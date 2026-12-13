import ServiceManagement

public enum LoginStatus: Equatable { case off, on, needsApproval }

/// The "open when the Mac starts" setting. The system owns it: nothing here remembers it.
@MainActor public protocol LoginService {
    var status: LoginStatus { get }
    func turnOn() throws
    func turnOff() throws
    func openSettings()
}

/// Wraps the real login item. Registering changes the owner's Login Items.
@MainActor public final class SystemLoginService: LoginService {
    public init() {}

    public var status: LoginStatus {
        switch SMAppService.mainApp.status {
        case .enabled: .on
        case .requiresApproval: .needsApproval
        default: .off          // notRegistered, notFound
        }
    }
    public func turnOn() throws { try SMAppService.mainApp.register() }
    public func turnOff() throws { try SMAppService.mainApp.unregister() }
    public func openSettings() { SMAppService.openSystemSettingsLoginItems() }
}
