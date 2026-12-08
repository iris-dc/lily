import SwiftUI

/// Toolbar button that presents Find's filter as a form sheet, full screen on the iPhone, like Explore's. The glyph
/// fills while any criterion is active.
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
            Label(Copy.title,
                  systemImage: viewModel.filter.isActive ? DesignTokens.Symbols.filterActive : DesignTokens.Symbols.filter)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.coachesFilter)
        // The filled glyph is the only visual cue that the list is narrowed; VoiceOver needs it as a value.
        .accessibilityValue(viewModel.filter.isActive ? Copy.activeValue : Copy.inactiveValue)
        .sheet(isPresented: $isPresented) {
            CoachFilterSheet(viewModel: viewModel) { isPresented = false }
                .lilyFormSheet()
                // A sport picked here reloads the list, and the root's popup would sit behind the sheet.
                .errorPopup(errorCenter)
        }
    }
}
