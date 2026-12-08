import Foundation

/// The edits the coach's screens make to a draft, one rule each: the sports' bubbles, the offers list and the weekly
/// rules. The wizard and the editors behind the dashboard share them.
nonisolated extension CoachDraft {
    var canAddSport: Bool { types.count < AppConfig.Coaches.typesRange.upperBound }
    var canAddOffer: Bool { offers.hasRoom }
    var canAddRule: Bool { weeklyHours.hasRoom }
    /// A coach keeps at least one offer, so the last one cannot be deleted.
    var canRemoveOffer: Bool { offers.count > AppConfig.Coaches.offersRange.lowerBound }

    /// A tap on a sport: a chosen one is let go, another joins while there is room; a tap past the limit does
    /// nothing.
    mutating func toggle(_ sport: EventType) {
        if let index = types.firstIndex(of: sport) {
            types.remove(at: index)
        } else if canAddSport {
            types.append(sport)
        }
    }

    /// A saved offer takes the place of the one with its id, or joins the end while there is room.
    mutating func put(_ offer: CoachOffer) {
        if let index = offers.firstIndex(where: { $0.id == offer.id }) {
            offers[index] = offer
        } else if canAddOffer {
            offers.append(offer)
        }
    }

    mutating func removeOffer(id: String) {
        guard canRemoveOffer else { return }
        offers.removeAll { $0.id == id }
    }

    /// A saved rule takes the place of the one at `index`, or joins the others; the rules are then kept as the
    /// fewest that say the same hours (`normalized`), so what the list shows is what a day gets. How many there
    /// may be is judged of the result (`issues`): a rule that merges into another adds none, one that cuts across
    /// two can add several.
    mutating func put(_ rule: WeeklyHours, at index: Int?) {
        var rules = weeklyHours
        if let index, rules.indices.contains(index) {
            rules[index] = rule
        } else {
            rules.append(rule)
        }
        weeklyHours = rules.normalized
    }

    mutating func removeRule(at index: Int) {
        guard weeklyHours.indices.contains(index) else { return }
        weeklyHours.remove(at: index)
    }

    /// Equal but for the place bookkeeping (`spotPickedOnMap`, `suggestedName`), which never reaches the wire: an
    /// edit brought back to the stored coach has nothing to save.
    func hasSameContent(as other: CoachDraft) -> Bool {
        var mine = self
        (mine.spotPickedOnMap, mine.suggestedName) = (other.spotPickedOnMap, other.suggestedName)
        return mine == other
    }
}

nonisolated extension [CoachOffer] {
    /// Whether the list takes another offer.
    var hasRoom: Bool { count < AppConfig.Coaches.offersRange.upperBound }
}

nonisolated extension [WeeklyHours] {
    /// Whether the list takes another rule.
    var hasRoom: Bool { count < AppConfig.Coaches.maxWeeklyRules }

    /// The same hours said with the fewest rules: each weekday's intervals merged, then one rule per distinct
    /// interval naming every weekday that has it, by first weekday and start. "Mon to Fri 08:00 to 17:00" beside
    /// "Mon 16:00 to 20:00" reads back as Monday 08:00 to 20:00 and Tuesday to Friday 08:00 to 17:00. Hours the
    /// backend would refuse and a weekday outside the week say nothing and fall away; a weekday named twice
    /// counts once.
    var normalized: [WeeklyHours] {
        var daysByInterval: [HoursInterval: [Int]] = [:]
        for day in AppConfig.Coaches.weekdays {
            for interval in hours(onWeekday: day) {
                daysByInterval[interval, default: []].append(day)
            }
        }
        return daysByInterval
            .map { WeeklyHours(days: $0.value, from: $0.key.from, to: $0.key.to) }
            .sorted { ($0.days.first ?? 0, $0.from, $0.to) < ($1.days.first ?? 0, $1.from, $1.to) }
    }
}
