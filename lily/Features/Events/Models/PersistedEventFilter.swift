import Foundation

/// An `EventFilter` as it is kept between launches: the types, the radius, the attendee floor, the parts of the day,
/// the level, the open-spots switch and the days. The days come back only while their last one has not passed: a
/// window that lies behind would hide every game. Stored as JSON.
nonisolated struct PersistedEventFilter: Codable, Equatable, Sendable {
    /// Sorted by wire name, so equal selections store the same bytes.
    let types: [EventType]
    /// `nil` is "anywhere", as on the filter; the key is then absent.
    let maxDistanceMeters: Double?
    let minAttendees: Int?
    /// Raw names in the cases' order; kept as strings so a value from a newer build is dropped, never a crash.
    let timesOfDay: [String]
    let skillLevel: SkillLevel?
    let openSpotsOnly: Bool
    /// The first and the last moment of the chosen days; both absent while no days are chosen.
    let datesStart: Date?
    let datesEnd: Date?

    init(_ filter: EventFilter) {
        types = filter.types.sorted { $0.wireName < $1.wireName }
        maxDistanceMeters = filter.maxDistanceMeters
        minAttendees = filter.minAttendees
        timesOfDay = TimeOfDay.allCases.filter(filter.timesOfDay.contains).map(\.rawValue)
        skillLevel = filter.skillLevel
        openSpotsOnly = filter.openSpotsOnly
        datesStart = filter.dateWindow?.start
        datesEnd = filter.dateWindow?.end
    }

    /// A filter kept by an older build lacks the keys added since (the parts of the day, the days); each reads as
    /// none chosen, so the rest of the kept filter survives the update instead of being dropped by a decode failure.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        types = try container.decode([EventType].self, forKey: .types)
        maxDistanceMeters = try container.decodeIfPresent(Double.self, forKey: .maxDistanceMeters)
        minAttendees = try container.decodeIfPresent(Int.self, forKey: .minAttendees)
        timesOfDay = try container.decodeIfPresent([String].self, forKey: .timesOfDay) ?? []
        skillLevel = try container.decodeIfPresent(SkillLevel.self, forKey: .skillLevel)
        openSpotsOnly = try container.decode(Bool.self, forKey: .openSpotsOnly)
        datesStart = try container.decodeIfPresent(Date.self, forKey: .datesStart)
        datesEnd = try container.decodeIfPresent(Date.self, forKey: .datesEnd)
    }

    enum CodingKeys: String, CodingKey {
        case types, maxDistanceMeters, minAttendees, timesOfDay, skillLevel, openSpotsOnly, datesStart, datesEnd
    }

    /// The filter as the list applies it at `now`. A type, level or part of the day this build does not know (a
    /// filter kept by a newer build) is left out: the panel could neither show it nor clear it. So are days that
    /// have all passed.
    func filter(now: Date) -> EventFilter {
        EventFilter(types: Set(types.filter { !$0.isUnknown }),
                    maxDistanceMeters: maxDistanceMeters,
                    minAttendees: minAttendees,
                    timesOfDay: Set(timesOfDay.compactMap(TimeOfDay.init(rawValue:))),
                    skillLevel: skillLevel?.ifKnown,
                    dateWindow: dates(now: now),
                    openSpotsOnly: openSpotsOnly)
    }

    private func dates(now: Date) -> DateWindow? {
        guard let datesStart, let datesEnd, datesStart <= datesEnd, datesEnd >= now else { return nil }
        return DateWindow(start: datesStart, end: datesEnd)
    }
}
