import Foundation

/// Identifiers of the tournament screens; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The Explore carousel and its "See all".
    static let tournamentCarousel = "tournament-carousel"
    static let tournamentsSeeAll = "tournaments-see-all"
    static let tournamentsTypeFilter = "tournaments-type-filter"
    /// The detail: its Players | Bracket | Matches picker, the participation control and the menu.
    static let tournamentSection = "tournament-section"
    /// The spinner standing in for the entries and matches while a previewed detail loads.
    static let tournamentLoading = "tournament-loading"
    static let tournamentWinner = "tournament-winner"
    static let tournamentJoin = "tournament-join"
    static let tournamentCreateTeam = "tournament-create-team"
    static let tournamentLeave = "tournament-leave"
    static let tournamentMore = "tournament-more"
    static let tournamentEdit = "tournament-edit"
    static let tournamentCancel = "tournament-cancel"
    static let tournamentStart = "tournament-start"
    static let tournamentReport = "tournament-report"
    /// The pinned bar's chat and invite circles.
    static let tournamentActionChat = "tournament-action-chat"
    static let tournamentActionInvite = "tournament-action-invite"
    /// The bracket, the standings table and the matches list, each containing its cells or rows.
    static let tournamentBracket = "tournament-bracket"
    static let tournamentStandings = "tournament-standings"
    static let tournamentMatches = "tournament-matches"
    /// The match sheet: both score fields and every action.
    static let matchScoreA = "match-score-a"
    static let matchScoreB = "match-score-b"
    static let matchReport = "match-report"
    static let matchConfirm = "match-confirm"
    static let matchDispute = "match-dispute"
    static let matchRecord = "match-record"
    static let matchWalkover = "match-walkover"
    /// The organiser's schedule: the link on the match sheet, then the time, the place and its map row, Save and Clear.
    static let matchSchedule = "match-schedule"
    static let matchScheduleTime = "match-schedule-time"
    static let matchLocationName = "match-location-name"
    static let matchPickOnMap = "match-pick-on-map"
    static let matchScheduleSave = "match-schedule-save"
    static let matchScheduleClear = "match-schedule-clear"
    /// The team-name sheet: its one field and its submit.
    static let tournamentTeamName = "tournament-team-name"
    static let tournamentTeamSubmit = "tournament-team-submit"
    /// The Your team card's management: the card, add a player by name (the button and the sheet's field and
    /// submit), the Change captain menu, and a member's menu's remove.
    static let tournamentTeamCard = "tournament-team-card"
    static let tournamentAddPlayer = "tournament-add-player"
    static let tournamentPlayerName = "tournament-player-name"
    static let tournamentPlayerSubmit = "tournament-player-submit"
    static let tournamentChangeCaptain = "tournament-change-captain"
    static let tournamentRemovePlayer = "tournament-remove-player"
    /// The edit form and the wizard's tournament pages; the group row is the event form's `createGroup`.
    static let tournamentName = "tournament-name"
    static let tournamentTeamSize = "tournament-team-size"
    static let tournamentMaxEntries = "tournament-max-entries"
    static let tournamentDraws = "tournament-draws"
    static let tournamentDeadline = "tournament-deadline"
    static let tournamentLocationName = "tournament-location-name"
    /// The optional detail line under the tournament's address.
    static let tournamentLocationDetail = "tournament-location-detail"
    static let tournamentSubmit = "tournament-submit"
    static let tournamentFormCancel = "tournament-form-cancel"

    /// A tournament's tile in the carousel and its card in a list.
    static func tournamentRow(_ id: String) -> String {
        "tournament-row-\(id)"
    }

    /// An entry on the Players segment, and its "Join team" button.
    static func entryRow(_ entryID: String) -> String {
        "entry-row-\(entryID)"
    }

    static func tournamentJoinTeam(_ entryID: String) -> String {
        "tournament-join-team-\(entryID)"
    }

    /// "Invite players" on the caller's own team in the entries list.
    static func tournamentTeamInvite(_ entryID: String) -> String {
        "tournament-team-invite-\(entryID)"
    }

    /// A teammate in the Your team card's Change captain menu.
    static func tournamentMakeCaptain(_ userID: String) -> String {
        "tournament-make-captain-\(userID)"
    }

    /// A member's management menu on the Your team card.
    static func tournamentMemberMenu(_ userID: String) -> String {
        "tournament-member-menu-\(userID)"
    }

    /// A match's cell in the bracket and its row in the list.
    static func match(_ id: String) -> String {
        "match-\(id)"
    }

    /// The walkover menu's item naming the winner.
    static func matchWalkoverWinner(_ entryID: String) -> String {
        "match-walkover-\(entryID)"
    }

    /// An entry's row of the standings.
    static func standing(_ entryID: String) -> String {
        "standing-\(entryID)"
    }
}
