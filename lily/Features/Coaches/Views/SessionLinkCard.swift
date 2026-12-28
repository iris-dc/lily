import SwiftUI

/// A card that is one link to a session's page: a person's initials beside the lines about the session, and the
/// chevron that says the whole row leads on. Read aloud as one element.
struct SessionLinkCard<Lines: View>: View {
    let destination: SessionDestination
    /// The name the initials are taken from.
    let name: String
    let identifier: String
    @ViewBuilder let lines: () -> Lines

    var body: some View {
        NavigationLink(value: destination) {
            GlassCard {
                HStack(alignment: .center, spacing: DesignTokens.Spacing.sm) {
                    InitialsBeside(name: name) { lines() }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: DesignTokens.Symbols.chevron)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }
}
