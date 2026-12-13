import SwiftUI

/// The next confirmed session, set apart by an accent hairline: when it is in words, who it is with and for
/// what, its hours and place, that it is taken from a pack where it is, the Confirmed mark, a new time while one
/// stands for it, and under them the two things one does ahead of a session, writing to the coach and finding
/// the way. The card's lines open the session's own page.
struct NextSessionCard: View {
    let booking: Booking
    /// The moment the day is worded against ("Tomorrow").
    let moment: Date
    let onOpen: () -> Void
    /// Opens the conversation with the coach; `nil` where the screen offers none.
    let onMessage: (() -> Void)?

    private typealias Copy = AppBranding.Coaches.NextSession

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Button(action: onOpen) {
                    summary
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.nextSessionOpen)
                buttons
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignTokens.Radius.card)
                .strokeBorder(Color.lilyAccent.opacity(DesignTokens.Opacity.nextSessionRim),
                              lineWidth: DesignTokens.Layout.nextSessionRim)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.nextSession)
    }

    /// The caption over who and what, with the mark at the trailing edge while it fits there; a new time that
    /// stands for the session is the summary's last line, at its whole width.
    private var summary: some View {
        let format = SessionTimeFormat()
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text(AppBranding.Groups.caption([Copy.caption, format.day(booking.startsAt, relativeTo: moment)]))
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
                    who(format)
                    Spacer(minLength: DesignTokens.Spacing.sm)
                    mark
                }
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                    who(format)
                    mark
                }
            }
            SessionProposalLine(booking: booking, role: .booker, moment: moment, format: format)
        }
        .multilineTextAlignment(.leading)
    }

    /// The coach's initials beside who and what.
    private func who(_ format: SessionTimeFormat) -> some View {
        InitialsBeside(name: booking.shownCoachName) { lines(format) }
    }

    /// "Lesson with Marta Kowalska" over the hours and the place, and under them the pack the session is taken
    /// from; the day is the caption's.
    private func lines(_ format: SessionTimeFormat) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(AppBranding.Coaches.Notice.session(offer: booking.offer.name, with: booking.shownCoachName))
                .font(LilyTheme.Fonts.itemTitle)
            Group {
                Text(AppBranding.Groups.caption([format.hours(from: booking.startsAt, to: booking.endsAt),
                                                 booking.locationName]))
                if let pack = booking.packLine(for: .booker) {
                    Text(pack)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
    }

    private var mark: some View {
        SessionMark(booking: booking, now: moment)
    }

    /// Side by side while they fit, under each other otherwise (a longer language, a large type size).
    private var buttons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignTokens.Spacing.sm) {
                message
                directions
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                message
                directions
            }
        }
    }

    @ViewBuilder private var message: some View {
        if let onMessage {
            Button(action: onMessage) {
                Label(AppBranding.People.message, systemImage: DesignTokens.Symbols.chat)
            }
            .lilyProminentButton(sizing: .fitted, controlSize: .regular)
            .accessibilityIdentifier(AccessibilityIdentifiers.nextSessionMessage)
        }
    }

    private var directions: some View {
        Button(action: booking.place.openInMaps) {
            Label(AppBranding.Coaches.SessionPage.directions, systemImage: DesignTokens.Symbols.directions)
        }
        .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
        .accessibilityIdentifier(AccessibilityIdentifiers.nextSessionDirections)
    }
}

#Preview {
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    let bookings = MockCoachFixtures.bookings(coaches: coaches, now: .now, callerIsCoach: false)
    ContentScreen {
        if let booking = bookings[MockCoachFixtures.callerUpcomingBookingID] {
            NextSessionCard(booking: booking, moment: .now, onOpen: {}, onMessage: {})
                .padding()
        }
    }
}
