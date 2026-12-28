import SwiftUI

/// The centred top of a coach's page: their photo or their initials in a large circle, the name with the headline
/// under it, the sports as chips, and for a coach who paused the reason the page offers no booking. Over a cover
/// the circle stands lower, across the cover's lower edge, and wears a ring in the page's colour. Drawn from the coach, or
/// before the coach is read from what the opener knew of them: the name and the sports, with the headline's line
/// kept free under the name.
struct CoachHero: View {
    private let name: String
    /// The coach's own line under the name; `nil` until the coach is read.
    private let headline: String?
    private let types: [EventType]
    private let isPaused: Bool
    private let avatar: RemotePhoto?
    /// Whether a cover stands behind the top of the page.
    private let hasCover: Bool
    /// What a hold on the circle offers: reporting the photo in it, for whom the page allows it.
    private var onReportPhoto: (() -> Void)?

    init(coach: Coach) {
        name = coach.displayName
        headline = coach.headline
        types = coach.types
        isPaused = !coach.listed
        avatar = coach.avatar
        hasCover = !coach.photos.isEmpty
    }

    init(intro: CoachIntro) {
        name = intro.shownName
        headline = nil
        types = intro.types
        isPaused = false
        avatar = nil
        hasCover = false
    }

    /// The hero whose circle can be held to report the photo in it; `nil` offers nothing.
    func reportingPhoto(_ action: (() -> Void)?) -> CoachHero {
        var copy = self
        copy.onReportPhoto = action
        return copy
    }

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            AvatarCircle(initials: name.initials, size: DesignTokens.Layout.coachHeroAvatar, photo: avatar)
                .modifier(ReportablePhoto(onReport: onReportPhoto))
                .background {
                    if hasCover {
                        Circle()
                            .fill(Color.lilySurface)
                            .padding(-DesignTokens.Layout.coachCoverRing)
                    }
                }
                .padding(.top, hasCover ? DesignTokens.Layout.coachCoverHeight - DesignTokens.Layout.coachCoverOverlap : 0)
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

/// A hold on a person's circle offers to report the photo in it. The circle is silent to VoiceOver on its own, so
/// with a report on offer it becomes an element that names the photo and carries the report as its action.
private struct ReportablePhoto: ViewModifier {
    let onReport: (() -> Void)?

    func body(content: Content) -> some View {
        if let onReport {
            content
                .contentShape(.contextMenuPreview, Circle())
                .contextMenu {
                    Button(AppBranding.Photos.report, systemImage: DesignTokens.Symbols.report, action: onReport)
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachPageAvatarReport)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(AppBranding.Photos.title)
                .accessibilityAddTraits(.isImage)
                .accessibilityAction(named: AppBranding.Photos.report, onReport)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachPageAvatar)
        } else {
            content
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
