import SwiftUI

/// The top card of a session's page: the other person, opening their page (the coach's for the person who
/// booked, the profile of that person for the coach), with how the booking stands as a chip beside them; then
/// what was booked and when, as the cards say it, and that a priced session is paid on the spot, or, where its
/// price would stand, that it is taken from a pack. The times are the device's, and the card says so where the
/// coach's clock shows another.
struct SessionPageHeader: View {
    let booking: Booking
    /// The side the caller is on.
    let role: BookingRole
    /// The moment the day and the standing are worded against.
    let moment: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let format = SessionTimeFormat()
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
                        person
                        Spacer(minLength: DesignTokens.Spacing.sm)
                        // Beside the person the mark keeps its own width; under them it may take two lines.
                        status
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                        person
                        status
                    }
                }
                facts(format)
            }
        }
    }

    private var status: some View {
        SessionMark(booking: booking, now: moment)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionPageStatus)
    }

    /// Someone whose account is gone opens nothing.
    @ViewBuilder private var person: some View {
        let other = booking.counterpart(for: role)
        Group {
            if role == .coach {
                NavigationLink(value: UserProfileDestination(userId: other.id, displayName: other.name)) {
                    personLabel(other, caption: booking.clientLine())
                }
            } else {
                NavigationLink(value: CoachDestination(booking: booking)) {
                    personLabel(other, caption: nil)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(other.isDeleted)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.sessionPagePerson)
    }

    /// The initials beside the name, with a chevron after it as the link's cue; the initials stand over the name
    /// at the accessibility type sizes, where a column beside would leave it no width.
    private func personLabel(_ other: SessionCounterpart, caption: String?) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DesignTokens.Spacing.sm))
            : AnyLayout(HStackLayout(spacing: DesignTokens.Spacing.md))
        return layout {
            AvatarCircle(initials: other.name.initials, size: DesignTokens.Layout.avatarMedium)
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.xs) {
                    Text(other.name)
                        .font(LilyTheme.Fonts.itemTitle)
                    if !other.isDeleted {
                        Image(systemName: DesignTokens.Symbols.chevron)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                }
                if let caption {
                    Text(caption)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.leading)
        }
        .contentShape(.rect)
    }

    /// The offer with its length and price and the day with its hours, in the lines the cards have, with how a
    /// priced session is paid in a line of the same hand; a session taken from a pack is not paid by itself.
    private func facts(_ format: SessionTimeFormat) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            SessionFacts(booking: booking, moment: moment, format: format, showsPlace: false, reader: role)
            if !booking.offer.isFree, booking.packSessions == nil {
                Label(AppBranding.Coaches.Page.paidOnTheSpot, systemImage: DesignTokens.Symbols.price)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .labelStyle(.iconColumn)
            }
            if booking.startsOnAnotherClock(than: format.calendar.timeZone) {
                Text(AppBranding.Coaches.Schedule.zoneNote(format.zoneName))
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, DesignTokens.Spacing.xs)
            }
        }
    }
}
