import SwiftUI

/// Toolbar button that presents Find's filter as a form sheet, full screen on the iPhone, like Explore's. While any
/// criterion is active the glyph fills in the accent and counts them (`FilterButtonLabel`).
struct CoachFilterButton: View {
    let viewModel: CoachListViewModel
    let errorCenter: ErrorCenter
    @State private var isPresented = false

    private typealias Copy = AppBranding.Events.Filter

    var body: some View {
        Button {
            viewModel.filterPanelOpened()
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
                // A sport picked here reloads the list, and the root's popup would sit behind the sheet.
                .errorPopup(errorCenter)
        }
    }
}
