import SwiftUI

/// Opens the full entries list from the detail's People card. Carries the tournament's destination, so a stack
/// holding two details builds the right list from the value, whichever detail's registration answers the push.
nonisolated struct TournamentPeopleDestination: Hashable {
    let destination: TournamentDestination
}

/// Everyone in a tournament: the entries in seed order (`TournamentEntriesSegment`), each person opening their
/// profile, "Join team" on a team with room, and the organiser's removals asked about here (an entry while
/// registration is open, a player from the chat once the tournament started, and the way back into it for a
/// player they took out). Reads the detail's own
/// view model, so an entry made there is already in the list. Every opener hands over a tournament to draw (the
/// loaded detail, or the copy the pushed value carries), so the list never waits whole; a tournament that is gone
/// says so in the list's place. The detail's reading task is cancelled while this list covers it, so the list
/// reads on the same occasions: a tournament change made anywhere, the app on the screen again.
struct TournamentPeopleView: View {
    /// `@State`, not a `let`: the registering stack's re-render re-runs the destination closure with a fresh model,
    /// which would replace the loaded entries; the first one survives.
    @State private var viewModel: TournamentDetailViewModel
    @State private var confirmation: TournamentConfirmation?
    @Environment(\.scenePhase) private var scenePhase

    init(viewModel: TournamentDetailViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private typealias Copy = AppBranding.Tournaments

    var body: some View {
        let occasion = TournamentReadOccasion(version: viewModel.changes.version, isActive: scenePhase == .active)
        return ContentScreen {
            // The opener's copy and the loaded detail are one phase, so the list keeps its place as the entries
            // land; what has no tournament to draw (it is gone) takes the list's place.
            Group {
                if let tournament = viewModel.tournament {
                    list(tournament)
                } else {
                    TournamentEmptyState(phase: viewModel.phase, onRetry: retryLoad)
                }
            }
            .arrivalFade(on: viewModel.phase)
        }
        .navigationTitle(viewModel.tournament?.isTeam == true ? Copy.teamsSection : Copy.playersSection)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .task(id: occasion) {
            guard occasion.isActive else { return }
            await viewModel.loadIfNeeded()
        }
        .alert(item: $confirmation,
               title: { $0.title(name: viewModel.name) },
               actions: { confirmation in
                   confirmationButton(for: confirmation)
                   Button(AppBranding.Forms.cancel, role: .cancel) {}
               },
               message: { confirmation in
                   // The chat's question says what the player keeps; an entry's removal has no second line.
                   if let tournament = viewModel.tournament,
                      let message = confirmation.message(entries: tournament.entriesText) {
                       Text(message)
                   }
               })
    }

    private func list(_ tournament: Tournament) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                organiserSection(tournament)
                // The opener's copy names the organiser, so their row stands while the entries land under it.
                entries
                    .arrivalFade(on: viewModel.detail != nil)
            }
            .padding(DesignTokens.Layout.detailMargin)
            .readableColumn()
        }
    }

    /// The entries once the detail answered; until then the room kept for them, where a load that failed over the
    /// opener's copy offers its Try again.
    @ViewBuilder private var entries: some View {
        if let detail = viewModel.detail {
            TournamentEntriesSegment(viewModel: viewModel,
                                     detail: detail,
                                     onRemove: { confirmation = .removeEntry($0) },
                                     onRemoveFromChat: { confirmation = .removeFromRoom($0) },
                                     onLetBack: { confirmation = .letBackIntoRoom($0) })
        } else {
            TournamentPreviewRoom(loadFailed: viewModel.previewLoadFailed, onRetry: retryLoad)
                .frame(maxWidth: .infinity)
        }
    }

    private func retryLoad() {
        Task { await viewModel.load(askedByReader: true) }
    }

    /// The organiser leads the list, like an event's host: their row opens their profile (never the caller's own).
    private func organiserSection(_ tournament: Tournament) -> some View {
        DetailSection(title: AppBranding.People.organisedByRow) {
            PersonRow(userID: tournament.organizerUserId,
                      displayName: Tombstone.displayName(tournament.organizerName, deleted: tournament.deleted),
                      isSelf: viewModel.isSelf(tournament.organizerUserId),
                      identifier: AccessibilityIdentifiers.participantRow(tournament.organizerUserId),
                      deleted: tournament.deleted) {
                EmptyView()
            }
        }
    }

    private func confirmationButton(for confirmation: TournamentConfirmation) -> some View {
        Button(role: confirmation.isDestructive ? .destructive : nil) {
            Task { await run(confirmation) }
        } label: {
            Text(confirmation.buttonTitle)
        }
    }

    /// Only the roster's own questions reach this dialog; the rest stay with the detail.
    private func run(_ confirmation: TournamentConfirmation) async {
        switch confirmation {
        case .removeEntry(let entry): await viewModel.removeEntry(entry)
        case .removeFromRoom, .letBackIntoRoom: await viewModel.confirmRoom(confirmation)
        case .cancel, .leave, .start, .removePlayer, .leaveRoom: break
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    let destination = MockTournamentFixtures.make(now: .now)[1].tournament.destination
    NavigationStack {
        TournamentPeopleView(viewModel: dependencies.makeTournamentDetailViewModel(for: destination) { _ in })
    }
}
#endif
