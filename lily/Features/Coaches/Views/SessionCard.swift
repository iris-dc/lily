import SwiftUI

/// One booking in My sessions: the coach's initials beside their name, what was booked, when and where
/// (`SessionFacts`), a new time while one stands for it, and under them whatever the section offers. A tap
/// anywhere on the card opens the session's own page (`SessionOpenCard`), where the way to the coach is; the
/// circle that ends its last row opens the conversation with the coach.
struct SessionCard<Actions: View>: View {
    let booking: Booking
    /// The moment the day is worded against ("Tomorrow").
    let moment: Date
    /// Opens the session's own page.
    let onOpen: () -> Void
    /// Opens the conversation with the coach; `nil` where none can be offered.
    var onMessage: (() async -> Void)?
    @ViewBuilder let actions: () -> Actions

    var body: some View {
        SessionOpenCard(identifier: AccessibilityIdentifiers.sessionRow(booking.id),
                        openIdentifier: AccessibilityIdentifiers.sessionOpen(booking.id),
                        onOpen: onOpen) {
            InitialsBeside(name: booking.shownCoachName) { lines }
        } actions: {
            actions()
        } chat: {
            if let onMessage {
                CardChatButton(identifier: AccessibilityIdentifiers.sessionMessage(booking.id), open: onMessage)
            }
        }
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
/// coach on one day are told apart, the day with the hours, the place where the card has room for it (the venue,
/// or that the place is to be agreed while a session without one can still take place), and on a card of the
/// lists the line about a new time that stands for the session. A session taken from a pack says so where its
/// price would stand, in the words of the side that reads it.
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
            if showsPlace, let place = booking.placeLine(now: moment) {
                Label(place, systemImage: DesignTokens.Symbols.location)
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

/// A card's last row: how the booking stands at its leading edge, which is the card's content edge on every
/// card, and the one thing to do at its trailing edge. Where the two do not fit side by side (a longer
/// language), and always at the accessibility type sizes, the mark takes a row of its own over the action, a
/// gap of the row's own between them (`cardControlStackGap`: either may be a button, which brings no room with
/// it), so a mark has the card's whole width before it goes on to a second line and never breaks in a word for
/// want of room.
struct SessionActionRow<Mark: View, Action: View>: View {
    @ViewBuilder let mark: () -> Mark
    @ViewBuilder let action: () -> Action
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            stack
        } else {
            ViewThatFits(in: .horizontal) {
                row
                stack
            }
        }
    }

    /// Side by side the leading part keeps its own width, so the row is taken only where it fits whole.
    private var row: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            mark()
                .fixedSize(horizontal: true, vertical: false)
            Spacer(minLength: DesignTokens.Spacing.sm)
            action()
        }
    }

    private var stack: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Layout.cardControlStackGap) {
            mark()
            action()
        }
    }
}

/// How a booking or a pack stands, as a mark: its glyph and its word in the caption font inside a hairline
/// capsule (`lilyOutlinedMark()`), lower than any button of a card, so nothing about it asks to be pressed. The
/// accent is on the tick of what is confirmed; every other glyph is as quiet as the word. One element to
/// assistive technology, which reads the word and finds the mark where its outline is drawn.
struct SessionMark: View {
    let standing: SessionStanding

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.xs) {
            if let symbolName = standing.signal.symbolName {
                Image(systemName: symbolName)
                    .fontWeight(.semibold)
                    .foregroundStyle(glyphStyle)
                    .accessibilityHidden(true)
            }
            Text(standing.text)
                .foregroundStyle(.secondary)
        }
        .lilyOutlinedMark()
        .accessibilityElement(children: .combine)
    }

    private var glyphStyle: AnyShapeStyle {
        standing.signal == .confirmed ? AnyShapeStyle(Color.lilyAccent) : AnyShapeStyle(.secondary)
    }
}

extension SessionMark {
    /// A status in words alone, or with the tick of what is confirmed.
    init(text: String, isConfirmed: Bool = false) {
        self.init(standing: SessionStanding(text: text, signal: isConfirmed ? .confirmed : .unnamed))
    }

    /// How `booking` stands at `now`.
    init(booking: Booking, now: Date) {
        self.init(standing: SessionStanding(booking: booking, now: now))
    }
}

private extension SessionStanding.Signal {
    /// The glyph before the word; none for a status this build cannot name.
    var symbolName: String? {
        switch self {
        case .confirmed: DesignTokens.Symbols.chosen
        case .waiting: DesignTokens.Symbols.markWaiting
        case .finished: DesignTokens.Symbols.markFinished
        case .calledOff: DesignTokens.Symbols.markCalledOff
        case .unnamed: nil
        }
    }
}
