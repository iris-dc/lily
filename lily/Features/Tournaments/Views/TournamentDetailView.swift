import SwiftUI

/// A tournament: its sport, name, format and status centered on top, the winner once it is over, the facts, the
/// People card (who organises it and who entered, the entries row opening the full list), the description, and the
/// bracket or the standings with the matches once it started. The join/leave control sits in the pinned bottom bar
/// with the chat and invite shortcuts. Fetched by id; an opener that holds the tournament (a card, a tile) hands it
/// over as the preview and the header, facts and control draw at once, the rest (a room row, the chat's info button,
/// a match reminder) shows the name until the detail answers; a system row or a reminder about a match opens it with
/// that match's sheet up. The chat is pushed on this stack, so Back returns here. The view model decides what the
/// caller may do; this draws it and hosts the sheets (edit, team name, match, invite, report) and confirmations.
/// Once the tournament started, a player leaves its chat from the menu and comes back from the bar, where the chat
/// was; a detail reached from that chat closes with it. The organiser's menu then opens the list of the players
/// they took out of the chat, pushed on this stack.
/// The view names the occasions the detail may be read on (it appears, a tournament changed anywhere, the app is
/// on the screen again, the reader turns to another segment or opens a match); the view model reads when its
/// copy is owed one.
struct TournamentDetailView: View {
    @State var viewModel: TournamentDetailViewModel
    @State var section: TournamentDetailSection = .results
    @State var presentedSheet: Sheet?
    @State var confirmation: TournamentConfirmation?
    /// The organiser's list of the players they took out of the chat, pushed from the menu.
    @State private var showsChatRemovals = false
    /// The scroll view's width, for the bracket's inset: the readable column's edge on a wide screen.
    @State var contentWidth: CGFloat = 0
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    let dependencies: AppDependencies

    typealias Copy = AppBranding.Tournaments

    /// The sheets the detail hosts.
    enum Sheet: Hashable, Identifiable {
        case edit, teamName, invite, report
        case match(id: String)
        case addPlayer(entryID: String)

        var id: Self { self }
    }

    init(viewModel: TournamentDetailViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        let occasion = TournamentReadOccasion(version: dependencies.tournamentChanges.version,
                                              isActive: scenePhase == .active)
        return ContentScreen {
            // One branch, and one phase, for the previewed and the loaded detail, so the scroll view keeps its
            // identity (and its offset) when the fetch answers; an opener that knew the name alone fades into it.
            Group {
                if let shown = viewModel.shownDetail {
                    content(shown, isPreview: viewModel.isPreviewing)
                } else {
                    TournamentEmptyState(phase: viewModel.phase, onRetry: retryLoad)
                }
            }
            .arrivalFade(on: viewModel.phase)
        }
        .navigationTitle(viewModel.name)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .pinnedBottomBar { actionBar }
        // This detail's entries ride its own view model, so an entry or removal made there reaches the People card
        // at once; another tournament's push (two details on one stack) builds a fresh one from the value.
        .navigationDestination(for: TournamentPeopleDestination.self) { people in
            if people.destination.id == viewModel.destination.id {
                TournamentPeopleView(viewModel: viewModel)
            } else {
                TournamentPeopleView(viewModel: dependencies.makeTournamentDetailViewModel(for: people.destination) { _ in
                    dependencies.tournamentChanges.recordChange()
                })
            }
        }
        .toolbar {
            if viewModel.permissions.showsMenu {
                ToolbarItem(placement: .topBarTrailing) {
                    TournamentMenu(viewModel: viewModel,
                                   onStart: { confirmation = .start },
                                   onEdit: { presentedSheet = .edit },
                                   onCancel: { confirmation = .cancel },
                                   onReport: { presentedSheet = .report },
                                   onLeaveChat: { confirmation = .leaveRoom },
                                   onChatRemovals: { showsChatRemovals = true })
                }
            }
        }
        // Re-runs on every appearance, on every tournament change made elsewhere (a live room event, a sibling
        // screen) and when the app is on the screen again; an own write's answer is acknowledged by the view model
        // and asks for no second read, and nothing is read while the app is not in front.
        .task(id: occasion) {
            guard occasion.isActive else { return }
            await viewModel.loadIfNeeded()
        }
        // The tournament's room carries its live events: it stays subscribed while this detail is shown, whatever
        // its place among the caller's chats, so a change made elsewhere bumps `tournamentChanges` and is read.
        .watchesRoom(viewModel.destination.id, through: dependencies.roomWatching)
        // The reader turned to another part of the detail: a copy that is owed a read gets it before they act on it.
        .onChange(of: section) { readIfOwed() }
        // The view model decides once per screen which match a system row or a reminder named, so Try again after an
        // offline first load still raises it, and the sheet never pops up at a later version bump.
        .onChange(of: viewModel.linkedMatchToShow, initial: true) { _, matchID in
            guard let matchID else { return }
            // A sheet the user opened from the preview meanwhile is not taken from under them.
            if presentedSheet == nil {
                section = .matches
                presentedSheet = .match(id: matchID)
            }
            viewModel.consumeLinkedMatch()
        }
        // Deleted while on screen: there is nothing left to show here (a first load's 404 keeps its empty state).
        // The chat this detail was reached from was left here: it closes on the way back, and this with it.
        .onChange(of: viewModel.isGone || viewModel.closesWithItsChat) { _, isOver in
            if isOver { dismiss() }
        }
        // Naming a team enters the caller alone, so the invite sheet follows: adding players is the next step, not a
        // hunt. A cancelled sheet (nothing entered) opens nothing.
        .onChange(of: presentedSheet) { previous, current in
            if previous == .teamName, current == nil, viewModel.tournament?.hasEntered == true {
                presentedSheet = .invite
            }
            if case .match = current { readIfOwed() }
        }
        .chatDestination(item: $viewModel.openedRoom, dependencies: dependencies)
        // The list rides this detail's view model, so a removal taken back there is gone from the roster's menus too.
        .navigationDestination(isPresented: $showsChatRemovals) {
            TournamentChatRemovalsView(viewModel: viewModel)
        }
        .sheet(item: $presentedSheet) { sheet($0) }
        .alert(item: $confirmation,
               title: confirmationTitle(for:),
               actions: { confirmation in
                   confirmationButton(for: confirmation)
                   Button(AppBranding.Forms.cancel, role: .cancel) {}
               },
               message: { confirmation in
                   if let tournament = viewModel.tournament,
                      let message = confirmation.message(entries: tournament.entriesText) {
                       Text(message)
                   }
               })
    }

    @ViewBuilder private func sheet(_ sheet: Sheet) -> some View {
        switch sheet {
        case .edit:
            if let tournament = viewModel.tournament {
                let editing = dependencies.makeEditTournamentViewModel(for: tournament, onChange: viewModel.accept)
                EditTournamentSheet(viewModel: editing, errorCenter: dependencies.errorCenter)
            }
        case .teamName:
            TeamNameSheet(viewModel: viewModel, errorCenter: dependencies.errorCenter)
        case .match(let id):
            MatchSheet(viewModel: viewModel, matchID: id, errorCenter: dependencies.errorCenter)
        case .invite:
            InvitePeopleSheet(viewModel: dependencies.makeTournamentInvitePeopleViewModel(for: viewModel.destination.id),
                              errorCenter: dependencies.errorCenter)
        case .report:
            ReportSheet(viewModel: dependencies.makeReportViewModel(for: viewModel.reportTarget, title: Copy.report),
                        errorCenter: dependencies.errorCenter)
        case .addPlayer(let entryID):
            AddPlayerSheet(viewModel: viewModel, entryID: entryID, errorCenter: dependencies.errorCenter)
        }
    }

    /// Try again, from the failed first load and from the room under a preview whose load failed.
    func retryLoad() {
        Task { await viewModel.load(askedByReader: true) }
    }

    /// An occasion of the reader's own making, beside the keyed task's.
    private func readIfOwed() {
        Task { await viewModel.loadIfNeeded() }
    }

    private func confirmationTitle(for confirmation: TournamentConfirmation) -> String {
        confirmation.title(name: viewModel.name)
    }

    private func confirmationButton(for confirmation: TournamentConfirmation) -> some View {
        Button(role: confirmation.isDestructive ? .destructive : nil) {
            Task { await run(confirmation) }
        } label: {
            Text(confirmation.buttonTitle)
        }
    }

    /// The start shows the bracket or the standings as soon as the draw is in.
    private func run(_ confirmation: TournamentConfirmation) async {
        switch confirmation {
        case .cancel:
            await viewModel.cancel()
        case .leave:
            await viewModel.leave()
        case .start:
            await viewModel.start()
            if viewModel.hasMatches { section = .results }
        case .removeEntry(let entry):
            await viewModel.removeEntry(entry)
        case .removePlayer(let member, let entryID):
            if let entry = viewModel.detail?.entry(id: entryID) {
                await viewModel.removePlayer(member, from: entry)
            }
        case .leaveRoom, .removeFromRoom, .letBackIntoRoom:
            await viewModel.confirmRoom(confirmation)
        }
    }
}

/// What a tournament's screen says while it has no tournament to draw, for the detail and its entries list alike:
/// room kept under the title until an id-only open answers, "no longer available", and the failed first load with
/// its Try again.
struct TournamentEmptyState: View {
    let phase: LoadPhase
    let onRetry: () -> Void

    private typealias Copy = AppBranding.Tournaments

    var body: some View {
        LoadPhaseRoom(phase: phase,
                      gone: EmptyStateView(symbolName: DesignTokens.Symbols.tournament,
                                           title: Copy.unavailable,
                                           message: AppBranding.Groups.unavailableMessage),
                      failed: .loadFailed(title: Copy.loadFailedTitle,
                                          message: AppBranding.Groups.loadFailedMessage,
                                          actionTitle: AppBranding.Groups.tryAgain,
                                          action: onRetry))
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    let destination = MockTournamentFixtures.make(now: .now)[1].tournament.destination
    NavigationStack {
        TournamentDetailView(viewModel: dependencies.makeTournamentDetailViewModel(for: destination) { _ in },
                             dependencies: dependencies)
    }
}
#endif
