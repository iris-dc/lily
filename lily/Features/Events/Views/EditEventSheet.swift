import SwiftUI

/// The host's game in the event form: Cancel and Save in the bar. Closes itself once the backend answered.
struct EditEventSheet: View {
    let viewModel: EditEventViewModel
    let errorCenter: ErrorCenter

    var body: some View {
        EventDraftSheet(viewModel: viewModel,
                        title: AppBranding.Events.Edit.title,
                        submitTitle: AppBranding.Events.Edit.save,
                        errorCenter: errorCenter)
    }
}

/// The same form as a page pushed on a stack, for a detail that stands in a sheet itself: Save in the bar and
/// the bar's back button the way out, none while the write is out. Leaves once the backend answered.
struct EditEventPage: View {
    let viewModel: EditEventViewModel

    var body: some View {
        DraftScreen(viewModel: viewModel,
                    title: AppBranding.Events.Edit.title,
                    submitTitle: AppBranding.Events.Edit.save,
                    submitIdentifier: AccessibilityIdentifiers.createSubmit) { EventDraftForm(viewModel: $0) }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    EditEventSheet(viewModel: dependencies.makeEditEventViewModel(for: MockEventFixtures.make(now: .now, count: 1)[0]) { _ in },
                   errorCenter: dependencies.errorCenter)
}
#endif
