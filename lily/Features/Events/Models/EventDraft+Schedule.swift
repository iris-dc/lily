import Foundation

/// A draft's start and finish against the clock and the backend's window: what the pickers offer, where an added
/// finish lands, and what of the two keeps the draft from being sent.
nonisolated extension EventDraft {
    /// The earliest start the form accepts, relative to `now`.
    static func earliestStart(now: Date, rules: Rules = .creation) -> Date {
        now.addingTimeInterval(rules.minimumLeadTime)
    }

    /// The latest start or finish the form accepts, relative to `now`, a create's and an edit's alike: the backend
    /// keeps no stored time of a game out of its window.
    static func latestTime(now: Date) -> Date {
        InstantWindow.forms.latest(now: now)
    }

    /// The earliest finish a picker offers, relative to `now`: a little inside what the backend takes of a new
    /// instant. Only a game that began has a start before it; its finish cannot be set as far back as it began.
    static func earliestFinish(now: Date) -> Date {
        InstantWindow.forms.pickerEarliest(now: now)
    }

    /// What the finish picker offers: from the start, or from `earliest` for a start before it, to `latest`, and
    /// its first time alone once that lies past `latest`.
    func finishRange(from earliest: Date, upTo latest: Date) -> ClosedRange<Date> {
        let first = max(startsAt, earliest)
        return first...max(first, latest)
    }

    /// Where the finish lands when one is added: the usual length after the start, never outside what its picker
    /// offers.
    func proposedFinish(from earliest: Date, upTo latest: Date) -> Date {
        let offered = finishRange(from: earliest, upTo: latest)
        let usual = startsAt.addingTimeInterval(AppConfig.Events.Creation.proposedDuration)
        return min(max(usual, offered.lowerBound), offered.upperBound)
    }

    /// What of the start and the finish keeps the draft from being sent, in the form's order.
    func scheduleIssues(now: Date, rules: Rules) -> [Issue] {
        var issues: [Issue] = []
        if startsAt < Self.earliestStart(now: now, rules: rules) { issues.append(.startsAtTooSoon) }
        if let endsAt, endsAt <= startsAt { issues.append(.endsBeforeStart) }
        if let endsAt, Self.isTooFarBack(endsAt, now: now, rules: rules) { issues.append(.endsTooFarBack) }
        if max(startsAt, endsAt ?? startsAt) > Self.latestTime(now: now) { issues.append(.tooFarAhead) }
        return issues
    }

    /// The backend takes a finish sent back as stored, or one inside its window: a new one further back earns
    /// its bare 400.
    private static func isTooFarBack(_ finish: Date, now: Date, rules: Rules) -> Bool {
        finish < InstantWindow.forms.earliest(now: now) && !InstantWindow.isKept(finish, stored: rules.storedFinish)
    }
}
