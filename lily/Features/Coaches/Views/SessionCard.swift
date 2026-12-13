import SwiftUI

/// One booking in My sessions: the coach's initials beside their name, what was booked, when and where
/// (`SessionFacts`), a new time while one stands for it, and under them whatever the section offers. The lines
/// open the session's own page, handing over the booking for its first frame; the circle beside them opens the
/// conversation with the coach.
struct SessionCard<Actions: View>: View {
    let booking: Booking
    /// The moment the day is worded against ("Tomorrow").
    let moment: Date
    /// Opens the conversation with the coach; `nil` where none can be offered.
    var onMessage: (() async -> Void)?
    @ViewBuilder let actions: () -> Actions
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                NavigationLink(value: SessionDestination(booking: booking, role: .booker)) {
                    InitialsBeside(name: booking.shownCoachName) { lines }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.sessionOpen(booking.id))
                // The circle ends the last row, as on the coach's cards, so the lines keep the card's width.
                HStack(alignment: .center, spacing: DesignTokens.Spacing.sm) {
                    actions()
                        .environment(\.sessionActionsInset, typeSize.sessionActionsInset)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let onMessage {
                        message(onMessage)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.sessionRow(booking.id))
    }

    /// The circle keeps its look while the conversation opens; a second tap is dropped by whoever opens it.
    private func message(_ open: @escaping () async -> Void) -> some View {
        AsyncButton(action: open, label: { Image(systemName: DesignTokens.Symbols.chat) })
            .lilyGlassIconButton(controlSize: .regular)
            .accessibilityLabel(AppBranding.People.message)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionMessage(booking.id))
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(booking.shownCoachName)
                .font(LilyTheme.Fonts.itemTitle)
            SessionFacts(booking: booking,
                         moment: moment,
                         format: SessionTimeFormat(),
                         showsPlace: true,
                         proposalReader: .booker)
        }
        .multilineTextAlignment(.leading)
    }
}

/// What a booking is about, on either side's card: the offer with its length and price, so two sessions with one
/// coach on one day are told apart, the day with the hours, the place where the card has room for it, and on a
/// card of the lists the line about a new time that stands for the session. A session taken from a pack says so
/// where its price would stand, in the words of the side that reads it.
struct SessionFacts: View {
    let booking: Booking
    let moment: Date
    let format: SessionTimeFormat
    let showsPlace: Bool
    /// The side a card of the lists is read from, which then says when a new time is proposed; `nil` where the
    /// screen says so itself.
    var proposalReader: BookingRole?
    /// The side the facts are worded for, where it is not the lists' reader; `nil` is that reader, else the
    /// person who booked.
    var reader: BookingRole?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Label(booking.offerFact, systemImage: DesignTokens.Symbols.coachOffers)
            if let pack = booking.packLine(for: reader ?? proposalReader ?? .booker) {
                Label(pack, systemImage: DesignTokens.Symbols.playerPack)
            }
            Label(format.session(from: booking.startsAt, to: booking.endsAt, relativeTo: moment),
                  systemImage: DesignTokens.Symbols.time)
            if showsPlace {
                Label(booking.locationName, systemImage: DesignTokens.Symbols.location)
            }
            if let proposalReader {
                SessionProposalLine(booking: booking, role: proposalReader, moment: moment, format: format)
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

extension DynamicTypeSize {
    /// The inset of a card's last row whose lines have the initials beside them: under the lines, not under
    /// the initials, which stand over the lines at the accessibility type sizes.
    var sessionActionsInset: CGFloat {
        isAccessibilitySize ? 0 : DesignTokens.Layout.avatarMedium + DesignTokens.Spacing.md
    }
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

extension SessionMark {
    /// How `booking` stands at `now`, in one chip: what became of one that is over, else its status, with the tick
    /// on a confirmed session still ahead.
    init(booking: Booking, now: Date) {
        let isOver = booking.isOver(now: now)
        self.init(text: isOver ? booking.standing(now: now) : booking.status.displayName,
                  isConfirmed: !isOver && booking.status == .approved)
    }
}
