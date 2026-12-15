import SwiftUI

/// What one does with a session, as buttons: for the coach of an unanswered request the two answers first, then
/// the grid, two to a row and one to a row at the accessibility type sizes. Writing to the other side is the
/// page's call to action, and a quiet button where an answer of the caller's stands over it: Approve here, or
/// Accept on the card of a proposed time. "New time" leads on to the page of free starts.
struct SessionPageActions: View {
    let booking: Booking
    let viewModel: SessionPageViewModel
    /// The minute the page is drawn at: what is offered is judged against it.
    let moment: Date
    let onAddToCalendar: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Copy = AppBranding.Coaches.Dashboard

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            if viewModel.offersAnswer(at: moment) {
                SessionButtonRow { answers }
            }
            ForEach(viewModel.actions(at: moment).rows(of: perRow), id: \.self) { actions in
                SessionButtonRow {
                    ForEach(actions) { action in
                        button(for: action)
                            .accessibilityLabel(action.title)
                            .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageAction(action))
                    }
                }
            }
        }
    }

    private var perRow: Int {
        typeSize.isAccessibilitySize ? 1 : DesignTokens.Layout.sessionActionsPerRow
    }

    /// The buttons stay as they are while an answer is out; the view model drops a second tap. Approve raises
    /// the invitation's sheet, and approves at once for someone who cannot be written to. A decline cannot be
    /// taken back, so it asks first.
    @ViewBuilder private var answers: some View {
        AsyncButton(Copy.approve) { await viewModel.askToApprove() }
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageApprove)
        Button(Copy.decline) { viewModel.askToDecline() }
            .lilyGlassButton(labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageDecline)
    }

    @ViewBuilder
    private func button(for action: SessionAction) -> some View {
        switch action {
        case .message:
            let message = AsyncButton(action: { await viewModel.message() }, label: { label(for: action) })
            if viewModel.hasAnswerToGive(at: moment) {
                message.lilyGlassButton(labelColor: .lilyInk)
            } else {
                message.lilyProminentButton()
            }
        case .directions:
            // Offered only to a venue (`sessionActions`): the spot alone is no place to send anybody to.
            if let venue = booking.venue {
                Button(action: venue.openInMaps) { label(for: action) }
                    .lilyGlassButton(labelColor: .lilyInk)
            }
        case .calendar:
            Button(action: onAddToCalendar) { label(for: action) }
                .lilyGlassButton(labelColor: .lilyInk)
        case .newTime:
            Button {
                viewModel.pickNewTime()
            } label: {
                label(for: action)
            }
            .lilyGlassButton(labelColor: .lilyInk)
        }
    }

    /// The title with its glyph while both fit the button, then the title alone, then the glyph; the button
    /// carries the title for VoiceOver whichever is drawn.
    private func label(for action: SessionAction) -> some View {
        DetailBarPrimaryLabel(title: action.title, systemImage: action.symbolName)
    }
}

/// Buttons of a session's page that share a line: side by side, and under each other at the accessibility type
/// sizes, where two capsules no longer share a line.
struct SessionButtonRow<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: DesignTokens.Spacing.sm))
            : AnyLayout(HStackLayout(spacing: DesignTokens.Spacing.sm))
        layout { content() }
    }
}

private extension SessionAction {
    var title: String {
        switch self {
        case .message: AppBranding.People.message
        case .directions: AppBranding.Coaches.SessionPage.directions
        case .calendar: AppBranding.Coaches.SessionPage.addToCalendar
        case .newTime: AppBranding.Coaches.NewTime.title
        }
    }

    var symbolName: String {
        switch self {
        case .message: DesignTokens.Symbols.chat
        case .directions: DesignTokens.Symbols.directions
        case .calendar: DesignTokens.Symbols.addEvent
        case .newTime: DesignTokens.Symbols.newTime
        }
    }
}
