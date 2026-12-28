import AVFoundation
import Foundation

/// `CameraAccess` over AVFoundation's authorization for video capture.
final class SystemCameraAccess: CameraAccess {
    private let logger: any Logging

    init(logger: any Logging) {
        self.logger = logger
    }

    var permission: CameraPermission { Self.permission(for: AVCaptureDevice.authorizationStatus(for: .video)) }

    func request() async -> CameraPermission {
        guard permission == .notDetermined else { return permission }
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        logger.info(.ui, "Camera access asked: \(granted ? "allowed" : "refused")")
        return granted ? .authorized : .denied
    }

    /// A restriction (Screen Time, a profile) reads as a refusal: either way only the system settings change it.
    nonisolated static func permission(for status: AVAuthorizationStatus) -> CameraPermission {
        switch status {
        case .authorized: .authorized
        case .notDetermined: .notDetermined
        case .denied, .restricted: .denied
        @unknown default: .denied
        }
    }
}
