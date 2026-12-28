import SwiftUI

/// The reviews on a coach's page: "Write a review" while the caller has a session with the coach to review, the
/// average with its distribution, the newest reviews, and the way to all of them. A coach nobody reviewed gets one
/// quiet line instead. The average is the coach's and draws at once; the reviews fade in under it when their
/// page answers.
struct CoachReviewsSection: View {
    let rating: CoachRating
    let reviews: [CoachReview]
    /// The first page answered; until then the cards' place stands empty.
    let hasLoaded: Bool
    /// Asks for the reviews again; set once the first page failed, when no request is out to wait for.
    var onRetry: (() -> Void)?
    /// Where "See all reviews" leads; `nil` while the page shows every review.
    let seeAll: CoachReviewsDestination?
    /// Opens the review of the caller's finished session; `nil` while there is none to review.
    var onWrite: (() -> Void)?
    /// Reports a review; answers `nil` for one the caller may not report (their own, or as a guest).
    var reportAction: (CoachReview) -> (() -> Void)? = { _ in nil }

    private typealias Copy = AppBranding.Coaches.Page

    var body: some View {
        DetailSection(title: Copy.reviews) {
            VStack(spacing: DesignTokens.Spacing.md) {
                if let onWrite {
                    Button(action: onWrite) {
                        Label(AppBranding.Coaches.Review.write, systemImage: DesignTokens.Symbols.writeReview)
                    }
                    .lilyGlassButton(labelColor: .lilyInk)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachWriteReview)
                }
                if rating.hasReviews {
                    CoachRatingSummary(rating: rating)
                    cards
                        .arrivalFade(on: arrival)
                } else {
                    GlassCard {
                        Text(AppBranding.Coaches.Find.noReviews)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachReviews)
    }

    /// Where the first page stands, as the cards' fade is keyed: awaited, answered, or failed with the retry out.
    private var arrival: ListState {
        ListState(isInitialLoad: onRetry == nil, isEmpty: !hasLoaded, loadFailed: onRetry != nil)
    }

    @ViewBuilder private var cards: some View {
        if hasLoaded {
            VStack(spacing: DesignTokens.Spacing.md) {
                ForEach(reviews) { review in
                    CoachReviewCard(review: review, onReport: reportAction(review))
                }
                if let seeAll {
                    ChevronLink(value: seeAll) {
                        Text(Copy.seeAllReviews(rating.count))
                            .font(LilyTheme.Fonts.caption)
                            .tappableLabel()
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachReviewsSeeAll)
                }
            }
        } else if let onRetry {
            Button(AppBranding.Groups.tryAgain, action: onRetry)
                .lilyTextButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.coachReviewsRetry)
        } else {
            LoadingSpace()
                .padding(.vertical, DesignTokens.Spacing.lg)
        }
    }
}

/// A rating at a glance: the average large, its stars and the count under it, and beside them one thin bar per
/// number of stars, five first.
struct CoachRatingSummary: View {
    let rating: CoachRating

    var body: some View {
        GlassCard {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: DesignTokens.Spacing.xl) {
                    average
                    distribution
                }
                VStack(spacing: DesignTokens.Spacing.lg) {
                    average
                    distribution
                }
            }
        }
    }

    private var average: some View {
        VStack(spacing: DesignTokens.Spacing.xs) {
            Text(RatingStars.text(rating.average ?? 0))
                .font(.system(size: DesignTokens.Typography.ratingAverageSize, weight: .bold))
                .tracking(DesignTokens.Typography.titleTracking)
            RatingStars(rating: rating.average ?? 0, font: .footnote)
            Text(AppBranding.Coaches.Page.reviewCount(rating.count))
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
        }
        .fixedSize()
    }

    private var distribution: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            ForEach(AppConfig.Coaches.starsRange.reversed(), id: \.self) { stars in
                bar(stars: stars)
            }
        }
        .frame(minWidth: DesignTokens.Layout.avatarSize)
    }

    /// The share of the reviews that gave this many stars, in ink over a faint track, between the number of stars
    /// and the count.
    private func bar(stars: Int) -> some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Text(stars.formatted(.number.locale(AppLocale.locale)))
                .frame(minWidth: DesignTokens.Layout.ratingBarLabelWidth)
            Capsule()
                .fill(Color.lilyInk.opacity(DesignTokens.Opacity.capacityTrack))
                .overlay(alignment: .leading) {
                    GeometryReader { geometry in
                        Capsule()
                            .fill(Color.lilyInk.opacity(DesignTokens.Opacity.ratingBarFill))
                            .frame(width: geometry.size.width * rating.share(of: stars))
                    }
                }
                .frame(height: DesignTokens.Layout.ratingBarHeight)
            Text(count(of: stars).formatted(.number.locale(AppLocale.locale)))
                .frame(minWidth: DesignTokens.Layout.ratingBarCountWidth, alignment: .trailing)
        }
        .font(.caption2.weight(.medium))
        .monospacedDigit()
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }

    private func count(of stars: Int) -> Int {
        rating.distribution.indices.contains(stars - 1) ? rating.distribution[stars - 1] : 0
    }
}

/// One review: who wrote it and when, the stars, the text and the quick tags. A long press offers Report where the
/// caller may report it.
struct CoachReviewCard: View {
    let review: CoachReview
    /// `nil` for a review the caller may not report: the card then has no menu.
    var onReport: (() -> Void)?

    private var author: String { Tombstone.displayName(review.authorName, deleted: review.authorDeleted) }

    /// The menu is attached only when it offers something: an empty one would still open on a long press.
    var body: some View {
        if let onReport {
            card.contextMenu {
                Button(AppBranding.Coaches.Review.report, systemImage: DesignTokens.Symbols.report, action: onReport)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachReviewReport)
            }
        } else {
            card
        }
    }

    private var card: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                header
                if let text = review.text {
                    Text(text)
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !review.shownTags.isEmpty {
                    FlowLayout {
                        ForEach(review.shownTags, id: \.self) { tag in
                            Text(tag.displayName)
                                .foregroundStyle(.secondary)
                                .lilyChip()
                                .fixedSize()
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachReview(review.id))
    }

    /// The author and the day with the stars at the trailing edge; where that is too wide the stars go under
    /// them, and at the largest type sizes the day goes under the name as well, so nothing wraps mid-date.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignTokens.Spacing.sm) {
                avatar
                name
                day
                Spacer(minLength: DesignTokens.Spacing.sm)
                stars
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    avatar
                    name
                    day
                }
                stars
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    avatar
                    name
                }
                day
                stars
            }
        }
    }

    private var avatar: some View {
        AvatarCircle(initials: author.initials, size: DesignTokens.Layout.avatarSmall)
    }

    private var name: some View {
        Text(author)
            .font(LilyTheme.Fonts.itemTitle)
    }

    private var day: some View {
        Text(review.createdAt.formatted(LilyTheme.DateStyles.date))
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
    }

    private var stars: some View {
        RatingStars(rating: Double(review.stars), font: .footnote)
    }
}
