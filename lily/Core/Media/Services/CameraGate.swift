import Foundation
import Observation

/// What the camera's page shows, from the person's leave to use the camera: the camera for someone who allows
/// it, the system's question for someone never asked, and a word with the way to the settings for someone who
/// refused. Without a `CameraAccess` (a preview) the camera opens as the system has it.
@Observable
final class CameraGate {
    private(set) var standing: CameraStanding
    private let access: (any CameraAccess)?

    init(access: (any CameraAccess)?) {
        self.access = access
        standing = access.map { CameraStanding($0.permission) } ?? .camera
    }

    /// Puts the system's question to someone never asked; what they answer is where the page stands.
    func ask() async {
        guard standing == .asking, let access else { return }
        standing = CameraStanding(await access.request())
    }
}
