import Foundation

/// The backend's device registry: where this device's APNs token goes so reminders can reach it.
protocol DeviceRepository {
    func register(_ payload: DeviceRegistrationPayload) async throws -> DeviceRegistration
    func unregister(token: String) async throws -> DeviceRemoval
    /// Takes off the caller's account every device last registered before `moment`, this one included when it
    /// was (`DELETE /api/me/devices?before=<instant>`, `204` with rows or without). The devices registered since
    /// are of sessions that began afterwards and stay.
    func unregisterAll(before moment: Date) async throws
}
