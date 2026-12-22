import SwiftUI

/// The camera as a page pushed on the stack it is opened from, not a cover over a sheet. A shot is handed over as
/// JPEG bytes; the caller moves on from the page, and a cancel goes back.
struct CameraPage: View {
    let onShot: (Data) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        CameraPicker(onPick: { image in
            if let data = image.jpegData(compressionQuality: AppConfig.Media.cameraShotQuality) {
                onShot(data)
            } else {
                dismiss()
            }
        }, onCancel: { dismiss() })
            .ignoresSafeArea()
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
    }
}
