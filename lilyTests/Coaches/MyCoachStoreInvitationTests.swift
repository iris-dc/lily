import Foundation
import Testing
@testable import lily

/// The text a coach usually sends with an approval, as the own-coach store writes it: run as its other writes,
/// with the store's coach kept in step and nothing of the text in the log.
@MainActor
struct MyCoachStoreInvitationTests {
    private static let usual = "We meet at the clubhouse door. Bring water."

    private let harness = CoachHarness()
    private var repository: FakeMyCoachRepository { harness.ownCoach }
    private var logger: SpyLogger { harness.logger }
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])

    /// The store of a coach the backend holds with `text` as their usual one, loaded.
    private func makeLoadedStore(holding text: String? = nil) async -> MyCoachStore {
        repository.stored = own.settingInvitationText(text)
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()
        return store
    }

    @Test func theUsualTextIsSavedTrimmedAndTheCoachKeptInStep() async {
        let store = await makeLoadedStore()
        #expect(store.coach?.invitationText == nil)

        #expect(await store.saveInvitation("  \(Self.usual)\n"))

        #expect(repository.savedInvitations == [Self.usual] && store.coach?.invitationText == Self.usual)
        await store.loadIfStale()
        #expect(repository.loadCount == 1 && harness.errorCenter.current == nil, "the answer costs no read, then or after")
        #expect(harness.changes.version == 0, "no list or page of coaches shows it")
        #expect(harness.makeMyCoachStore().coach?.invitationText == Self.usual, "kept for the next launch")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Usual invitation saved", "u-1") == 1)
        #expect(!logger.entries.contains { $0.message.contains("clubhouse") }, "ids only: the text is not for the log")
    }

    @Test func aBlankTextClearsIt() async {
        let store = await makeLoadedStore(holding: Self.usual)
        #expect(store.coach?.invitationText == Self.usual)

        #expect(await store.saveInvitation("  \n"))

        #expect(repository.savedInvitations == [nil] && store.coach?.invitationText == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Usual invitation cleared") == 1)
    }

    /// A lost race is repeated once; a refusal is reported, logged as a state the sheet expects, and leaves the
    /// coach as it was.
    @Test func aSaveRepeatsALostRaceAndReportsARefusal() async {
        let store = await makeLoadedStore(holding: "An older text")

        repository.transientErrors = [.tryAgain]
        #expect(await store.saveInvitation(Self.usual) && repository.savedInvitations.count == 2)

        repository.writeError = AppError.contentRejected
        #expect(await store.saveInvitation("Something else") == false)
        #expect(harness.errorCenter.current?.error == .contentRejected && store.coach?.invitationText == Self.usual)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Saving the usual invitation", "failed") == 1)
        #expect(logger.count(in: .coaches, at: .error) == 0)
    }

    /// The backend commits before it answers: a save whose answer was lost is read off the own coach.
    @Test func aSaveWhoseAnswerWasLostIsReadBack() async {
        let store = await makeLoadedStore()
        repository.lostAnswerError = AppError.network

        #expect(await store.saveInvitation(Self.usual))
        #expect(store.coach?.invitationText == Self.usual && harness.errorCenter.current == nil)
        #expect(repository.loadCount == 2 && logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 1)

        repository.writeError = AppError.coachUpdateFailed
        #expect(await store.saveInvitation("Another text") == false, "the read-back shows the old text: it did not land")
        #expect(harness.errorCenter.current?.error == .coachUpdateFailed && store.coach?.invitationText == Self.usual)
    }

    /// The backend no longer has the coach: told once, as a state the screens expect.
    @Test func aCoachTheBackendNoLongerHasIsReported() async {
        let store = await makeLoadedStore()
        repository.stored = nil

        #expect(await store.saveInvitation(Self.usual) == false)

        #expect(harness.errorCenter.current?.error == .coachNotFound && repository.loadCount == 1)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Saving the usual invitation", "failed") == 1)
    }

    /// Someone who is no coach, and a guest, have no usual text: nothing is sent and nothing reported.
    @Test func nothingIsSentForSomeoneWhoIsNoCoachOrForAGuest() async {
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()
        #expect(await store.saveInvitation(Self.usual) == false)

        repository.stored = own
        await store.reload()
        harness.identity.currentUserID = nil
        #expect(await store.saveInvitation(Self.usual) == false)

        #expect(repository.savedInvitations.isEmpty && harness.errorCenter.current == nil)
    }

    /// A read of the own coach left before the write and answers after it, with the coach as it was: the write
    /// makes that read run once more, so the old text does not come back over the one just saved.
    @Test func aReadThatWasOutWhileTheTextWasSavedRunsOnceMore() async {
        repository.stored = own.settingInvitationText("An older text")
        let backend = EarlyReadMyCoachRepository(backend: repository)
        let store = MyCoachStore(repository: backend,
                                 identity: harness.identity,
                                 changes: harness.changes,
                                 errorCenter: harness.errorCenter,
                                 logger: logger,
                                 snapshots: harness.snapshots,
                                 tryAgainDelay: .zero)
        await store.loadIfStale()

        backend.answerHold.isEnabled = true
        let read = Task { await store.reload() }
        await settle(until: { backend.answerHold.isHolding })
        #expect(await store.saveInvitation(Self.usual) && store.coach?.invitationText == Self.usual)

        backend.answerHold.release()
        await read.value
        #expect(store.coach?.invitationText == Self.usual, "the answer that predates the write is not the last word")
        #expect(repository.loadCount == 3, "the read that was out, and one more")
        #expect(harness.makeMyCoachStore().coach?.invitationText == Self.usual, "nor is it what the next launch opens on")
        await store.loadIfStale()
        #expect(repository.loadCount == 3 && harness.errorCenter.current == nil, "current from then on")
    }

    /// The profile's save is another route and sends no usual text; its answer is the whole coach as the
    /// backend holds it, the usual text with it, and that is what the store keeps: a text changed on another
    /// device arrives with the answer, and one removed there goes with it.
    @Test func aProfileSaveKeepsTheUsualTextItsAnswerCarries() async {
        let store = await makeLoadedStore(holding: "An older text")

        repository.stored = own.settingInvitationText(Self.usual)
        #expect(await store.save(.fixture()).coach?.invitationText == Self.usual)
        #expect(store.coach?.invitationText == Self.usual, "the answer's, not the one the store held")

        repository.stored = own
        #expect(await store.save(.fixture()).coach != nil && store.coach?.invitationText == nil)
    }
}
