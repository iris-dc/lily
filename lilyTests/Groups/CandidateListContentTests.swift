import Testing
@testable import lily

/// What a people sheet fades on: the load, never what it answered.
@MainActor
struct CandidateListContentTests {
    @Test func theSheetWaitsOrFailsUntilTheCandidatesAnswered() {
        #expect(CandidateListContent.loading.phase == .waiting)
        #expect(CandidateListContent.failed.phase == .failed)
    }

    /// A target that takes no invites is no failed read: its words stand in place of the list.
    @Test func aClosedTargetIsGoneNotFailed() {
        let words = ErrorMessageMapper.message(for: .eventInviteLimit)

        #expect(CandidateListContent.closed(words).phase == .gone)
        #expect(CandidateListContent.closed(words) != .failed)
    }

    /// A typed name turns the rows into "no matches" and back; the phase stays, so the search field above the list
    /// is not swapped out from under the keyboard.
    @Test func everyAnswerIsOnePhase() {
        let answers: [CandidateListContent] = [.nobody, .noMatches, .people]

        #expect(answers.map(\.phase) == [.arrived, .arrived, .arrived])
    }

    /// The phase is read off the content the two sheets build, whatever their inputs were.
    @Test func thePhaseFollowsTheContentTheInputsMake() {
        let waiting = CandidateListContent(hasLoaded: false, loadFailed: false, isEmpty: true, hasMatches: false)
        let failed = CandidateListContent(hasLoaded: false, loadFailed: true, isEmpty: true, hasMatches: false)
        let narrowed = CandidateListContent(hasLoaded: true, loadFailed: false, isEmpty: false, hasMatches: false)
        let reloadFailed = CandidateListContent(hasLoaded: true, loadFailed: true, isEmpty: false, hasMatches: true)

        #expect(waiting.phase == .waiting && failed.phase == .failed)
        #expect(narrowed.phase == .arrived)
        #expect(reloadFailed.phase == .arrived, "a failed reload keeps the rows, so nothing fades")
    }
}
