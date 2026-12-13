import SwiftUI

/// The centred top of a coach's page: the initials in a large circle, the name with the headline under it, the
/// sports as chips, and for a coach who paused the reason the page offers no booking. Drawn from the coach, or
/// before the coach is read from what the opener knew of them: the name and the sports, with the headline's line
/// kept free under the name.
struct CoachHero: View {
    private let name: String
    /// The coach's own line under the name; `nil` until the coach is read.
    private let headline: String?
    private let types: [EventType]
    private let isPaused: Bool

    init(coach: Coach) {
        name = coach.shownName
        headline = coach.headline
        types = coach.types
        isPaused = !coach.listed
    }

    init(intro: CoachIntro) {
        name = intro.shownName
        headline = nil
        types = intro.types
        isPaused = false
    }

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            AvatarCircle(initials: name.initials, size: DesignTokens.Layout.coachHeroAvatar)
            title
            FlowLayout(centersRows: true) {
                ForEach(types, id: \.self) { type in
                    EventTypeChip(type: type).fixedSize()
                }
            }
            if isPaused {
                DetailStatusChip(text: AppBranding.Coaches.Page.paused)
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// The name over the headline. Until the coach is read a hidden copy with a one-line caption fixes the
    /// height, so the headline lands in room that was kept for it and nothing under the header moves.
    private var title: some View {
        ZStack(alignment: .top) {
            if headline == nil {
                DetailTitle(title: name, caption: AppBranding.lineHolder)
                    .hidden()
            }
            DetailTitle(title: name, caption: headline)
        }
    }
}

/// Three numbers: the rating (or "New"), how many reviews stand behind it and how many sessions the coach has
/// given. Side by side, each over its caption, while that fits; at the largest type sizes one under the other,
/// each beside its caption, so no number is ever shrunk or cut.
struct CoachStatsRow: View {
    let coach: Coach

    private typealias Copy = AppBranding.Coaches.Page

    var body: some View {
        GlassCard {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) {
                    column(Copy.ratingStat) { rating }
                    Divider()
                    column(Copy.reviewsStat) { Text(Self.number(coach.rating.count)) }
                    Divider()
                    column(Copy.sessionsStat) { Text(Self.number(coach.sessionCount)) }
                }
                .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    row(Copy.ratingStat) { rating }
                    row(Copy.reviewsStat) { Text(Self.number(coach.rating.count)) }
                    row(Copy.sessionsStat) { Text(Self.number(coach.sessionCount)) }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachStats)
    }

    /// One lit star before the average; a coach nobody reviewed reads "New".
    @ViewBuilder private var rating: some View {
        if let average = coach.rating.average {
            HStack(spacing: DesignTokens.Spacing.xs) {
                Image(systemName: DesignTokens.Symbols.star)
                    .font(.body)
                    .foregroundStyle(Color.lilyStar)
                    .accessibilityHidden(true)
                Text(RatingStars.text(average))
            }
        } else {
            Text(AppBranding.Coaches.Find.new)
        }
    }

    /// A number over its caption, read as one.
    private func column(_ caption: String, @ViewBuilder value: () -> some View) -> some View {
        VStack(spacing: DesignTokens.Spacing.xs) {
            self.value(value)
            self.caption(caption)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, DesignTokens.Spacing.xs)
        .accessibilityElement(children: .combine)
    }

    /// A caption with its number at the trailing edge, read as one.
    private func row(_ caption: String, @ViewBuilder value: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.md) {
            self.caption(caption)
            Spacer(minLength: 0)
            self.value(value)
        }
        .accessibilityElement(children: .combine)
    }

    private func value(@ViewBuilder _ value: () -> some View) -> some View {
        value()
            .font(.title2.weight(.semibold))
            .foregroundStyle(Color.lilyInk)
            .fixedSize()
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
            .fixedSize()
    }

    private static func number(_ value: Int) -> String {
        value.formatted(.number.locale(AppLocale.locale))
    }
}

/// What the coach offers, one row per offer: its name over its length, the price at the trailing edge, the
/// offer's packs under it, and under them all how it is paid, in a line that starts where the packs' lines do.
struct CoachPricesSection: View {
    let offers: [CoachOffer]
    /// What a pack's row offers the caller: nothing unless the screen says otherwise, so the row is a plain line.
    var packs = CoachPageOffer.none
    /// A pack's row was tapped.
    var onPack: (CoachOffer, OfferPack) -> Void = { _, _ in }

    var body: some View {
        DetailSection(title: AppBranding.Coaches.Page.prices) {
            GlassCard {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    ForEach(offers) { offer in
                        row(offer)
                        CoachOfferPackRows(offer: offer, offered: packs) { onPack(offer, $0) }
                        Divider()
                    }
                    CoachPriceNote(text: AppBranding.Coaches.Page.paidOnTheSpot, systemImage: DesignTokens.Symbols.price)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachPrices)
        }
    }

    /// The price at the trailing edge while the offer's name fits beside it on one line, under the length
    /// otherwise, so a long name or a large type size never squeezes the name into a column.
    private func row(_ offer: CoachOffer) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.md) {
                nameAndLength(of: offer)
                Spacer(minLength: DesignTokens.Spacing.sm)
                price(of: offer)
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                nameAndLength(of: offer)
                price(of: offer)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachOffer(offer.id))
    }

    private func nameAndLength(of offer: CoachOffer) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(offer.name)
                .font(LilyTheme.Fonts.itemTitle)
            Text(offer.lengthText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func price(of offer: CoachOffer) -> some View {
        Text(offer.priceText)
            .font(LilyTheme.Fonts.itemTitle)
            .monospacedDigit()
            .fixedSize()
    }
}

/// Where the coach works: the place with the meeting point and, when the user's position is known, how far it
/// is, then the map that hands the spot to Apple Maps, as an event's page has it.
struct CoachPlaceSection: View {
    let coach: Coach
    var distance: String?

    var body: some View {
        DetailSection(title: AppBranding.Events.Create.whereSection) {
            VStack(spacing: DesignTokens.Spacing.md) {
                CoachPlaceCard(coach: coach, distance: distance)
                EventLocationMap(location: coach.place,
                                 symbolName: coach.types.first?.symbolName ?? DesignTokens.Symbols.pickedLocation,
                                 identifier: AccessibilityIdentifiers.coachMap)
            }
        }
    }
}

/// The place in words: its name, under it where exactly the coach meets people there, when they said so, and
/// how far it is from the user, when that is known. A coach's page draws it over the map; the flow's last look
/// draws it alone.
struct CoachPlaceCard: View {
    let coach: Coach
    var distance: String?

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Label(coach.locationName, systemImage: DesignTokens.Symbols.location)
                if let meetingPoint = coach.meetingPoint?.nonBlankTrimmed {
                    MeetingPointLine(meetingPoint: meetingPoint)
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachPageMeetingPoint)
                }
                if let distance {
                    Label(AppBranding.Coaches.Page.fromYou(distance), systemImage: DesignTokens.Symbols.distance)
                        .foregroundStyle(.secondary)
                }
            }
            .labelStyle(.iconColumn)
        }
    }
}

/// Where exactly a coach meets people at a place, as a line under the place's name: the words beside a mark of
/// their own, read to VoiceOver with what they are, since the mark alone says it on screen.
struct MeetingPointLine: View {
    let meetingPoint: String

    var body: some View {
        Label(meetingPoint, systemImage: DesignTokens.Symbols.meetingPoint)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(AppBranding.Coaches.MeetingPoint.spoken(meetingPoint))
    }
}
