import SwiftUI

/// Toolbar button that presents the filter as a form sheet, like the create forms, full screen on the iPhone. While
/// any criterion is active the glyph fills in the accent and counts them (`FilterButtonLabel`), and every sheet
/// session is reported to the view model as one interaction, whoever opened it.
struct EventFilterButton: View {
    let viewModel: EventListViewModel
    /// Whether the sheet is up. The screen's, so the section that says the filter is on opens the same sheet.
    @Binding var isPresented: Bool

    private typealias Copy = AppBranding.Events.Filter

    var body: some View {
        Button {
            isPresented = true
        } label: {
            FilterButtonLabel(title: Copy.title, activeCount: viewModel.filter.activeCount)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.eventsFilter)
        // The accent and the count are for the eye; VoiceOver needs the state as a value.
        .accessibilityValue(viewModel.filter.isActive ? Copy.activeValue : Copy.inactiveValue)
        .sheet(isPresented: $isPresented) {
            EventFilterSheet(viewModel: viewModel) { isPresented = false }
                .lilyFormSheet()
                .presentedFromToolbar()
        }
        // One sheet session is one interaction, whether it ends with Done or a swipe down.
        .onChange(of: isPresented) { sheetPresented(isPresented) }
    }

    private func sheetPresented(_ isPresented: Bool) {
        if isPresented {
            viewModel.filterPanelOpened()
        } else {
            viewModel.filterPanelClosed()
        }
    }
}
