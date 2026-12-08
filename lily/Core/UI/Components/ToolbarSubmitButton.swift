import SwiftUI

/// A draft's submit in a navigation bar (Add, Save) as the app's toolbar text action: the bar draws the capsule and
/// the label takes the ink. A prominent button there is redrawn by the bar in the accent with a dark label, unlike
/// every other prominent button of the app.
struct ToolbarSubmitButton: View {
    let title: String
    let isEnabled: Bool
    let action: () async -> Void

    var body: some View {
        Button(title) {
            Task { await action() }
        }
        .lilyToolbarTextButton()
        .disabled(!isEnabled)
    }
}
