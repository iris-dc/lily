import Foundation

/// The person's leave to use the camera, as the system holds it.
protocol CameraAccess {
    var permission: CameraPermission { get }
    /// Puts the system's question to someone never asked and answers what they said; anyone else's standing
    /// is answered as it is.
    func request() async -> CameraPermission
}
