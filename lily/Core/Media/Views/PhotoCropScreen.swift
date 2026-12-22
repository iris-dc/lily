import SwiftUI

/// The page a picked profile photo is framed on: the picture behind the round opening, and "Use photo" under it.
/// The picture is decoded once, at a side the screen can show; what is kept is cut from the picked bytes
/// themselves, so the stored photo is as sharp as the pick allows.
struct PhotoCropScreen: View {
    let data: Data
    /// Called with the part to keep, in the picture's unit square.
    let onUse: (CGRect) -> Void
    /// Called when the bytes are no picture the device can read.
    let onUnreadable: () -> Void
    @State private var image: UIImage?
    @State private var crop = CGRect.unit

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let image {
                PhotoCropView(image: image, crop: $crop)
                    .transition(.opacity)
            }
        }
        .animation(.arrival, value: image != nil)
        .navigationTitle(AppBranding.Photos.cropTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .bottom) {
            Button(AppBranding.Photos.usePhoto) { onUse(crop) }
                .lilyProminentButton()
                .disabled(image == nil)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .padding(.bottom, DesignTokens.Spacing.md)
                .accessibilityIdentifier(AccessibilityIdentifiers.photoCropUse)
        }
        .task {
            do {
                image = try await ImageFile.load(data, maxDimension: AppConfig.Media.cropPreviewDimension)
            } catch {
                onUnreadable()
            }
        }
    }
}
