import Foundation
import Testing
@testable import lily

/// Session packs on the coach's side as the composition root wires them, over the mock coach (`-mock-coach`): the
/// Coaching pane's packs with the title that counts them, and an offer's packs through the profile editor, the
/// save a live pack refuses included.
@MainActor
struct AppDependenciesCoachPackTests {
    private let piotrID = MockCoachFixtures.piotrPackRequestID
    private let miaID = MockCoachFixtures.miaPackID

    /// The composition root signed in as the mock coach, the own coach read.
    private func makeCoachDependencies() async -> AppDependencies {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await dependencies.myCoach.loadIfStale()
        return dependencies
    }

    /// Piotr's request is to answer and Mia's pack stands under "Packs" with four of five left; approved,
    /// Piotr's leaves "To answer", joins the packs and the title counts one fewer; closed, Mia's is gone.
    @Test func theMockCoachsPackRequestIsApprovedAndAPackClosed() async throws {
        let dependencies = await makeCoachDependencies()
        let pane = dependencies.makeCoachingDashboardViewModel()
        let packs = dependencies.makeCoachingPacksViewModel()
        let counts = dependencies.makeCoachPaneCounts(coaching: pane)
        await pane.loadIfStale()
        await packs.loadIfStale()
        let piotr = try #require(packs.layout.requests.first)
        let mia = try #require(packs.layout.held.first)
        #expect(piotr.id == piotrID && piotr.client.name == "Piotr" && packs.layout.requests.count == 1)
        #expect(mia.id == miaID && mia.left == "4 of 5 left" && packs.layout.held.count == 1)
        #expect(counts.title(of: .coaching, at: .now) == "Coaching · 4")

        let approved = await packs.approve(piotr.pack)
        #expect(approved && packs.layout.requests.isEmpty && counts.title(of: .coaching, at: .now) == "Coaching · 3")
        #expect(packs.layout.held.map(\.id) == [piotrID, miaID], "the newest first")

        packs.askToClose(mia.pack)
        let closed = await packs.close(try #require(packs.closing))
        #expect(closed && packs.layout.held.map(\.id) == [piotrID])
        #expect(dependencies.myPacks.pack(id: miaID)?.closedBy == .coach && dependencies.errorCenter.current == nil)
    }

    /// The pane's reads as the root wires them: one look reads the coach's bookings and the packs asked of the
    /// coach, a refresh the own coach too, and with every list answering there is nothing to tell.
    @Test func thePanesReadsAreOneLookOverBothListsAndTheOwnCoach() async {
        let dependencies = await makeCoachDependencies()
        let pane = dependencies.makeCoachingDashboardViewModel()
        let packs = dependencies.makeCoachingPacksViewModel()
        let reads = dependencies.makeCoachingPaneReads(coaching: pane, packs: packs)

        let answered = await reads.loadIfStale()

        #expect(answered && pane.hasLoaded && packs.hasAnswered && dependencies.errorCenter.current == nil)
        #expect(packs.layout.requests.map(\.id) == [piotrID] && packs.layout.held.map(\.id) == [miaID])
        let block = CoachingToAnswer(agenda: pane.agenda, packs: packs.layout, bookings: pane.state, packsAnswered: true)
        #expect(block.lead == nil && block.count == 4, "two requests, a new time and a pack asked for")
        await reads.refresh()
        #expect(dependencies.errorCenter.current == nil && dependencies.myCoach.hasLoaded && dependencies.myCoach.isCoach)
    }

    /// A pack added to the lesson in its editor is saved with the offer at once, and the coach reads back with
    /// both packs, the smaller first.
    @Test func aPackAddedInTheEditorIsSavedWithTheOffer() async throws {
        let dependencies = await makeCoachDependencies()
        let editor = dependencies.makeCoachProfileEditor()
        var draft = editor.offerDraft(id: MockCoachFixtures.callerLessonID)
        #expect(draft.packs.map(\.sessions) == [5] && draft.canAddPack && draft.showsPacks)

        draft.addPack()
        #expect(draft.packs.map(\.sessions) == [5, 10] && draft.offer == nil, "a pack without a price holds the save")
        draft.packs[1].priceText = "340"
        let offer = try #require(draft.offer)
        let stood = await editor.apply { $0.put(offer) }

        let lesson = try #require(dependencies.myCoach.coach?.offer(id: MockCoachFixtures.callerLessonID))
        #expect(stood && dependencies.errorCenter.current == nil)
        #expect(lesson.listedPacks.map(\.sessions) == [5, 10] && lesson.saving(with: lesson.listedPacks[1]) == 15)
        #expect(CoachOfferPackSummary.summaries(of: lesson).map(\.saving) == [10, 15])
        #expect(editor.draft.offers == dependencies.myCoach.coach?.offers, "the editor follows what is stored")
    }

    /// While Piotr's request waits and Mia's pack has sessions left, the lesson keeps its length and its place:
    /// the popup says what to do first, and neither the editor's draft nor the stored coach changes.
    @Test func anOfferALivePackNamesIsNeitherRetimedNorRemovedAndThePopupSaysWhy() async throws {
        let dependencies = await makeCoachDependencies()
        let editor = dependencies.makeCoachProfileEditor()
        let stored = try #require(dependencies.myCoach.coach)
        var retimed = editor.offerDraft(id: MockCoachFixtures.callerLessonID)
        retimed.minutes = 90
        let longer = try #require(retimed.offer)

        let stood = await editor.apply { $0.put(longer) }

        #expect(!stood && dependencies.errorCenter.current?.error == .offerHasPacks && !editor.isSaving)
        #expect(dependencies.myCoach.coach == stored && editor.draft.offers == stored.offers && editor.refusal == nil)

        dependencies.errorCenter.dismiss()
        let clinic = CoachOffer(name: "Clinic", minutes: 60)
        let added = await editor.apply { $0.put(clinic) }
        #expect(added && dependencies.myCoach.coach?.offers.count == 2, "another offer beside it is no trouble")
        let removed = await editor.apply { $0.removeOffer(id: MockCoachFixtures.callerLessonID) }
        #expect(!removed && dependencies.errorCenter.current?.error == .offerHasPacks)
        #expect(dependencies.myCoach.coach?.offers.map(\.name) == ["Lesson", "Clinic"] && editor.draft.offers.count == 2)
    }
}
