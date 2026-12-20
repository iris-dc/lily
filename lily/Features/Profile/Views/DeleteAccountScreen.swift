import SwiftUI

/// The delete-account flow (the deletion contract), pushed from Settings: the advisory counts summary with the
/// always-true messages sentence, the destructive confirmation, the locked wait while the backend's job is claimed
/// and the poll settles, and the one-time acknowledgment the page itself hosts — only its tap ends the session, so
/// the surface it lives on survives to be acknowledged (the relocation contract's teardown order). The bar's back
/// button leaves only before the confirm; past it the flow owns the page and the profile sheet around it.
struct DeleteAccountScreen: View {
    @State private var viewModel: DeleteAccountViewModel
    @State private var isConfirming = false
    /// For a Premium member: opens the store's page. Apple bills the subscription and a deleted account does not
    /// end it, so the page says so before the confirm; `nil` for anyone else.
    private let onManageSubscription: (() async -> Void)?

    private typealias Copy = AppBranding.DeleteAccount

    init(viewModel: DeleteAccountViewModel, onManageSubscription: (() async -> Void)? = nil) {
        _viewModel = State(initialValue: viewModel)
        self.onManageSubscription = onManageSubscription
    }

    var body: some View {
        ContentScreen {
            stages.arrivalFade(on: viewModel.stage)
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(viewModel.isLocked)
        .tint(Color.lilyAccent)
        .interactiveDismissDisabled(viewModel.isLocked)
        .task { await viewModel.prepare() }
        .alert(Copy.dialogTitle, isPresented: $isConfirming) {
            Button(Copy.confirmAction, role: .destructive) {
                Task { await viewModel.confirmDeletion() }
            }
            Button(AppBranding.Forms.cancel, role: .cancel) {}
        } message: {
            Text(Copy.irreversible)
        }
        // The alert takes this node's tint; ink keeps Cancel visibly the plain way out (the page's own content
        // re-tints itself accent above).
        .tint(Color.lilyInk)
    }

    /// One stage of the flow at a time, each fading into the last one's place.
    @ViewBuilder private var stages: some View {
        switch viewModel.stage {
        case .summary: summary
        case .deleting: deleting
        case .deleted: acknowledgment
        }
    }

    /// What deleting touches, each consequence a marked row: one plural line per non-zero count (zero rows dropped),
    /// the counts framed as approximate, and the messages sentence unconditionally, so an account owning nothing
    /// still reads it. The sentences that are always true are there from the first frame. A preview that lands
    /// with counts fades the whole list across: the list without them fades out where it stood while the list with
    /// them fades in, the sentences now below the counts, so nothing slides. A preview with no counts changes nothing.
    private var summary: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    consequenceList
                    footnotes
                    if let onManageSubscription {
                        DeletionPremiumNote(onManage: onManageSubscription)
                    }
                }
                .arrivalFade(on: viewModel.summaryRows.isEmpty)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            confirmButton
        }
        .padding(DesignTokens.Spacing.xl)
        .readableColumn()
    }

    /// The view model's non-zero rows, then the always-true messages sentence as the same list's last row. The accent
    /// sits on the marks (never on body text); the words stay ink, and each mark says nothing on its own.
    private var consequenceList: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            ForEach(consequences) { row in
                Label {
                    Text(row.text)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: Self.symbol(for: row.kind))
                        .foregroundStyle(Color.lilyAccent)
                        .accessibilityHidden(true)
                }
                .labelStyle(.iconColumn)
            }
        }
    }

    private var consequences: [DeletionConsequence] {
        viewModel.summaryRows + [DeletionConsequence(kind: .messages, text: Copy.messagesSentence)]
    }

    private var footnotes: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            if !viewModel.summaryRows.isEmpty {
                Text(Copy.approximate)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text(Copy.irreversible)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private static func symbol(for kind: DeletionConsequence.Kind) -> String {
        switch kind {
        case .groupsTransferring: DesignTokens.Symbols.deletionGroupsTransferring
        case .groupsDeleted: DesignTokens.Symbols.deletionGroupsDeleted
        case .eventsCancelled: DesignTokens.Symbols.deletionEventsCancelled
        case .entriesWithdrawn: DesignTokens.Symbols.deletionEntriesWithdrawn
        case .tournamentsCancelled: DesignTokens.Symbols.deletionTournamentsCancelled
        case .messages: DesignTokens.Symbols.deletionMessages
        }
    }

    private var confirmButton: some View {
        Button(Copy.title) { isConfirming = true }
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.deleteAccountConfirm)
    }

    /// The locked wait, in words alone.
    private var deleting: some View {
        Text(Copy.deleting)
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }

    /// The one-time acknowledgment; only this tap triggers the account-deleted session end, which collapses the
    /// profile sheet with everything under it over the signed-out landing.
    private var acknowledgment: some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            EmptyStateView(symbolName: Tombstone.symbol, title: Copy.deletedTitle, message: Copy.deletedMessage)
            Button(Copy.acknowledgeAction) {
                Task { await viewModel.acknowledge() }
            }
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.deleteAccountAcknowledge)
            .padding(.bottom, DesignTokens.Spacing.xl)
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        DeleteAccountScreen(viewModel: dependencies.makeDeleteAccountViewModel())
    }
}
