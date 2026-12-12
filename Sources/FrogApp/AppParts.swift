/// Everything the app gets from outside, so tests can replace it.
@MainActor public struct AppParts {
    public var login: LoginService
    public init(login: LoginService) { self.login = login }

    public static func live(_ options: LaunchOptions) throws -> AppParts {
        AppParts(login: SystemLoginService())
    }
}
