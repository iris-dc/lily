import SwiftUI

extension EnvironmentValues {
    /// Whether what is drawn stands on a glass surface already (a dropdown panel). The system draws no glass on
    /// glass worth the name, faint and late, so a surface that would be glass draws a fill and a rim of its own.
    @Entry var standsOnGlass = false
}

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
