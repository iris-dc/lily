import SwiftUI

/// Toolbar button that presents Find's filter as a form sheet, full screen on the iPhone, like Explore's. While any
/// criterion is active the glyph fills in the accent and counts them (`FilterButtonLabel`), and the view model is
/// told of every sheet about to show, whoever opened it.
struct CoachFilterButton: View {
    let viewModel: CoachListViewModel
    let errorCenter: ErrorCenter
    /// Whether the sheet is up. The root's, so the section that says the filter is on opens the same sheet.
    @Binding var isPresented: Bool

    private typealias Copy = AppBranding.Events.Filter

    var body: some View {
        Button {
            isPresented = true
        } label: {
            FilterButtonLabel(title: Copy.title, activeCount: viewModel.filter.activeCount)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.coachesFilter)
        // The accent and the count are for the eye; VoiceOver needs the state as a value.
        .accessibilityValue(viewModel.filter.isActive ? Copy.activeValue : Copy.inactiveValue)
        .sheet(isPresented: $isPresented) {
            CoachFilterSheet(viewModel: viewModel) { isPresented = false }
                .lilyFormSheet()
                .presentedFromToolbar()
                // A sport picked here reloads the list, and the root's popup would sit behind the sheet.
                .errorPopup(errorCenter)
        }
        .onChange(of: isPresented) {
            if isPresented { viewModel.filterPanelOpened() }
        }
    }
}
