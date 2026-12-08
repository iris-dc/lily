import SwiftUI

/// One request on the Coaching pane: who asks (their initials and name, opening their profile, and whether the
/// coach has had them before), what for, when and where (`SessionFacts`), their note and how long ago they
/// asked; under those Approve, Decline and the chat circle that opens the conversation with them.
struct CoachingRequestCard: View {
    let booking: Booking
    /// The moment the day and the request's age are worded against.
    let moment: Date
    let viewModel: CoachingDashboardViewModel

    private typealias Copy = AppBranding.Coaches.Dashboard

    var body: some View {
        let format = SessionTimeFormat()
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                CoachingPersonHeader(booking: booking, caption: booking.clientLine(format: format))
                SessionFacts(booking: booking, moment: moment, format: format, showsPlace: true)
                if let note = booking.note?.nonBlankTrimmed {
                    Text(AppBranding.Coaches.Dashboard.quoted(note))
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(Copy.asked(format.ago(booking.createdAt, relativeTo: moment)))
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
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
                chat
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                answers
                chat
            }
        }
        .padding(.top, DesignTokens.Spacing.xs)
    }

    /// The buttons stay as they are while an answer is out; the view model drops a second tap.
    @ViewBuilder private var answers: some View {
        AsyncButton(Copy.approve) { await viewModel.approve(booking) }
            .lilyProminentButton(sizing: .fitted, controlSize: .regular)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingApprove(booking.id))
        Button(Copy.decline) { viewModel.askToDecline(booking) }
            .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingDecline(booking.id))
    }

    /// Nothing in a build without chat.
    @ViewBuilder private var chat: some View {
        if viewModel.offersChat {
            AsyncButton(action: { await viewModel.openChat(with: booking) },
                        label: { Image(systemName: DesignTokens.Symbols.chat) })
                .lilyGlassIconButton(controlSize: .regular)
                .disabled(booking.isBookerDeleted)
                .accessibilityLabel(AppBranding.People.message)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachingChat(booking.id))
        }
    }
}

/// One confirmed session on the Coaching pane: who comes, what for and when, the Confirmed mark, and the cancel
/// while the session has not begun.
struct CoachingSessionCard: View {
    let booking: Booking
    let moment: Date
    let viewModel: CoachingDashboardViewModel

    var body: some View {
        let format = SessionTimeFormat()
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                CoachingPersonHeader(booking: booking, caption: nil)
                SessionFacts(booking: booking, moment: moment, format: format, showsPlace: false)
                SessionActionRow {
                    SessionMark(text: booking.status.displayName, isConfirmed: true)
                } action: {
                    if booking.canCancel(now: moment) {
                        Button(AppBranding.Coaches.Sessions.cancelSession) { viewModel.askToCancel(booking) }
                            .lilyTextButton(font: LilyTheme.Fonts.caption)
                            .accessibilityIdentifier(AccessibilityIdentifiers.coachingCancel(booking.id))
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingSession(booking.id))
    }
}

/// Who a booking is with, on the coach's side: the initials beside the name and an optional line under it, the
/// whole of it opening the person's profile. Someone whose account is gone opens nothing. The initials stand over
/// the lines at the accessibility type sizes, where a column beside would leave the name no width.
struct CoachingPersonHeader: View {
    let booking: Booking
    let caption: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationLink(value: UserProfileDestination(userId: booking.bookerId, displayName: booking.shownBookerName)) {
            layout
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(booking.isBookerDeleted)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingPerson(booking.id))
    }

    @ViewBuilder private var layout: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                avatar
                lines
            }
        } else {
            HStack(spacing: DesignTokens.Spacing.md) {
                avatar
                lines
            }
        }
    }

    private var avatar: some View {
        AvatarCircle(initials: booking.shownBookerName.initials, size: DesignTokens.Layout.avatarMedium)
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(booking.shownBookerName)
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
