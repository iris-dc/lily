import SwiftUI

/// One request on the Coaching pane: who asks (their initials and name, opening their profile, and whether the
/// coach has had them before), what for, when and where (`SessionFacts`), another time the coach proposed for
/// it, their note and how long ago they asked, all of which open the session's page; under those Approve, which
/// leads on to the invitation's sheet, Decline and the chat circle that opens the conversation with them.
struct CoachingRequestCard: View {
    let booking: Booking
    /// The moment the day and the request's age are worded against.
    let moment: Date
    /// The pane's wording of days and times, on the coach's own clock.
    let format: SessionTimeFormat
    let viewModel: CoachingDashboardViewModel

    private typealias Copy = AppBranding.Coaches.Dashboard

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                CoachingPersonHeader(booking: booking, caption: booking.clientLine(format: format))
                CoachingSessionLink(booking: booking) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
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
                }
                actions
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingRequest(booking.id))
    }

    /// The two answers side by side with the chat at the trailing edge; the chat under them where they do not fit.
    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignTokens.Spacing.md) {
                answers
                Spacer(minLength: DesignTokens.Spacing.sm)
                CoachingChatButton(booking: booking, viewModel: viewModel)
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                answers
                CoachingChatButton(booking: booking, viewModel: viewModel)
            }
        }
        .padding(.top, DesignTokens.Spacing.xs)
    }

    /// The buttons stay as they are while an answer is out; the view model drops a second tap. Approve raises
    /// the invitation's sheet, and approves at once for someone who cannot be written to.
    @ViewBuilder private var answers: some View {
        AsyncButton(Copy.approve) { await viewModel.askToApprove(booking) }
            .lilyProminentButton(sizing: .fitted, controlSize: .regular)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingApprove(booking.id))
        Button(Copy.decline) { viewModel.askToDecline(booking) }
            .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingDecline(booking.id))
    }
}

/// One confirmed session on the Coaching pane: who comes, opening their profile; what for, when and where and
/// a new time while one stands for it, which open the session's page; then the Confirmed mark, the cancel while
/// the session has not begun, and the chat circle.
struct CoachingSessionCard: View {
    let booking: Booking
    let moment: Date
    let format: SessionTimeFormat
    let viewModel: CoachingDashboardViewModel

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                CoachingPersonHeader(booking: booking, caption: nil)
                CoachingSessionLink(booking: booking) {
                    SessionFacts(booking: booking,
                                 moment: moment,
                                 format: format,
                                 showsPlace: true,
                                 proposalReader: .coach)
                }
                SessionActionRow {
                    SessionMark(text: booking.status.displayName, isConfirmed: true)
                } action: {
                    HStack(spacing: DesignTokens.Spacing.md) {
                        if booking.canCancel(now: moment) {
                            Button(AppBranding.Coaches.Sessions.cancelSession) { viewModel.askToCancel(booking) }
                                .lilyTextButton(font: LilyTheme.Fonts.caption)
                                .accessibilityIdentifier(AccessibilityIdentifiers.coachingCancel(booking.id))
                        }
                        CoachingChatButton(booking: booking, viewModel: viewModel)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingSession(booking.id))
    }
}

/// The part of a card on the Coaching pane that opens the session's page: everything between the person's
/// header, which opens their profile, and the card's buttons.
struct CoachingSessionLink<Label: View>: View {
    let booking: Booking
    @ViewBuilder let label: () -> Label

    var body: some View {
        NavigationLink(value: SessionDestination(booking: booking, role: .coach)) {
            label()
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingOpen(booking.id))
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
            AsyncButton(action: open, label: { Image(systemName: DesignTokens.Symbols.chat) })
                .lilyGlassIconButton(controlSize: .regular)
                .accessibilityLabel(AppBranding.People.message)
                .accessibilityIdentifier(identifier)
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
/// line under it, the whole of it opening the person's profile. Someone whose account is gone opens nothing.
struct CoachingPersonHeader: View {
    let person: SessionCounterpart
    let caption: String?
    let identifier: String

    var body: some View {
        NavigationLink(value: UserProfileDestination(userId: person.id, displayName: person.name)) {
            InitialsBeside(name: person.name, alignment: .center) { lines }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(person.isDeleted)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }

    private var lines: some View {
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
}

extension CoachingPersonHeader {
    /// Who a booking is with: the person who booked.
    init(booking: Booking, caption: String?) {
        self.init(person: booking.counterpart(for: .coach),
                  caption: caption,
                  identifier: AccessibilityIdentifiers.coachingPerson(booking.id))
    }
}
