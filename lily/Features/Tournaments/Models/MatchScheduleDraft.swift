import Foundation

/// The organiser's schedule form: the time, the place name and the picked spot, opened from `MatchSchedule.proposal`
/// and turned back into the `MatchSchedule` to send. A named place stands at the picked spot, or at the tournament's
/// venue when none was picked; an empty name sends the time alone. Pure, so the rules are tested without the view.
nonisolated struct MatchScheduleDraft: Equatable, Sendable {
    /// Why the backend would refuse the time.
    enum TimeIssue: Equatable, Sendable {
        case tooFarBack
        case tooFarAhead
    }

    var scheduledAt: Date
    var locationName: String
    var coordinate: Coordinate?
    /// The time the match is stored with. Sent back unchanged it is no new instant (`InstantWindow.isKept`).
    let stored: Date?
    /// The earliest time the picker offers: now, or the match's own earlier time, so a past schedule still shows.
    let earliest: Date
    /// The latest time the picker offers: as far ahead as a new time is taken, or the match's own later one.
    let latest: Date

    init(proposal: MatchSchedule, stored: Date?, now: Date) {
        let proposed = proposal.scheduledAt ?? now
        scheduledAt = proposed
        locationName = proposal.location?.name ?? ""
        coordinate = proposal.location?.coordinate
        self.stored = stored
        earliest = min(now, proposed)
        latest = max(InstantWindow.forms.latest(now: now), proposed)
    }

    var trimmedLocationName: String { locationName.trimmed }

    /// What keeps the time from being sent: the backend takes the stored time unchanged or one inside its window,
    /// and a picker that reaches a stored time outside the window also offers the times between the two.
    func timeIssue(now: Date) -> TimeIssue? {
        guard !InstantWindow.forms.admits(scheduledAt, keeping: stored, now: now) else { return nil }
        return scheduledAt < now ? .tooFarBack : .tooFarAhead
    }

    /// The place name within the backend's limit, and a time it takes.
    func isValid(now: Date) -> Bool {
        trimmedLocationName.wireLength <= AppConfig.Events.Creation.locationNameMaxLength && timeIssue(now: now) == nil
    }

    /// The place, when named: the typed name at the picked spot, else at `venue`; `nil` without a name or a spot.
    func location(venue: Coordinate?) -> EventLocation? {
        guard let name = locationName.nonBlankTrimmed, let coordinate = coordinate ?? venue else { return nil }
        return EventLocation(name: name, coordinate: coordinate)
    }

    func schedule(venue: Coordinate?) -> MatchSchedule {
        MatchSchedule(scheduledAt: scheduledAt, location: location(venue: venue))
    }
}
