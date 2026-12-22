import SwiftUI

/// A coach on Find: who they are (their photo or their initials, the name, the headline, the rating), what they coach and from what
/// price, and when and how far: the next free start and the distance.
struct CoachCard: View {
    let coach: Coach
    var distance: String?
    /// The moment the next free start is worded against.
    var now: Date = .now
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The avatar beside the text, or over it at the accessibility sizes, where a column beside a fixed circle
    /// would hold two words a line.
    private var header: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DesignTokens.Spacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: DesignTokens.Spacing.md))
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                header {
                    AvatarCircle(initials: coach.shownName.initials,
                                 size: DesignTokens.Layout.coachCardAvatar,
                                 photo: coach.avatar)
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                        Text(coach.shownName)
                            .font(LilyTheme.Fonts.cardTitle)
                        Text(coach.headline)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        CoachRatingLine(rating: coach.rating)
                    }
                }
                FlowLayout {
                    ForEach(coach.types, id: \.self) { type in
                        EventTypeChip(type: type).fixedSize()
                    }
                    if let price = coach.priceLine {
                        Text(price).lilyChip().fixedSize()
                    }
                }
                facts
            }
        }
    }

    /// The next free start with the distance beside it, or under it where the two do not fit one line.
    private var facts: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignTokens.Spacing.sm) {
                nextFree
                Spacer(minLength: DesignTokens.Spacing.sm)
                distanceLabel
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                nextFree
                distanceLabel
            }
        }
        .font(.subheadline)
    }

    /// The accent stays on the glyph, the mark beside the ink.
    private var nextFree: some View {
        Label {
            Text(coach.nextFreeLine(now: now))
                .foregroundStyle(Color.lilyInk)
        } icon: {
            Image(systemName: DesignTokens.Symbols.game)
                .foregroundStyle(Color.lilyAccent)
        }
    }

    @ViewBuilder private var distanceLabel: some View {
        if let distance {
            Label(distance, systemImage: DesignTokens.Symbols.distance)
                .foregroundStyle(.secondary)
        }
    }
}

/// A coach's rating in a line: the stars with the average and the count, or "New" for a coach nobody reviewed yet.
struct CoachRatingLine: View {
    let rating: CoachRating

    var body: some View {
        if let average = rating.average {
            RatingLine(average: average, count: rating.count)
        } else {
            HStack(spacing: DesignTokens.Spacing.sm) {
                Text(AppBranding.Coaches.Find.new)
                    .foregroundStyle(Color.lilyInk)
                Text(AppBranding.Coaches.Find.noReviews)
                    .foregroundStyle(.secondary)
            }
            .font(LilyTheme.Fonts.caption)
        }
    }
}

#Preview {
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.md) {
            ForEach([MockCoachFixtures.martaID, MockCoachFixtures.danielID].compactMap { coaches[$0] }) { coach in
                CoachCard(coach: coach, distance: "1.2 km")
            }
        }
        .padding()
    }
}
