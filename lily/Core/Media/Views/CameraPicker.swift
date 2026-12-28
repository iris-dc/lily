import SwiftUI
import UIKit

/// The system camera (`UIImagePickerController`), for the chat's attach menu and for a profile or coach photo;
/// `isAvailable` is false on the simulator and on a device without one, and the ways to it hide then. The usage text
/// is `INFOPLIST_KEY_NSCameraUsageDescription`. Presented, it dismisses itself after a shot or a cancel; as a pushed
/// page it is given `onCancel` and leaves the navigation to its caller. Opened only through `CameraScreen`, which
/// asks for the person's leave first: without it the system draws a black viewfinder and says nothing.
struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    /// Set by a caller that closes the camera itself: called for a cancel, and nothing is dismissed here.
    var onCancel: (() -> Void)?
    @Environment(\.dismiss) private var dismiss

    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        if let onCancel {
            return Coordinator(onPick: onPick, afterPick: {}, onCancel: onCancel)
        }
        return Coordinator(onPick: onPick, afterPick: { dismiss() }, onCancel: { dismiss() })
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let onPick: (UIImage) -> Void
        private let afterPick: () -> Void
        private let onCancel: () -> Void

        init(onPick: @escaping (UIImage) -> Void, afterPick: @escaping () -> Void, onCancel: @escaping () -> Void) {
            self.onPick = onPick
            self.afterPick = afterPick
            self.onCancel = onCancel
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            guard let image = info[.originalImage] as? UIImage else {
                onCancel()
                return
            }
            onPick(image)
            afterPick()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }
    }
}
