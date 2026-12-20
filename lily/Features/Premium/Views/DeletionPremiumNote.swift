import SwiftUI

/// What the delete-account page tells a Premium member before the confirm: Apple bills the subscription, deleting
/// the account does not end it, and here is the store's page where it is cancelled.
struct DeletionPremiumNote: View {
    let onManage: () async -> Void

    private typealias Copy = AppBranding.Premium

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Label {
                    Text(Copy.deletionWarning)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: DesignTokens.Symbols.premium)
                        .foregroundStyle(Color.lilyAccent)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.deletionPremiumNote)
                AsyncButton(Copy.manage, action: onManage)
                    .lilyCardButton()
                    .accessibilityIdentifier(AccessibilityIdentifiers.deletionPremiumManage)
            }
        }
    }
}
