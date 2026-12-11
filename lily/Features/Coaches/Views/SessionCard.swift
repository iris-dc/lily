import SwiftUI

/// One booking in My sessions: the coach's initials beside their name, what was booked, when and where
/// (`SessionFacts`), and under them whatever the section offers. The lines open the coach's page, handing over
/// what the booking knows of the coach for its header; a coach whose account is gone has none.
struct SessionCard<Actions: View>: View {
    let booking: Booking
    /// The moment the day is worded against ("Tomorrow").
    let moment: Date
    @ViewBuilder let actions: () -> Actions
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                NavigationLink(value: CoachDestination(booking: booking)) {
                    header
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(booking.isCoachDeleted)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.sessionOpen(booking.id))
                actions()
                    .environment(\.sessionActionsInset, actionsInset)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.sessionRow(booking.id))
    }

    /// The initials beside the lines; over them at the accessibility type sizes, where a column beside would
    /// leave the lines no width.
    @ViewBuilder private var header: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                avatar
                lines
            }
        } else {
            HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
                avatar
                lines
            }
        }
    }

    /// Under the lines, not under the initials.
    private var actionsInset: CGFloat {
        typeSize.isAccessibilitySize ? 0 : DesignTokens.Layout.avatarMedium + DesignTokens.Spacing.md
    }

    private var avatar: some View {
        AvatarCircle(initials: booking.shownCoachName.initials, size: DesignTokens.Layout.avatarMedium)
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(booking.shownCoachName)
                .font(LilyTheme.Fonts.itemTitle)
            SessionFacts(booking: booking, moment: moment, format: SessionTimeFormat(), showsPlace: true)
        }
        .multilineTextAlignment(.leading)
    }
}

/// What a booking is about, on either side's card: the offer with its length and price, so two sessions with one
/// coach on one day are told apart, the day with the hours, and the place where the card has room for it.
struct SessionFacts: View {
    let booking: Booking
    let moment: Date
    let format: SessionTimeFormat
    let showsPlace: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Label(booking.offerLine, systemImage: DesignTokens.Symbols.coachOffers)
            Label(format.session(from: booking.startsAt, to: booking.endsAt, relativeTo: moment),
                  systemImage: DesignTokens.Symbols.time)
            if showsPlace {
                Label(booking.locationName, systemImage: DesignTokens.Symbols.location)
            }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .labelStyle(.iconColumn)
        .multilineTextAlignment(.leading)
    }
}

/// A card's last row: how the booking stands at its leading edge and the one thing to do at its trailing edge.
/// It stands under the card's lines, inset past the initials; where the two do not fit side by side there (a
/// longer language), the row takes the card's whole width before the two go under each other.
struct SessionActionRow<Mark: View, Action: View>: View {
    @ViewBuilder let mark: () -> Mark
    @ViewBuilder let action: () -> Action
    @Environment(\.sessionActionsInset) private var inset

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row.padding(.leading, inset)
            row
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                mark()
                action()
            }
            .padding(.leading, inset)
        }
    }

    private var row: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            mark()
            Spacer(minLength: DesignTokens.Spacing.sm)
            action()
        }
    }
}

extension EnvironmentValues {
    /// How far a session card's last row stands in from the card's edge: past the initials, under the lines.
    @Entry var sessionActionsInset: CGFloat = 0
}

/// How a booking stands, as a quiet chip: the word in the secondary colour, with the accent on a tick for a
/// confirmed session.
struct SessionMark: View {
    let text: String
    var isConfirmed = false

    var body: some View {
        Label {
            Text(text)
                .foregroundStyle(.secondary)
        } icon: {
            if isConfirmed {
                Image(systemName: DesignTokens.Symbols.chosen)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.lilyAccent)
                    .accessibilityHidden(true)
            }
        }
        .lilyChip()
        .fixedSize()
    }
}
