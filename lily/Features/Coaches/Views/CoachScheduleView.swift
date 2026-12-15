import SwiftUI

/// The schedule page behind "Book a session": the offer on top, then the week of the device's calendar as a grid of
/// the offer's starts, free ones to choose from and taken ones dim, with the ways to the weeks around it
/// (`CoachStartsPicker`). The pinned bar spells the chosen start, says when it would be taken from the caller's
/// pack and what that pack has left, and leads on to the request, the page's one sheet, which stays to say so
/// once the request went through.
/// The view model decides what is on screen; this draws it and keeps it loaded.
struct CoachScheduleView: View {
    @State private var viewModel: CoachScheduleViewModel
    private let errorCenter: ErrorCenter
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Coaches.Schedule

    init(viewModel: CoachScheduleViewModel, errorCenter: ErrorCenter) {
        _viewModel = State(initialValue: viewModel)
        self.errorCenter = errorCenter
    }

    private var format: SessionTimeFormat { SessionTimeFormat(calendar: viewModel.calendar) }

    var body: some View {
        @Bindable var viewModel = viewModel
        return ContentScreen {
            CoachStartsPicker(model: viewModel) { offerControl }
                .readableColumn()
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .pinnedBottomBar {
            CoachScheduleBar(start: viewModel.selectedStart, end: viewModel.selectedEnd, format: format, note: packNote) {
                viewModel.beginRequest()
            }
        }
        // Another offer, another week and every change to anything of coaches ask for the starts on screen. The
        // reads are the view model's: a move cancels none of them, and the page leaving the screen ends them.
        .task(id: viewModel.loadKey) { await viewModel.load() }
        .onDisappear { viewModel.endReads() }
        // Gone, or taking no bookings any more: the coach's page behind says which.
        .onChange(of: viewModel.isClosed) {
            if viewModel.isClosed { dismiss() }
        }
        .sheet(item: $viewModel.request, onDismiss: { viewModel.requestSheetGone() }, content: { request in
            CoachRequestSheet(viewModel: viewModel, request: request, format: format, errorCenter: errorCenter)
        })
    }

    /// Under the chosen session's hours: that it is taken from the caller's pack, where it is, and what the
    /// pack has left, in the words the request's sheet says it in.
    private var packNote: String? {
        viewModel.chosenSessionPack.map { AppBranding.Coaches.PlayerPacks.fromYourPack(left: $0.remaining) }
    }

    /// The offer the session is asked for, over the week.
    @ViewBuilder private var offerControl: some View {
        if let offer = viewModel.offer {
            CoachOfferControl(offers: viewModel.coach.offers, selected: offer) { viewModel.chooseOffer(id: $0) }
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    if let marta = coaches[MockCoachFixtures.martaID] {
        NavigationStack {
            CoachScheduleView(viewModel: dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: marta)),
                              errorCenter: dependencies.errorCenter)
        }
    }
}
