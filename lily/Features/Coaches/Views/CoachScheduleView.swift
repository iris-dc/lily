import SwiftUI

/// The schedule page behind "Book a session": the offer on top, then the week of the device's calendar as a grid of
/// the offer's starts, free ones to choose from and taken ones dim, with the ways to the weeks around it
/// (`CoachStartsPicker`). The pinned bar spells the chosen start, says when it would be taken from the caller's
/// pack and what that pack has left, and leads on to the request. The request's sheet is not this page's: the
/// tab presents it from above the stack (`RequestSheetHost`), so it stays up when a request that went through
/// leaves the page under it.
/// The view model decides what is on screen; this draws it and keeps it loaded: on its first appearance, for
/// another offer or week, after every change to anything of coaches, and each time the app is on the page again,
/// since a start somebody else took, or one whose time came, reaches the page by no notice.
struct CoachScheduleView: View {
    @State private var viewModel: CoachScheduleViewModel
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Coaches.Schedule

    init(viewModel: CoachScheduleViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private var format: SessionTimeFormat { SessionTimeFormat(calendar: viewModel.calendar) }

    var body: some View {
        ContentScreen {
            CoachStartsPicker(model: viewModel) { offerControl }
                .readableColumn()
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .pinnedBottomBar {
            CoachScheduleBar(start: viewModel.selectedStart,
                             end: viewModel.selectedEnd,
                             format: format,
                             note: barNote,
                             isHeldBack: viewModel.awaitsItsRequest) {
                viewModel.beginRequest()
            }
        }
        // Another offer, another week, every change to anything of coaches and the scene active again ask for
        // the starts on screen; the view model reads what is not good any more. The reads are the view model's:
        // a move cancels none of them, and the page leaving the screen ends them.
        .taskWhileActive(for: viewModel.loadKey) { await viewModel.load() }
        .onDisappear { viewModel.endReads() }
        // Gone, or taking no bookings any more: the coach's page behind says which.
        .onChange(of: viewModel.isClosed) {
            if viewModel.isClosed { dismiss() }
        }
    }

    /// Under the chosen session's hours: why Continue is off while the page's request is still out with its
    /// sheet down; else that the session is taken from the caller's pack, where it is, and what the pack has
    /// left, in the words the request's sheet says it in.
    private var barNote: String? {
        if viewModel.awaitsItsRequest { return Copy.requestOut }
        return viewModel.chosenSessionPack.map { AppBranding.Coaches.PlayerPacks.fromYourPack(left: $0.remaining) }
    }

    /// The offer the session is asked for, over the week.
    @ViewBuilder private var offerControl: some View {
        if let offer = viewModel.offer {
            CoachOfferControl(offers: viewModel.coach.offers, selected: offer) { viewModel.chooseOffer(id: $0) }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    if let marta = coaches[MockCoachFixtures.martaID] {
        NavigationStack {
            CoachScheduleView(viewModel: dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: marta)))
        }
    }
}
#endif
