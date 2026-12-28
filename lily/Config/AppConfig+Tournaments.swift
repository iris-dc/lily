import Foundation

nonisolated extension AppConfig {
    /// Tournaments: the limits mirrored from the backend's `TournamentsProperties` and `CreateTournamentRequest`, so a
    /// draft that passes here never earns a 400.
    enum Tournaments {
        static let nameLength = 3...60
        static let descriptionMaxLength = 1000
        static let teamSizeRange = 1...11
        /// A team's name, required when `teamSize` is above one.
        static let teamNameLength = 2...40
        /// The entries a single-elimination bracket takes; a round robin starts higher (`minEntriesRoundRobin`) and is
        /// capped lower (`maxEntriesRoundRobin`).
        static let entriesRange = 2...64
        static let maxEntriesRoundRobin = 12
        static let minEntriesRoundRobin = 3
        /// Open tournaments one may organise; the backend's cap.
        static let maxOrganizedOpen = 10
        /// Open tournaments (in registration or in progress) one may be in at once, organiser or player; finished and
        /// cancelled ones never count. The backend's `tournaments.max-per-user`, answered as `MEMBERSHIP_LIMIT` on the
        /// entry routes.
        static let maxPerUser = 20
        static let scoreRange = 0...999
        /// How long after a tournament's end its organiser may still correct a result; the backend's
        /// `tournaments.correction-window`.
        static let correctionWindow: TimeInterval = 7 * .day
        /// How many details the session keeps for a detail's first frame, and how many one list answer may fetch
        /// ahead (the caller's own open team tournaments only).
        static let detailCacheLimit = 30
        static let detailPreloadLimit = 5
        static let defaultMaxEntries = 8
        static let defaultTeamSize = 1
        /// A new draft proposes a start this far ahead, rounded up to the hour, and no deadline.
        static let defaultStartOffset: TimeInterval = 7 * 24 * 60 * 60
        /// Where the deadline lands when the organiser switches one on: a day before the start.
        static let defaultDeadlineLead: TimeInterval = 24 * 60 * 60

        /// The most entries a format takes: a start writes every match in one transaction, hence the caps. A format
        /// this build does not know takes the widest range; the backend validates the real one.
        static func maxEntries(for format: TournamentFormat) -> Int {
            switch format {
            case .singleElimination, .unknown: entriesRange.upperBound
            case .roundRobin: maxEntriesRoundRobin
            }
        }

        /// The fewest entries a format starts with, and the least its cap may be set to.
        static func minEntries(for format: TournamentFormat) -> Int {
            switch format {
            case .singleElimination, .unknown: entriesRange.lowerBound
            case .roundRobin: minEntriesRoundRobin
            }
        }

        /// A format's range runs from its start minimum to its cap, as the backend validates a create and an edit.
        static func entriesRange(for format: TournamentFormat) -> ClosedRange<Int> {
            minEntries(for: format)...maxEntries(for: format)
        }
    }
}

nonisolated extension AppConfig.FeatureFlags {
    /// Tournaments: the carousel on Explore, the Home section, the group segment, the "+" item and the destinations.
    static let tournaments = true
}

nonisolated extension AppConfig.API.Paths {
    static let tournaments = "/api/tournaments"

    static func tournament(id: String) -> String {
        "\(tournaments)/\(id)"
    }

    /// `POST` enters the caller (alone, or as a team's captain with a name).
    static func tournamentEntries(id: String) -> String {
        "\(tournament(id: id))/entries"
    }

    /// `DELETE` removes a whole entry (the organiser).
    static func tournamentEntry(id: String, entryID: String) -> String {
        "\(tournamentEntries(id: id))/\(entryID)"
    }

    /// `POST` joins the team.
    static func tournamentEntryMembers(id: String, entryID: String) -> String {
        "\(tournamentEntry(id: id, entryID: entryID))/members"
    }

    /// `DELETE` leaves the team, or removes a teammate (the captain) or a player (the organiser).
    static func tournamentEntryMember(id: String, entryID: String, userID: String) -> String {
        "\(tournamentEntryMembers(id: id, entryID: entryID))/\(userID)"
    }

    /// `POST` adds a player by name alone (the captain or the organiser), with no account behind them.
    static func tournamentEntryManualMembers(id: String, entryID: String) -> String {
        "\(tournamentEntryMembers(id: id, entryID: entryID))/manual"
    }

    /// `DELETE` takes a player out of the room of a tournament past registration (the player themselves, or the
    /// organiser); `POST` brings back a player who left by themselves. The entry and the matches stand either way.
    static func tournamentRoomMember(id: String, userID: String) -> String {
        "\(tournament(id: id))/room/members/\(userID)"
    }

    /// `GET`: the organiser's own removals from that room that still stand, the organiser's alone to read.
    static func tournamentRoomRemovals(id: String) -> String {
        "\(tournament(id: id))/room/removals"
    }

    /// `DELETE`: the organiser takes back their removal of `userID`, who may then come back by themselves.
    static func tournamentRoomRemoval(id: String, userID: String) -> String {
        "\(tournamentRoomRemovals(id: id))/\(userID)"
    }

    static func tournamentStart(id: String) -> String {
        "\(tournament(id: id))/start"
    }

    static func tournamentCancel(id: String) -> String {
        "\(tournament(id: id))/cancel"
    }

    static func tournamentMatch(id: String, matchID: String) -> String {
        "\(tournament(id: id))/matches/\(matchID)"
    }

    static func matchResult(id: String, matchID: String) -> String {
        "\(tournamentMatch(id: id, matchID: matchID))/result"
    }

    static func matchConfirm(id: String, matchID: String) -> String {
        "\(tournamentMatch(id: id, matchID: matchID))/confirm"
    }

    static func matchDispute(id: String, matchID: String) -> String {
        "\(tournamentMatch(id: id, matchID: matchID))/dispute"
    }

    static func matchWalkover(id: String, matchID: String) -> String {
        "\(tournamentMatch(id: id, matchID: matchID))/walkover"
    }

    static func matchCorrection(id: String, matchID: String) -> String {
        "\(tournamentMatch(id: id, matchID: matchID))/correction"
    }

    static func matchSchedule(id: String, matchID: String) -> String {
        "\(tournamentMatch(id: id, matchID: matchID))/schedule"
    }

    /// The tournaments hosted in a group, under the group's read rule.
    static func groupTournaments(id: String) -> String {
        "\(group(id: id))/tournaments"
    }

    /// `GET`: the people an entrant or the organiser may invite, in the group invitee shape.
    static func tournamentInvitees(id: String) -> String {
        "\(tournament(id: id))/invitees"
    }

    /// `POST {userId}`: sends the invite; the invitee answers it from their inbox.
    static func tournamentInvites(id: String) -> String {
        "\(tournament(id: id))/invites"
    }
}
