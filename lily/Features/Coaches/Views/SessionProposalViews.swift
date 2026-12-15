import SwiftUI

/// The one line a session's card says while a new time stands for it: to the side that did not propose, which
/// time is proposed; to the side that did, that it waits for the other. Nothing without such a time, nor once
/// it has passed.
struct SessionProposalLine: View {
    let booking: Booking
    /// The side the card is read from.
    let role: BookingRole
    /// The moment the proposal is judged at.
    let moment: Date
    let format: SessionTimeFormat

    var body: some View {
        if let listed = ListedProposal(booking: booking, role: role, now: moment) {
            SessionProposalLabel(text: listed.cardLine(format))
        }
    }
}

/// Words about a proposed time beside its mark. The accent is on the mark and the words are ink, so the line
/// stands out among a card's quieter facts without colouring small text. The sentence is said whole, on as many
/// lines as it needs.
struct SessionProposalLabel: View {
    let text: String

    var body: some View {
        Label {
            Text(text)
                .foregroundStyle(Color.lilyInk)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            SessionProposalMark()
        }
        .font(.subheadline)
        .multilineTextAlignment(.leading)
    }
}

/// The mark of a proposed time, in the accent; it says nothing aloud, the words beside it do.
struct SessionProposalMark: View {
    var body: some View {
        Image(systemName: DesignTokens.Symbols.newTime)
            .foregroundStyle(Color.lilyAccent)
            .accessibilityHidden(true)
    }
}

/// One new time to answer, under "To answer" on My sessions and on the Coaching pane: who proposes it, the
/// proposed time, and the time and the offer of the session it is for. The whole row leads to the session's own
/// page, where the answer is given; the list offers none. Nothing once the proposal no longer stands.
struct ProposalToAnswerRow: View {
    let booking: Booking
    /// The side the reader is on; the other one proposed.
    let role: BookingRole
    let moment: Date
    let format: SessionTimeFormat

    var body: some View {
        if let listed = ListedProposal(booking: booking, role: role, now: moment) {
            NavigationLink(value: SessionDestination(booking: booking, role: role)) {
                GlassCard {
                    HStack(alignment: .center, spacing: DesignTokens.Spacing.sm) {
                        InitialsBeside(name: listed.counterpart.name) { lines(listed) }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: DesignTokens.Symbols.chevron)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                }
            }
            .buttonStyle(.plain)
            .lilyHoverable()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.proposalToAnswer(booking.id))
        }
    }

    /// Who proposes, then the proposed time beside its mark with the session's own time and offer under it,
    /// each said whole: a line that does not fit the row's width goes on to the next.
    private func lines(_ listed: ListedProposal) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(listed.title)
                .font(LilyTheme.Fonts.itemTitle)
                .fixedSize(horizontal: false, vertical: true)
            Label {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(listed.newTime(format))
                        .foregroundStyle(Color.lilyInk)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(listed.sessionLine(format))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } icon: {
                SessionProposalMark()
            }
            .font(.subheadline)
            .labelStyle(.iconColumn)
        }
        .multilineTextAlignment(.leading)
    }
}

/// "To answer" on My sessions: the new times the caller's coaches proposed, each a row that leads to its
/// session's page, under the heading and the number the pane's title carries. No view at all with nothing to
/// answer: the pane then opens on the next session.
struct SessionsToAnswerSection: View {
    let bookings: [Booking]
    /// The moment the proposals are judged at.
    let moment: Date

    var body: some View {
        if !bookings.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                SectionTitle(text: AppBranding.Coaches.Dashboard.toAnswer) {
                    ToAnswerCount(count: bookings.count, identifier: AccessibilityIdentifiers.sessionsToAnswerCount)
                }
                ForEach(bookings) { booking in
                    ProposalToAnswerRow(booking: booking, role: .booker, moment: moment, format: SessionTimeFormat())
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                        .transition(.opacity)
                }
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionsToAnswer)
            .transition(.opacity)
        }
    }
}

/// The number beside a "To answer" heading: how many things wait there.
struct ToAnswerCount: View {
    let count: Int
    let identifier: String

    var body: some View {
        Text(count.formatted(.number.locale(AppLocale.locale)))
            .font(LilyTheme.Fonts.itemTitle)
            .foregroundStyle(.secondary)
            .accessibilityIdentifier(identifier)
    }
}

/// The mark a finished session's card carries once its coach wrote notes on it, drawn as the mark of how the
/// session stands is (`lilyOutlinedMark()`): the accent on the glyph, which says there is something to read, and
/// the word beside it quiet. One element to assistive technology, which reads the word: left to its glyph and
/// its word, the identifier would stand on both.
struct SessionNotesMark: View {
    let bookingID: String

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.xs) {
            Image(systemName: DesignTokens.Symbols.sessionNotes)
                .foregroundStyle(Color.lilyAccent)
            Text(AppBranding.Coaches.Notes.cardMark)
                .foregroundStyle(.secondary)
        }
        .lilyOutlinedMark()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AppBranding.Coaches.Notes.cardMark)
        .accessibilityIdentifier(AccessibilityIdentifiers.sessionNotesMark(bookingID))
    }
}

#Preview {
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    let bookings = MockCoachFixtures.bookings(coaches: coaches, now: .now, callerIsCoach: false)
    NavigationStack {
        ContentScreen {
            if let booking = bookings[MockCoachFixtures.callerNewTimeBookingID] {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    SessionsToAnswerSection(bookings: [booking], moment: .now)
                    SessionProposalLine(booking: booking, role: .booker, moment: .now, format: SessionTimeFormat())
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                    SessionNotesMark(bookingID: booking.id)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                }
            }
        }
    }
}
