import SwiftUI

/// Where the coach works: the venue with the meeting point and, when the user's position is known, how far it
/// is, then the map that hands the venue to Apple Maps, as an event's page has it. A coach without a venue has
/// the words alone: a pin at the centre of their area would send people to a place nobody is at.
struct CoachPlaceSection: View {
    let coach: Coach
    /// Roughly where a coach without a venue works ("Around Gdańsk"); `nil` until the reader's device named it.
    var area: String?
    var distance: String?

    var body: some View {
        DetailSection(title: AppBranding.Events.Create.whereSection) {
            VStack(spacing: DesignTokens.Spacing.md) {
                CoachPlaceCard(coach: coach, area: area, distance: distance)
                if let venue = coach.venue {
                    EventLocationMap(location: venue,
                                     symbolName: coach.types.first?.symbolName ?? DesignTokens.Symbols.pickedLocation,
                                     identifier: AccessibilityIdentifiers.coachMap)
                }
            }
        }
    }
}

/// The place in words: the venue's name, under it where exactly the coach meets people there, when they said
/// so, or for a coach without a venue one quiet line that the place is to be agreed, under roughly where
/// they work once that has a name; then how far the coach is from the user, when that is known. A coach's page
/// draws it over the map; the flow's last look draws it alone.
struct CoachPlaceCard: View {
    let coach: Coach
    /// Roughly where a coach without a venue works ("Around Gdańsk"); `nil` until the reader's device named it.
    var area: String?
    var distance: String?

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                if let venue = coach.venueName {
                    Label(venue, systemImage: DesignTokens.Symbols.location)
                } else {
                    CoachAgreedPlaceLabel(area: area)
                }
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

/// What stands for the place of a coach without a venue: one quiet line that the place is to be agreed and,
/// once the reader's device has named the coach's area, roughly where over it, in the words' own ink as a
/// venue's name is. Nothing is kept free for the name: when it arrives the label fades over to the one that
/// carries it, and a page that knows it from the start opens whole.
private struct CoachAgreedPlaceLabel: View {
    let area: String?

    private typealias Copy = AppBranding.Coaches.Place

    var body: some View {
        label
            .arrivalFade(on: area != nil)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachPagePlaceAgreed)
    }

    @ViewBuilder private var label: some View {
        if let area {
            Label {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(area)
                    Text(Copy.toBeAgreed)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: DesignTokens.Symbols.location)
                    .accessibilityHidden(true)
            }
        } else {
            Label(Copy.toBeAgreed, systemImage: DesignTokens.Symbols.location)
                .foregroundStyle(.secondary)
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
