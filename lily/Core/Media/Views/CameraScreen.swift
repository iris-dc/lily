import SwiftUI

/// The camera behind the person's leave to use it: the system's camera for someone who allows it, the system's
/// question for someone never asked, and for someone who refused, a word and the way to the system settings.
/// The system's own camera opened without that leave is a black viewfinder that explains nothing. Without a
/// `cameraAccess` in the environment (a preview) the camera opens as the system has it.
struct CameraScreen: View {
    let onPick: (UIImage) -> Void
    /// Set by a caller that closes the camera itself; otherwise the page dismisses itself.
    var onCancel: (() -> Void)?
    @Environment(\.cameraAccess) private var access
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var gate: CameraGate?

    private typealias Copy = AppBranding.Photos

    var body: some View {
        content
            .task {
                let gate = CameraGate(access: access)
                self.gate = gate
                await gate.ask()
            }
    }

    @ViewBuilder private var content: some View {
        switch gate?.standing {
        case .camera:
            CameraPicker(onPick: onPick, onCancel: onCancel)
                .ignoresSafeArea()
        case .refused:
            refused
        case .asking, nil:
            Color.black.ignoresSafeArea()
        }
    }

    /// Where the camera would be: why it is not, the system settings, and the way back.
    private var refused: some View {
        ContentScreen {
            VStack(spacing: DesignTokens.Spacing.md) {
                EmptyStateView(symbolName: DesignTokens.Symbols.cameraRefused,
                               title: Copy.cameraRefusedTitle,
                               message: Copy.cameraRefusedMessage,
                               actionTitle: AppBranding.Notifications.openSettingsAction,
                               action: openSystemSettings)
                Button(AppBranding.Forms.cancel) { leave() }
                    .lilyTextButton()
                    .accessibilityIdentifier(AccessibilityIdentifiers.cameraRefusedCancel)
            }
            .padding(DesignTokens.Spacing.xl)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.cameraRefused)
        }
    }

    private func leave() {
        if let onCancel { onCancel() } else { dismiss() }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

extension EnvironmentValues {
    /// The person's leave to use the camera, set once at the root.
    @Entry var cameraAccess: (any CameraAccess)?
}
