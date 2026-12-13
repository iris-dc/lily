import Foundation
import Testing
@testable import lily

/// An offer's packs in the mock, by the contact plan's 4.1: saved with the coach, read by everyone, held to the
/// backend's rules, and an offer that a pack holds can be neither removed nor re-timed: a request that waits,
/// and an approved pack until every session of it has taken place.
@MainActor
struct MockOfferPacksTests {
    private let coaching = MockCoachWorld(callerIsCoach: true)
    private var mock: MockCoachRepository { coaching.mock }
    private let lesson = MockCoachFixtures.callerLessonID
    private let piotr = MockCoachFixtures.piotrPackRequestID
    private let mia = MockCoachFixtures.miaPackID
    private var caller: String { TestFixtures.user.id }

    /// The caller's coach as a draft whose one offer is the stored lesson with the changes a test makes.
    private func draft(minutes: Int = 60,
                       name: String = "Lesson",
                       euros: Decimal = 40,
                       packs: [OfferPack]? = nil) async throws -> CoachDraft {
        var draft = CoachDraft(coach: try #require(try await mock.coach()))
        draft.offers = [.fixture(id: lesson, name: name, minutes: minutes, euros: euros, packs: packs)]
        return draft
    }

    /// A first save stores the packs with the offer, and every read of the coach carries them.
    @Test func packsAreSavedWithTheCoachAndReadByEveryone() async throws {
        let world = MockCoachWorld()
        var draft = CoachDraft.fixture()
        draft.offers = [.fixture(name: "Lesson", euros: 40, packs: [.fixture(sessions: 5, euros: 180)])]

        let saved = try await world.mock.save(draft)
        #expect(saved.offers.first?.packs == [.fixture(sessions: 5, euros: 180)])
        #expect(try await world.mock.coach(id: caller).offers.first?.packs == saved.offers.first?.packs, "the public read")
        let listed = try await world.mock.coaches(near: nil, type: nil).first { $0.id == caller }
        #expect(listed?.offers.first?.saving(with: .fixture(sessions: 5, euros: 180)) == 10)

        draft.offers = [.fixture(name: "Lesson", euros: 40)]
        #expect(try await world.mock.save(draft).offers.first?.packs == nil, "a save without packs leaves the offer with none")
    }

    /// Packs the validation refuses are a bare 400, which reads as the route's fallback, and nothing is stored.
    @Test func packsTheBackendWouldRefuseAreTheRoutesFallback() async throws {
        let before = try #require(try await mock.coach())
        let refused: [[OfferPack]] = [[.fixture(sessions: 5, euros: 201)], [.fixture(sessions: 1, euros: 30)],
                                      [.fixture(sessions: 5, euros: 180), .fixture(sessions: 5, euros: 170)],
                                      [2, 3, 4, 5].map { OfferPack.fixture(sessions: $0, euros: 70) }]
        for packs in refused {
            let broken = try await draft(packs: packs)
            await #expect(throws: AppError.coachUpdateFailed, "\(packs.map(\.sessions))") { try await mock.save(broken) }
        }
        #expect(try await mock.coach() == before)
    }

    /// While Piotr's request waits and Mia's pack has sessions left, the lesson keeps its place and its length;
    /// its name, its price and its packs may change, and the packs people asked for stay as they were asked.
    @Test func anOfferALivePackNamesIsNeitherRemovedNorRetimed() async throws {
        let before = try #require(try await mock.coach())
        let retimed = try await draft(minutes: 90, packs: before.offers[0].packs)
        var removed = retimed
        removed.offers = [.fixture(id: CoachOffer.newID(), name: "Clinic", minutes: 60, euros: 40)]

        await #expect(throws: AppError.offerHasPacks) { try await mock.save(retimed) }
        await #expect(throws: AppError.offerHasPacks) { try await mock.save(removed) }
        #expect(try await mock.coach() == before, "nothing was stored")

        let renamed = try await mock.save(try await draft(name: "Private lesson", euros: 50))
        #expect(renamed.offers.map(\.name) == ["Private lesson"] && renamed.offers[0].packs == nil)
        #expect(renamed.offers[0].price == Price(amount: 50, currencyCode: "EUR"))
        let asked = try await mock.pack(coachID: caller, id: piotr)
        #expect(asked.offer.name == "Lesson" && asked.terms == OfferPack.fixture(sessions: 5, euros: 180))
        #expect(try await mock.approve(coachID: caller, id: piotr).status == .active, "a request outlives the pack's listing")
    }

    /// The coach ends the packs first: a declined request and a closed pack hold nothing.
    @Test func anOfferIsFreeOnceItsPacksHaveEnded() async throws {
        let retimed = try await draft(minutes: 90)

        _ = try await mock.decline(coachID: caller, id: piotr)
        await #expect(throws: AppError.offerHasPacks, "Mia's pack still has sessions left") { try await mock.save(retimed) }
        _ = try await mock.close(coachID: caller, id: mia)
        #expect(try await mock.save(retimed).offers.map(\.minutes) == [90])
    }

    /// An approved pack whose sessions are all taken still holds its offer while one of them is ahead: a
    /// session cancelled before its start comes back to the pack, at the pack's length. Once every one of them
    /// has started the pack is finished: it holds nothing, and the next read closes it.
    @Test func aPackHoldsItsOfferUntilEveryOneOfItsSessionsHasStarted() async throws {
        _ = try await mock.decline(coachID: caller, id: piotr)
        let last = try #require(coaching.bookRestOfMiasPack())
        let full = try await mock.pack(coachID: caller, id: mia)
        #expect(full.status == .active && full.remaining == 0 && !full.canBook)
        let retimed = try await draft(minutes: 90)

        await #expect(throws: AppError.offerHasPacks, "none left, but booked ahead: one can still come back") {
            try await mock.save(retimed)
        }
        coaching.clock.now = last - 1
        await #expect(throws: AppError.offerHasPacks, "the last session has not started") { try await mock.save(retimed) }

        coaching.clock.now = last
        #expect(try await mock.save(retimed).offers.map(\.minutes) == [90])
        #expect(try await mock.pack(coachID: caller, id: mia).status == .closed, "and the next read closes the pack")
    }

    /// The wording of the refusal and the code that carries it.
    @Test func theRefusalNamesWhatToDoFirst() {
        let message = ErrorMessageMapper.message(for: .offerHasPacks)
        #expect(message.title == "This offer has packs")
        #expect(message.body.hasPrefix("Someone asked for a pack of this offer") && message.body.hasSuffix("change its length."))
        let refusal = APIError.http(status: 409, body: APIErrorBody(code: "OFFER_HAS_PACKS", message: "m"))
        #expect(refusal.appError(fallback: .coachUpdateFailed) == .offerHasPacks)
    }
}
