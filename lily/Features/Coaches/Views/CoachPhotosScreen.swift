import SwiftUI

/// The page a coach manages their photos on, pushed from their profile editor: ten places, the photos in the
/// order the coach's page shows them, the first as the cover. The bar says how many places are taken.
struct CoachPhotosScreen: View {
    let model: CoachPhotosModel
    /// Pushes the library or the camera on the Coaches stack.
    let open: (CoachPhotoStep) -> Void

    private typealias Copy = AppBranding.Photos

    var body: some View {
        ContentScreen {
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.lg) {
                    CoachPhotoGrid(model: model, onAdd: add)
                    // Nothing to reorder with one photo or none: the hint comes with the second.
                    if model.stored.count > 1 {
                        Text(Copy.reorderHint)
                            .font(LilyTheme.Fonts.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(DesignTokens.Layout.screenMargin)
                .readableColumn()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotosPage)
        .navigationTitle(Copy.coachTitle)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Text(Copy.count(model.count, of: model.limit))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotosCount)
            }
            .sharedBackgroundVisibility(.hidden)
        }
    }

    /// The library page, or in a run without system pickers the stand-in picture at once.
    private func add(_ source: PhotoSource) {
        switch source {
        case .camera:
            open(.camera)
        case .library:
            if let standIn = model.standInPick {
                Task { await model.add([standIn]) }
            } else {
                open(.library)
            }
        }
    }
}
