import SwiftUI

/// What the delete-account page says before the confirm: Apple bills the subscription, deleting the account does
/// not end it, and here is the store's page where it is cancelled. A member is told so outright; a caller whose
/// Premium nobody has read is told what holds if they have one.
struct DeletionPremiumNote: View {
    let billing: SubscriptionBilling
    let onManage: () async -> Void

    private typealias Copy = AppBranding.Premium

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Label {
                    Text(billing == .subscribed ? Copy.deletionWarning : Copy.deletionWarningIfSubscribed)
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
