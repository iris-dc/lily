/// What each cell of the ember mesh paints. `LilyTheme` maps roles to asset colors,
/// so this stays free of `@MainActor` asset symbols and can be unit tested.
nonisolated enum AuroraRole: Equatable {
    /// Plain surface color; the mesh fades into the screen background here.
    case surface
    /// The maroon mass, at one of three densities.
    case mass(MassDensity)
    /// The hot core whose opacity breathes.
    case core

    enum MassDensity {
        case full, dense, mid, thin
    }
}

/// Where the mesh's light sits: the landing's two masses joined across the screen, or one glow from the top that
/// content stands under.
nonisolated enum AuroraLayout {
    case landing
    case content
}

/// Row-major role layout for the 4x4 mesh: two maroon masses, upper-left behind the headline and lower-right
/// behind the button, joined by a thin diagonal with a darker valley on either side so the screen keeps its depth.
/// The core sits on the top edge so its bloom lights the headline from above instead of swallowing the red last
/// line; the top-right and bottom-left corners stay surface, so the red is the only light on the screen.
nonisolated enum AuroraPalette {
    static let roles: [AuroraRole] = [
        .mass(.dense), .core, .mass(.mid), .surface,
        .mass(.dense), .mass(.dense), .mass(.thin), .surface,
        .surface, .mass(.thin), .mass(.mid), .mass(.dense),
        .surface, .surface, .mass(.dense), .mass(.dense),
    ]

    /// Row-major role layout behind content: one maroon glow from the top, hottest left of the middle and gone by
    /// the screen's middle, so the lower half is plain surface and nothing glows behind the bars at the bottom.
    static let contentRoles: [AuroraRole] = [
        .mass(.full), .core, .mass(.full), .mass(.dense),
        .mass(.mid), .mass(.mid), .mass(.thin), .surface,
        .surface, .surface, .surface, .surface,
        .surface, .surface, .surface, .surface,
    ]

    static func roles(for layout: AuroraLayout) -> [AuroraRole] {
        switch layout {
        case .landing: roles
        case .content: contentRoles
        }
    }

    /// Opacity of a mass cell before the ripple scales it.
    static func massOpacity(_ density: AuroraRole.MassDensity) -> Double {
        switch density {
        case .full: DesignTokens.Aurora.massFull
        case .dense: DesignTokens.Aurora.massDense
        case .mid: DesignTokens.Aurora.massMid
        case .thin: DesignTokens.Aurora.massThin
        }
    }
}
