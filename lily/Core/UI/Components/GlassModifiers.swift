import SwiftUI

extension View {
    /// Puts the view on a glass surface in `shape`: the app's plain glass unless another is named. The underlay sits
    /// behind the glass, so the material draws exactly as the system's does over a darker ground.
    func lilyGlass(_ surface: LilyTheme.GlassSurface = LilyTheme.glass, in shape: some InsettableShape) -> some View {
        glassEffect(surface.material, in: shape)
            .glassUnderlay(surface, in: shape)
    }

    /// The dark layer under a glass surface the system draws itself (a glass button's capsule).
    func glassUnderlay(_ surface: LilyTheme.GlassSurface = LilyTheme.glass, in shape: some InsettableShape) -> some View {
        background(Color.black.opacity(surface.underlay), in: shape)
    }
}
