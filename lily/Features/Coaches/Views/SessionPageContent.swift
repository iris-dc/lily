import SwiftUI

/// A session's page under its title, top to bottom: who it is with, what and when; a new time that waits for an
/// answer, while one stands, or in its place one line when the other side took the caller's proposed time before
/// it was withdrawn; the venue on a map that hands it to Maps, named under it; what one does with the session,
/// under one line that the place is to be agreed where the coach named no venue; where it stands; the coach's
/// notes once there is something of them to show; the note of the person who booked; and at the foot, apart
/// from the rest, the way to call it off. What a write changes, and what the clock takes away, morphs in place:
/// a session that moved to another time is the same page with that time on it.
struct SessionPageContent: View {
    let booking: Booking
    let viewModel: SessionPageViewModel
    /// The minute the page is drawn at: what it offers and how it words its days are judged against it.
    let moment: Date
    /// What the notes' section reads and writes through.
    let dependencies: AppDependencies
    let onAddToCalendar: () -> Void
    let onRate: () -> Void

    private typealias Copy = AppBranding.Coaches.SessionPage
    private typealias Sessions = AppBranding.Coaches.Sessions

    var body: some View {
        ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    SessionPageHeader(booking: booking, role: viewModel.role, moment: moment)
                    if let proposed = viewModel.proposedTime(at: moment) {
                        SessionProposalCard(proposed: proposed, viewModel: viewModel)
                    } else if viewModel.saysNewTimeWasTaken(at: moment) {
                        takenFirst
                    }
                    if let venue = booking.venue {
                        place(venue)
                    }
                    // Nothing at all is offered for a session that is over with someone whose account is gone.
                    if viewModel.offersAnswer(at: moment) || !viewModel.actions(at: moment).isEmpty {
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                            if booking.awaitsPlace(now: moment) {
                                placeToBeAgreed
                            }
                            SessionPageActions(booking: booking,
                                               viewModel: viewModel,
                                               moment: moment,
                                               onAddToCalendar: onAddToCalendar)
                        }
                    }
                    SessionPageTimeline(booking: booking,
                                        steps: viewModel.steps(at: moment),
                                        role: viewModel.role,
                                        moment: moment,
                                        onRate: onRate)
                    SessionNotesSection(booking: booking, role: viewModel.role, moment: moment, dependencies: dependencies)
                    note
                    foot
                }
                .padding(DesignTokens.Layout.detailMargin)
                .readableColumn()
                .detailMorph(on: booking)
                .detailMorph(on: moment)
            }
        }
        .navigationTitle(Copy.title)
    }

    /// Why the session stands at the time the caller meant to take back: said once, quietly, where the card of
    /// the proposal stood.
    private var takenFirst: some View {
        Text(AppBranding.Coaches.NewTime.takenFirst)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, DesignTokens.Spacing.xs)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalTakenFirst)
    }

    /// The map, the venue's name under it, and under that where exactly the two meet there, as the coach had
    /// it when the session was asked for.
    private func place(_ venue: EventLocation) -> some View {
        DetailSection(title: AppBranding.Events.Create.whereSection) {
            EventLocationMap(location: venue,
                             symbolName: booking.types.first?.symbolName ?? DesignTokens.Symbols.pickedLocation,
                             identifier: AccessibilityIdentifiers.sessionPageMap)
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Label(venue.name, systemImage: DesignTokens.Symbols.location)
                if let meetingPoint = booking.meetingPoint?.nonBlankTrimmed {
                    MeetingPointLine(meetingPoint: meetingPoint)
                        .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageMeetingPoint)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .labelStyle(.iconColumn)
            .padding(.horizontal, DesignTokens.Spacing.xs)
        }
    }

    /// What stands for "Where" on a session without a venue, while it can still take place: one quiet line
    /// over the page's buttons, the first of which is the conversation the two agree the place in. It stands
    /// on the page's own edge, where the card over it and the buttons under it begin: a venue's lines stand
    /// in from it under their map, and this line has no map to stand under.
    private var placeToBeAgreed: some View {
        Label(AppBranding.Coaches.Place.toBeAgreed, systemImage: DesignTokens.Symbols.location)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .labelStyle(.titleAndIcon)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionPagePlaceToAgree)
    }

    /// What the person who booked wrote with the request, in quotation marks as the coach's card has it.
    @ViewBuilder private var note: some View {
        if let note = booking.note?.nonBlankTrimmed {
            DetailSection(title: Copy.note) {
                GlassCard {
                    Text(AppBranding.Coaches.Dashboard.quoted(note))
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageNote)
                }
            }
        }
    }

    /// The cancel asks first, a request's withdrawal as a confirmed session's. The button stays as it is while
    /// the cancel is out; the view model drops a second tap.
    @ViewBuilder private var foot: some View {
        if let cancel = viewModel.cancel(at: moment) {
            Button(cancel == .request ? Sessions.cancelRequest : Sessions.cancelSession) {
                viewModel.askToCancel()
            }
            .lilyGlassButton(labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageCancel)
        }
    }
}
