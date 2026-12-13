import SwiftUI

extension EnvironmentValues {
    /// What makes a coach's share sheet; `nil` where the root did not set it (a preview), and a share control
    /// there is the system's share alone.
    @Entry var coachSharing: CoachSharing?
}

/// Hands one `CoachSharing` down for the life of the view it is on, so the environment below does not change
/// with every pass of that view's body.
private struct CoachSharingProvider: ViewModifier {
    @State private var sharing: CoachSharing

    init(dependencies: AppDependencies) {
        _sharing = State(initialValue: dependencies.coachSharing)
    }

    func body(content: Content) -> some View {
        content.environment(\.coachSharing, sharing)
    }
}

extension View {
    /// On the root: every screen under it can make a coach's share sheet.
    func coachSharing(dependencies: AppDependencies) -> some View {
        modifier(CoachSharingProvider(dependencies: dependencies))
    }
}
