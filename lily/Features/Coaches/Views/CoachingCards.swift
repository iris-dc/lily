import SwiftUI

/// One request on the Coaching pane: who asks (their initials and name, and whether the coach has had them
/// before), what for, when and where (`SessionFacts`), another time the coach proposed for it, their note and
/// how long ago they asked; under those Approve, the card's call to action, which leads on to the invitation's
/// sheet, Decline, and at the row's end the circle that opens the conversation with them. A tap anywhere else on
/// the card opens the session's page (`SessionOpenCard`), where the way to the person's profile is.
struct CoachingRequestCard: View {
    let booking: Booking
    /// The moment the day and the request's age are worded against.
    let moment: Date
    /// The pane's wording of days and times, on the coach's own clock.
    let format: SessionTimeFormat
    let viewModel: CoachingDashboardViewModel

    private typealias Copy = AppBranding.Coaches.Dashboard

    var body: some View {
        SessionOpenCard(identifier: AccessibilityIdentifiers.coachingRequest(booking.id),
                        openIdentifier: AccessibilityIdentifiers.coachingOpen(booking.id),
                        onOpen: open) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                CoachingPersonHeader(person: booking.counterpart(for: .coach), caption: booking.clientLine(format: format))
                SessionFacts(booking: booking,
                             moment: moment,
                             format: format,
                             showsPlace: true,
                             proposalReader: .coach)
                if let note = booking.note?.nonBlankTrimmed {
                    Text(Copy.quoted(note))
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(Copy.asked(format.ago(booking.createdAt, relativeTo: moment)))
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
            }
        } actions: {
            CardButtonsRow {
                answers
            }
        } chat: {
            CoachingChatButton(booking: booking, viewModel: viewModel)
        }
    }

    private func open() {
        viewModel.open(booking)
    }

    /// The buttons stay as they are while an answer is out; the view model drops a second tap. Approve raises
    /// the invitation's sheet, and approves at once for someone who cannot be written to.
    @ViewBuilder private var answers: some View {
        AsyncButton(Copy.approve) { await viewModel.askToApprove(booking) }
            .lilyCardButton(.primary)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingApprove(booking.id))
        Button(Copy.decline) { viewModel.askToDecline(booking) }
            .lilyCardButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingDecline(booking.id))
    }
}

/// One confirmed session on the Coaching pane: who comes, what for, when and where and a new time while one
/// stands for it; then the Confirmed mark, the cancel while the session has not begun, and the chat circle. A
/// tap anywhere else on the card opens the session's page, where the way to the person's profile is.
struct CoachingSessionCard: View {
    let booking: Booking
    let moment: Date
    let format: SessionTimeFormat
    let viewModel: CoachingDashboardViewModel

    var body: some View {
        SessionOpenCard(identifier: AccessibilityIdentifiers.coachingSession(booking.id),
                        openIdentifier: AccessibilityIdentifiers.coachingOpen(booking.id),
                        onOpen: open) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                CoachingPersonHeader(person: booking.counterpart(for: .coach), caption: nil)
                SessionFacts(booking: booking,
                             moment: moment,
                             format: format,
                             showsPlace: true,
                             proposalReader: .coach)
            }
        } actions: {
            SessionActionRow {
                SessionMark(booking: booking, now: moment)
            } action: {
                if booking.canCancel(now: moment) {
                    Button(AppBranding.Coaches.Sessions.cancelSession) { viewModel.askToCancel(booking) }
                        .lilyCardButton()
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachingCancel(booking.id))
                }
            }
        } chat: {
            CoachingChatButton(booking: booking, viewModel: viewModel)
        }
    }

    private func open() {
        viewModel.open(booking)
    }
}

/// The chat circle of a card on the Coaching pane: opens the conversation with the person the card is about,
/// whoever booked a session or asked for a pack, through the pane's one way to a conversation. Nothing where
/// none is offered: a build without chat, someone whose account is gone.
struct CoachingChatButton: View {
    let isOffered: Bool
    let identifier: String
    let open: () async -> Void

    var body: some View {
        if isOffered {
            CardChatButton(identifier: identifier, open: open)
        }
    }
}

extension CoachingChatButton {
    /// The conversation with whoever booked `booking`.
    init(booking: Booking, viewModel: CoachingDashboardViewModel) {
        self.init(isOffered: viewModel.offersChat(for: booking),
                  identifier: AccessibilityIdentifiers.coachingChat(booking.id),
                  open: { await viewModel.openChat(with: booking) })
    }

    /// The conversation with the person who asked for a pack, who has no booking to open it from.
    init(packRequest row: CoachingPackRow, viewModel: CoachingDashboardViewModel) {
        self.init(isOffered: viewModel.offersChat(with: row.client),
                  identifier: AccessibilityIdentifiers.coachingPackChat(row.id),
                  open: { await viewModel.openChat(with: row.client) })
    }
}

/// Who a card of the Coaching pane is about, on the coach's side: the initials beside the name and an optional
/// line under it. It leads nowhere by itself: a session's card opens the session's page, where the person's
/// profile is one tap further, and a pack's card, which has no page, makes it the way to that profile.
struct CoachingPersonHeader: View {
    let person: SessionCounterpart
    let caption: String?

    var body: some View {
        InitialsBeside(name: person.name, alignment: .center) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(person.name)
                    .font(LilyTheme.Fonts.itemTitle)
                if let caption {
                    Text(caption)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
