import Foundation
import Testing
@testable import lily

/// An offer's packs through the profile editor, the one model behind the offer's editor in the become-a-coach
/// flow and behind the dashboard: the editor's draft of an offer starts from the packs the offer lists, an edit
/// carries them to the backend, and a save the backend refuses because a live pack names the offer is shown and
/// changes nothing.
@MainActor
struct CoachProfileEditorPackTests {
    /// A sixty-minute lesson for €40 that lists a pack of five for €180.
    private static let lesson = CoachOffer.fixture(id: "lesson",
                                                   name: "Lesson",
                                                   euros: 40,
                                                   packs: [.fixture(sessions: 5, euros: 180)])

    private let harness = CoachHarness()
    private let own = Coach.fixture(id: TestFixtures.user.id,
                                    offers: [CoachProfileEditorPackTests.lesson],
                                    weeklyHours: [.fixture()])
    private var repository: FakeMyCoachRepository { harness.ownCoach }
    private var presentedError: AppError? { harness.errorCenter.current?.error }

    /// The store of a caller who coaches the lesson with its pack of five, loaded.
    private func makeCoachStore() async -> MyCoachStore {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        await store.reload()
        return store
    }

    @Test func theOffersEditorStartsFromThePacksTheOfferLists() async {
        let editor = harness.makeEditor(store: await makeCoachStore())

        let draft = editor.offerDraft(id: "lesson")

        #expect(draft.packs.map(\.sessions) == [5] && draft.packIssues.isEmpty && draft.offer == Self.lesson)
        #expect(draft.amount(of: draft.packs[0]) == 180 && draft.saving(with: draft.packs[0]) == 10)
        let fresh = editor.offerDraft(id: nil)
        #expect(fresh.packs.isEmpty && !fresh.showsPacks, "a new offer has no price yet, and so no packs")
    }

    /// A coach's edit of an offer's packs is saved at once with the offer, and the editor follows what is stored.
    @Test func aCoachsEditCarriesTheOffersPacks() async throws {
        let store = await makeCoachStore()
        let editor = harness.makeEditor(store: store)
        var draft = editor.offerDraft(id: "lesson")
        draft.addPack()
        draft.packs[1].priceText = "340"
        let offer = try #require(draft.offer)

        let stood = await editor.apply { $0.put(offer) }

        let packs = [OfferPack.fixture(sessions: 5, euros: 180), .fixture(sessions: 10, euros: 340)]
        #expect(stood && repository.savedDrafts.count == 1 && repository.savedDrafts.first?.offers.first?.packs == packs)
        #expect(store.coach?.offers.first?.packs == packs && editor.draft.offers.first?.packs == packs)
        #expect(presentedError == nil && !editor.hasChanges)

        var bare = editor.offerDraft(id: "lesson")
        bare.removePack(id: 0)
        bare.removePack(id: 1)
        let without = try #require(bare.offer)
        let cleared = await editor.apply { $0.put(without) }
        #expect(cleared && repository.savedDrafts.last?.offers.first?.packs == nil && store.coach?.offers.first?.packs == nil)
    }

    /// Someone who is no coach yet builds the offer with its packs in the draft; nothing is sent until the flow
    /// sends the whole of it.
    @Test func aNewCoachsOfferKeepsItsPacksInTheDraft() async {
        let editor = harness.makeEditor(store: harness.makeMyCoachStore())

        let stood = await editor.apply { $0.put(Self.lesson) }

        #expect(stood && editor.isNew && repository.savedDrafts.isEmpty)
        #expect(editor.draft.offers == [Self.lesson] && editor.offerDraft(id: "lesson").packs.map(\.sessions) == [5])
        #expect(editor.draft.trimmedOffers.first?.packs == Self.lesson.packs, "what the flow's last look and its save carry")
    }

    /// The backend refuses to give an offer another length, or to take it off, while someone asked for a pack of
    /// it or holds one with sessions left: the popup says so in its own words, nothing is read back, and neither
    /// the editor's draft nor the stored coach changes.
    @Test func aSaveRefusedBecauseALivePackNamesTheOfferIsShownAndChangesNothing() async throws {
        let store = await makeCoachStore()
        let editor = harness.makeEditor(store: store)
        let reads = repository.loadCount
        var retimed = editor.offerDraft(id: "lesson")
        retimed.minutes = 90
        let longer = try #require(retimed.offer)
        repository.writeError = AppError.offerHasPacks

        let stood = await editor.apply { $0.put(longer) }

        #expect(!stood && presentedError == .offerHasPacks && repository.savedDrafts.count == 1)
        #expect(editor.draft == harness.draft(of: own) && !editor.hasChanges && !editor.isSaving && editor.refusal == nil)
        #expect(store.coach == own && repository.loadCount == reads, "an answer, not an outcome to look up")
        #expect(ErrorMessageMapper.message(for: .offerHasPacks).title == "This offer has packs")
        #expect(harness.logger.messages(in: .coaches, at: .error).isEmpty, "a refusal the screen expects is no fault")

        repository.writeError = nil
        let again = await editor.apply { $0.put(Self.lesson) }
        #expect(again && repository.savedDrafts.count == 1, "the offer as it is stored is nothing to send")
    }
}
