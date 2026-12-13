import Foundation
import Testing
@testable import lily

/// The meeting point on the coach's own screens, over a real profile editor and own-coach store on fakes: the
/// coach profile page saves it with the rest, every other save carries it along, and the become-a-coach flow
/// holds its page while it is too long and hands the stored coach's link to its end.
@MainActor
struct CoachMeetingPointEditingTests {
    private static let point = "Clubhouse door, court 3"
    private static let tooLong = String(repeating: "a", count: AppConfig.Coaches.meetingPointLimit + 1)

    private let flow = CoachWizardHarness()
    private var harness: CoachHarness { flow.coach }
    private var repository: FakeMyCoachRepository { harness.ownCoach }

    /// The editor of a caller who is a coach already, on the loaded store.
    private func makeCoachEditor(meetingPoint: String? = nil) async -> (CoachProfileEditor, MyCoachStore) {
        var stored = CoachDraft(coach: .fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()]))
        stored.meetingPoint = meetingPoint ?? ""
        repository.stored = Coach.fixture(id: TestFixtures.user.id).saving(stored, at: AppConfig.Location.mockCenter)
        let store = harness.makeMyCoachStore()
        await store.reload()
        return (harness.makeEditor(store: store), store)
    }

    /// A typed meeting point is a change the page's Save sends; the stored coach then fills the field.
    @Test func aCoachsMeetingPointIsSavedWithTheProfile() async {
        let (editor, store) = await makeCoachEditor()
        #expect(!editor.isNew && !editor.hasChanges && editor.draft.meetingPoint.isEmpty)

        editor.draft.meetingPoint = " \(Self.point) "
        #expect(editor.hasChanges && editor.canSave)
        let outcome = await editor.save()

        #expect(outcome.coach?.meetingPoint == Self.point && store.coach?.meetingPoint == Self.point)
        #expect(repository.savedDrafts.count == 1 && repository.savedDrafts.first?.trimmedMeetingPoint == Self.point)
        #expect(editor.draft.meetingPoint == Self.point && !editor.hasChanges, "the stored coach is the draft again")
        #expect(harness.errorCenter.current == nil)
    }

    /// One that is too long keeps the Save off and nothing is sent; emptied, the save clears what was stored.
    @Test func aMeetingPointTooLongIsNotSentAndAnEmptiedOneClearsIt() async {
        let (editor, store) = await makeCoachEditor(meetingPoint: Self.point)
        #expect(editor.draft.meetingPoint == Self.point && store.coach?.meetingPoint == Self.point)

        editor.draft.meetingPoint = Self.tooLong
        let refused = await editor.save()
        #expect(editor.issues == [.meetingPointTooLong] && !editor.canSave)
        #expect(refused == .notStored && repository.savedDrafts.isEmpty && harness.errorCenter.current == nil)

        editor.draft.meetingPoint = ""
        #expect(editor.canSave)
        let cleared = await editor.save()
        #expect(cleared.coach != nil && store.coach?.meetingPoint == nil && repository.stored?.meetingPoint == nil)
    }

    /// The save replaces the whole coach, so an edit of an offer made elsewhere sends the meeting point along.
    @Test func anEditOfAnOfferCarriesTheMeetingPointAlong() async {
        let (editor, store) = await makeCoachEditor(meetingPoint: Self.point)

        let applied = await editor.apply { $0.put(.fixture(id: "trial", name: "Trial", minutes: 30, euros: nil)) }

        #expect(applied && repository.savedDrafts.first?.meetingPoint == Self.point)
        #expect(store.coach?.meetingPoint == Self.point && store.coach?.offers.count == 2)
    }

    /// In the flow the meeting point is the place page's: too long, it holds Next there and nowhere else, and
    /// typed at all it is a draft worth asking about.
    @Test func theFlowsPlacePageHoldsNextWhileTheMeetingPointIsTooLong() {
        let model = flow.makeFilledModel()
        model.noteDraftChanged()
        #expect(model.allowsNext(from: .place) && model.canSubmit)

        model.editor.draft.meetingPoint = Self.tooLong
        #expect(!model.allowsNext(from: .place) && !model.canSubmit && model.allowsNext(from: .hours))
        #expect(model.blockedEarlierStep(before: .preview) == .place)
        #expect(model.blockingMessage(on: .place) == AppBranding.Coaches.Become.message(for: .meetingPointTooLong))
        #expect(model.editor.draft.placeIssues.isEmpty, "the page's own hint leaves the meeting point to its field")

        model.editor.draft.meetingPoint = Self.point
        #expect(model.allowsNext(from: .place) && model.canSubmit)
        #expect(model.preview(at: .now)?.meetingPoint == Self.point, "the last look draws it")
    }

    /// The end hands out the link of the coach the flow stored, and none before there is one.
    @Test func theEndSharesTheStoredCoachsLink() async throws {
        let model = flow.makeFilledModel()
        model.editor.draft.meetingPoint = Self.point
        #expect(model.shareLink == nil && model.storedCoach == nil)

        await model.submit()

        let stored = try #require(model.storedCoach)
        #expect(stored.meetingPoint == Self.point && stored == flow.store.coach)
        #expect(model.shareLink == CoachShareLink(coachID: stored.id).url && model.shareLink != nil)
        #expect(model.shareLink?.absoluteString == "https://api.iskra.red/coach/\(TestFixtures.user.id)")
    }
}
