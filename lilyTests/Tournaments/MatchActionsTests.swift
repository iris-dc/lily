import Foundation
import Testing
@testable import lily

/// Who may do what with a match, for every status and every kind of caller.
struct MatchActionsTests {
    private let me = TestFixtures.user.id
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let entries = [TournamentEntry.fixture(id: "e1", name: "Me", captainUserId: TestFixtures.user.id, seed: 1),
                           TournamentEntry.fixture(id: "e2", name: "Jonas", captainUserId: "u-2", seed: 2),
                           TournamentEntry.fixture(id: "e3", name: "Dev", captainUserId: "u-3", seed: 3)]

    private func detail(status: TournamentStatus = .inProgress,
                        organizer: String = "org",
                        myEntryId: String? = "e1") -> TournamentDetail {
        .fixture(tournament: .fixture(status: status, organizerUserId: organizer, myEntryId: myEntryId), entries: entries)
    }

    /// The rule at the tests' moment.
    private func actions(_ detail: TournamentDetail, _ match: TournamentMatch, as userID: String?) -> MatchActions {
        MatchActions(detail: detail, match: match, userID: userID, now: now)
    }

    private func match(_ status: MatchStatus = .pending, reportedBy: String? = nil, entryB: String? = "e2") -> TournamentMatch {
        TournamentMatch(id: "r01p001",
                        tournamentId: "t",
                        round: 1,
                        position: 1,
                        entryAId: "e1",
                        entryBId: entryB,
                        status: status,
                        scoreA: status == .pending ? nil : 3,
                        scoreB: status == .pending ? nil : 1,
                        reportedBy: reportedBy)
    }

    @Test func nothingIsOfferedBeforeTheStartToGuestsOutsidersOrInSomeoneElsesMatch() {
        #expect(actions(detail(status: .registration), match(), as: me) == .none)
        #expect(actions(detail(status: .completed), match(), as: me) == .none)
        #expect(actions(detail(), match(), as: nil) == .none)
        #expect(actions(detail(myEntryId: nil), match(), as: me) == .none, "an outsider")
        let others = TournamentMatch(id: "r01p002", tournamentId: "t", round: 1, position: 2, entryAId: "e2", entryBId: "e3")
        #expect(actions(detail(), others, as: me) == .none, "not the caller's match")
        #expect(actions(detail(), match(entryB: nil), as: me).isEmpty, "a side still to be decided")
    }

    @Test func aSideReportsUntilTheOtherSideHasReportedThenConfirmsOrDisputes() {
        let pending = actions(detail(), match(), as: me)
        #expect(pending.canReport && pending.takesScore && !pending.canConfirm && !pending.canDispute)
        #expect(!pending.canRecord && !pending.canWalkover && !pending.awaitsOtherSide)
        #expect(actions(detail(), match(.scheduled), as: me).canReport)

        let theirs = actions(detail(), match(.reported, reportedBy: "u-2"), as: me)
        #expect(theirs.canConfirm && theirs.canDispute && !theirs.canReport && !theirs.awaitsOtherSide)

        let mine = actions(detail(), match(.reported, reportedBy: me), as: me)
        #expect(mine.awaitsOtherSide && mine.canReport && !mine.canConfirm && !mine.canDispute, "a correction is still possible")

        for decided in [MatchStatus.confirmed, .walkover, .bye] {
            #expect(actions(detail(), match(decided), as: me) == .none, "\(decided) is final for a side")
        }
    }

    /// A teammate's report is the team's own.
    @Test func aTeammatesReportCountsAsTheCallersSide() {
        let members = [EntryMember(userId: "u-9", displayName: "Cap"), EntryMember(userId: me, displayName: "Me")]
        let team = TournamentEntry.fixture(id: "e1", name: "Us", captainUserId: "u-9", members: members)
        let detail = TournamentDetail.fixture(tournament: .fixture(status: .inProgress, teamSize: 2, myEntryId: "e1"),
                                              entries: [team, entries[1]])
        let actions = actions(detail, match(.reported, reportedBy: "u-9"), as: me)
        #expect(actions.awaitsOtherSide && !actions.canConfirm)
    }

    @Test func theOrganiserRecordsGivesWalkoversAndConfirmsReports() {
        let pending = actions(detail(organizer: me, myEntryId: nil), match(), as: me)
        #expect(pending.canRecord && pending.canWalkover && pending.takesScore && !pending.canReport && !pending.canConfirm)

        let theirReport = match(.reported, reportedBy: "u-2")
        let reported = actions(detail(organizer: me, myEntryId: nil), theirReport, as: me)
        #expect(reported.canRecord && reported.canConfirm && reported.canWalkover && !reported.canDispute)

        let settled = actions(detail(organizer: me, myEntryId: nil), match(.confirmed), as: me)
        #expect(!settled.canRecord && !settled.canConfirm && !settled.canWalkover && !settled.canSchedule, "only a correction")
        let unpaired = actions(detail(organizer: me, myEntryId: nil), match(entryB: nil), as: me)
        #expect(unpaired.canSchedule && !unpaired.canRecord && !unpaired.canWalkover, "a time may be set before the sides are")
        let playing = actions(detail(organizer: me), match(), as: me)
        #expect(playing.canRecord && !playing.canReport, "an organiser who plays still records")
    }

    /// The time and place are the organiser's to set on any match not yet decided; a side never schedules.
    @Test func onlyTheOrganiserSchedulesAndOnlyAnUndecidedMatch() {
        for open in [MatchStatus.pending, .scheduled, .reported] {
            #expect(actions(detail(organizer: me, myEntryId: nil), match(open), as: me).canSchedule)
            #expect(!actions(detail(), match(open), as: me).canSchedule, "a side: \(open)")
        }
        for decided in [MatchStatus.confirmed, .walkover, .bye] {
            #expect(!actions(detail(organizer: me, myEntryId: nil), match(decided), as: me).canSchedule)
        }
        #expect(!actions(detail(status: .registration, organizer: me, myEntryId: nil), match(), as: me)
            .canSchedule)
    }

    /// A dispute reopens the match, so a side may report afresh while the organiser may still decide it.
    @Test func aReopenedDisputedMatchMayBeReportedAgain() {
        let reopened = match().reporting(3, 1, by: "u-2", at: .now).disputing()
        #expect(reopened.isOpenDispute && reopened.status == .pending)
        let timed = match().scheduling(MatchSchedule(scheduledAt: .now)).reporting(3, 1, by: "u-2", at: .now).disputing()
        #expect(timed.isOpenDispute && timed.status == .scheduled)

        for disputed in [reopened, timed] {
            let side = actions(detail(), disputed, as: me)
            #expect(side.canReport && !side.canConfirm && !side.canDispute && !side.awaitsOtherSide, "\(disputed.status)")
            let organiser = actions(detail(organizer: me, myEntryId: nil), disputed, as: me)
            #expect(organiser.canRecord && organiser.canWalkover && organiser.canSchedule && !organiser.canConfirm)
        }
    }
}
