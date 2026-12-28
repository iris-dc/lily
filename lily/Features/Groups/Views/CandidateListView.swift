import SwiftUI

/// The body of a people sheet under its bar: the name search once there is someone to search among, then what the
/// list has to show: room kept while the people load, a retry, the target's own word that it takes no invites,
/// nobody at all, nobody under the typed name, or one row per person. The answer fades in whole, the search field
/// with its rows. The invite sheet and a group chat's picker draw their own rows in it.
struct CandidateListView<Row: View>: View {
    let content: CandidateListContent
    /// The people under the typed name.
    let candidates: [InviteCandidate]
    @Binding var query: String
    let showsSearch: Bool
    /// What the sheet says while the caller knows nobody it could offer.
    let emptyTitle: String
    let onRetry: () -> Void
    @ViewBuilder let row: (InviteCandidate) -> Row

    private typealias Copy = AppBranding.Groups.Invite

    var body: some View {
        VStack(spacing: 0) {
            if showsSearch {
                searchField
            }
            list
        }
        // Keyed by the load alone, so the field keeps its focus while a typed name narrows the rows.
        .arrivalFade(on: content.phase)
    }

    private var searchField: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: DesignTokens.Symbols.search)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(Copy.searchPrompt, text: $query)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .accessibilityIdentifier(AccessibilityIdentifiers.inviteSearch)
        }
        .lilyField()
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .padding(.vertical, DesignTokens.Spacing.md)
    }

    @ViewBuilder private var list: some View {
        switch content {
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            EmptyStateView.loadFailed(title: Copy.loadFailedTitle,
                                      message: AppBranding.Groups.loadFailedMessage,
                                      actionTitle: AppBranding.Groups.tryAgain,
                                      action: onRetry)
        case .closed(let words):
            EmptyStateView(symbolName: DesignTokens.Symbols.invite, title: words.title, message: words.body)
        case .nobody:
            EmptyStateView(symbolName: DesignTokens.Symbols.invite, title: emptyTitle, message: Copy.emptyMessage)
        case .noMatches:
            EmptyStateView(symbolName: DesignTokens.Symbols.search, title: Copy.noMatchesTitle, message: Copy.noMatchesMessage)
        case .people:
            people
        }
    }

    private var people: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(candidates) { candidate in
                    row(candidate)
                    AvatarRowDivider()
                }
            }
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .padding(.bottom, DesignTokens.Spacing.xxl)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}
