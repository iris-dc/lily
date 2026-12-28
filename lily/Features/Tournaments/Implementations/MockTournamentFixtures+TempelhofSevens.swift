import Foundation

/// The fifth fixture: Aiko's "Tempelhof Sevens", a public seven-a-side round robin in registration in which the
/// caller captains a team, "Night Owls": six of seven in, five with accounts and one the captain added by name, so
/// every team-management path is a tap away on a mock run (add a player, remove someone,
/// invite into the last seat). Two other teams are in. It lists after the others on Explore and Home (it starts last
/// and sits furthest from the demo centre). Everyone in it is someone the caller already shares an earlier-listed
/// group with, so the invite pool names nobody through this room. A file of its own so the fixture enum stays under
/// the limits.
nonisolated extension MockTournamentFixtures {
    /// In every configuration: `entryID(tournamentID:index:)` names it, and the landing's cup is built through that.
    static let tempelhofSevensID = "mock-tournament-tempelhof-sevens"
    #if DEBUG
    static let tempelhofSevensOrganizer = "Aiko"
    static let callerTeamName = "Night Owls"
    /// The caller's teammates with accounts, in the order they joined.
    static let callerTeammates = ["Jonas", "Dev", "Ayşe", "Sam"]
    /// The teammate the captain added by name: no account, so no profile and no room row.
    static let callerHandAddedTeammate = "Kuba"
    /// The other teams in registration order: the captain first.
    static let sevensTeams: [(name: String, players: [String])] = [
        ("Runway Rovers", ["Noor", "Luca"]),
        ("Airfield Athletic", ["Ines", "Tom"]),
    ]
    private static let sevensStartsInDays = 13.0
    private static let sevensDeadlineInDays = 12.0
    private static let sevensCreatedDaysAgo = 5.0

    static func tempelhofSevens(now: Date) -> TournamentDetail {
        let createdAt = now.addingTimeInterval(-sevensCreatedDaysAgo * .day)
        var entries = sevensTeams.enumerated().map { index, team in
            TournamentEntry(id: entryID(tournamentID: tempelhofSevensID, index: index),
                            tournamentId: tempelhofSevensID,
                            name: team.name,
                            captainUserId: MockGroupFixtures.memberID(for: team.players[0]),
                            members: team.players.map {
                                EntryMember(userId: MockGroupFixtures.memberID(for: $0), displayName: $0)
                            },
                            seed: index + 1,
                            createdAt: createdAt.addingTimeInterval(Double(index + 1) * .day))
        }
        let seed = entries.count + 1
        entries.append(callerTeam(seed: seed, createdAt: createdAt.addingTimeInterval(Double(seed) * .day)))
        let tournament = Tournament(id: tempelhofSevensID,
                                    name: "Tempelhof Sevens",
                                    description: "Seven-a-side on the old airfield: every team plays every team.",
                                    type: .football,
                                    format: .roundRobin,
                                    teamSize: 7,
                                    maxEntries: 6,
                                    entryCount: entries.count,
                                    allowsDraws: true,
                                    startsAt: now.addingTimeInterval(sevensStartsInDays * .day),
                                    registrationClosesAt: now.addingTimeInterval(sevensDeadlineInDays * .day),
                                    location: EventLocation(name: "Tempelhofer Feld",
                                                            coordinate: coordinate(offset: (-1.4, 0.2))),
                                    organizerUserId: MockGroupFixtures.memberID(for: tempelhofSevensOrganizer),
                                    organizerName: tempelhofSevensOrganizer,
                                    createdAt: createdAt)
        return TournamentDetail(tournament: tournament, entries: entries)
    }

    /// The caller's team: the caller as captain, the teammates with accounts, then the one added by hand.
    private static func callerTeam(seed: Int, createdAt: Date) -> TournamentEntry {
        let caller = EntryMember(userId: callerMarker, displayName: AppBranding.Tournaments.Create.mockOrganizerName)
        let teammates = callerTeammates.map {
            EntryMember(userId: MockGroupFixtures.memberID(for: $0), displayName: $0)
        }
        let handAdded = EntryMember(userId: "manual#mock-\(callerHandAddedTeammate.lowercased())",
                                    displayName: callerHandAddedTeammate,
                                    manual: true)
        return TournamentEntry(id: entryID(tournamentID: tempelhofSevensID, index: seed - 1),
                               tournamentId: tempelhofSevensID,
                               name: callerTeamName,
                               captainUserId: callerMarker,
                               members: [caller] + teammates + [handAdded],
                               seed: seed,
                               createdAt: createdAt)
    }
    #endif
}
