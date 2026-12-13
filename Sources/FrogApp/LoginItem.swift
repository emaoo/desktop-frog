import Foundation
import ServiceManagement

/// `unavailable`: this copy of the app may not use the startup setting at all (Frog Dev).
public enum LoginStatus: Equatable { case off, on, needsApproval, unavailable }

/// The "open when the Mac starts" setting. The system owns it: nothing here remembers it.
@MainActor public protocol LoginService {
    var status: LoginStatus { get }
    func turnOn() throws
    func turnOff() throws
    func openSettings()
}

/// What macOS offers for the startup setting. Replaceable, so tests never touch the real one.
@MainActor public protocol StartupBackend {
    var status: LoginStatus { get }
    func register() throws
    func unregister() throws
    func openSettings()
}

/// The real macOS startup service. Registering changes the owner's Login Items.
@MainActor public struct SystemStartupBackend: StartupBackend {
    public init() {}
    public var status: LoginStatus {
        switch SMAppService.mainApp.status {
        case .enabled: .on
        case .requiresApproval: .needsApproval
        default: .off          // notRegistered, notFound
        }
    }
    public func register() throws { try SMAppService.mainApp.register() }
    public func unregister() throws { try SMAppService.mainApp.unregister() }
    public func openSettings() { SMAppService.openSystemSettingsLoginItems() }
}

/// Wraps the startup setting. Only the app whose bundle identifier is exactly
/// `local.desktop-frog` may use it: any other copy (Frog Dev) would register
/// itself as a second frog at login. For those the system is never called.
@MainActor public final class SystemLoginService: LoginService {
    public static let realBundleIdentifier = "local.desktop-frog"
    private let allowed: Bool
    private let backend: StartupBackend

    public init(bundleIdentifier: String? = Bundle.main.bundleIdentifier,
                backend: StartupBackend = SystemStartupBackend()) {
        allowed = bundleIdentifier == Self.realBundleIdentifier
        self.backend = backend
    }

    public var status: LoginStatus { allowed ? backend.status : .unavailable }
    public func turnOn() throws { if allowed { try backend.register() } }
    public func turnOff() throws { if allowed { try backend.unregister() } }
    public func openSettings() { if allowed { backend.openSettings() } }
}
