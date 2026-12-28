import Foundation

/// Whether the person lets the app use the camera.
nonisolated enum CameraPermission: Equatable, Sendable {
    /// Never asked: the system's question comes first.
    case notDetermined
    /// Refused, or kept from the app by a restriction: only the system settings change it.
    case denied
    case authorized
}

/// What the camera's page shows for a permission.
nonisolated enum CameraStanding: Equatable, Sendable {
    /// The system's question is up, or about to be.
    case asking
    case camera
    /// A word about why there is no camera, and the way to the system settings.
    case refused

    init(_ permission: CameraPermission) {
        switch permission {
        case .notDetermined: self = .asking
        case .denied: self = .refused
        case .authorized: self = .camera
        }
    }
}
