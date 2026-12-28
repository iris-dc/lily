import Foundation

#if DEBUG
/// Keeps registrations in memory, refusing guests like the backend does.
final class MockDeviceRepository: DeviceRepository {
    private(set) var registrations: [DeviceRegistrationPayload] = []
    /// When each token was last registered, by the token in lower case: a sweep reaches the ones from before it.
    private var registeredAt: [String: Date] = [:]
    private let identity: any IdentityProvider
    private let logger: any Logging
    private let now: () -> Date

    init(identity: any IdentityProvider, logger: any Logging, now: @escaping () -> Date = { .now }) {
        self.identity = identity
        self.logger = logger
        self.now = now
    }

    func register(_ payload: DeviceRegistrationPayload) async throws -> DeviceRegistration {
        guard identity.currentUserID != nil else { throw AppError.sessionExpired }
        let (token, moment) = (payload.token.lowercased(), now())
        registrations.append(payload)
        registeredAt[token] = moment
        logger.info(.push, "Mock device registered (\(payload.environment.rawValue))")
        return DeviceRegistration(token: token, environment: payload.environment, registeredAt: moment)
    }

    func unregister(token: String) async throws -> DeviceRemoval {
        guard identity.currentUserID != nil else { throw AppError.sessionExpired }
        let before = registrations.count
        registrations.removeAll { $0.token.lowercased() == token.lowercased() }
        registeredAt[token.lowercased()] = nil
        logger.info(.push, "Mock device unregistered")
        return DeviceRemoval(token: token.lowercased(), removed: registrations.count < before)
    }

    /// Like the backend: the devices last registered before `moment` go, the ones registered since stay.
    func unregisterAll(before moment: Date) async throws {
        guard identity.currentUserID != nil else { throw AppError.sessionExpired }
        let swept = Set(registeredAt.filter { $0.value < moment }.keys)
        registrations.removeAll { swept.contains($0.token.lowercased()) }
        registeredAt = registeredAt.filter { !swept.contains($0.key) }
        logger.info(.push, "Mock devices registered before the sign-out everywhere unregistered (\(swept.count))")
    }
}
#endif
