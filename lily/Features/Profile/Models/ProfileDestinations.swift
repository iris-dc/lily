import Foundation

/// The profile root's own pushes, as values on its `NavigationPath`: a value link (an Activity row's event or
/// tournament) never resolves inside a screen pushed through `isPresented`, so every page that may hold one is
/// pushed by value, like the tab stacks. Settings' own pages hold none and are pushed by flag.
nonisolated struct SettingsDestination: Hashable {}

/// The Activity screen behind the profile root's history row.
nonisolated struct ActivityDestination: Hashable {}

/// An editor of the caller's own profile, pushed from its card on the profile root.
nonisolated enum ProfileEditor: Hashable, Sendable {
    case name, about, interests
}

/// The pages of the caller's photo: its own page, and the library, the camera and the framing page it opens.
nonisolated enum ProfilePhotoStep: Hashable, Sendable {
    case page, library, camera, crop
}

/// The sign-in options a guest's profile pushes.
nonisolated struct SignInDestination: Hashable {}
