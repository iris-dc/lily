import Testing
@testable import lily

/// A form whose first create left its outcome unknown and whose draft was edited before the next: what the lookup
/// then finds under the id may be the first attempt's, stored with what that one sent, so the draft goes onto it.
@MainActor
struct CreateFlowEditedDraftTests {
    private struct Item: Identifiable, Equatable {
        let id: String
    }

    @MainActor
    private final class Backend {
        var lookup: Result<Item, any Error> = .failure(AppError.network)
        var updates = 0
        var reported: [AppError] = []
    }

    private let logger = SpyLogger()
    private let backend = Backend()
    private let flow: CreateFlow<Item>

    init() {
        let backend = self.backend
        flow = CreateFlow(noun: "thing",
                          category: .events,
                          logger: logger,
                          tryAgainDelay: .zero,
                          report: { backend.reported.append(AppError.wrapping($0)) },
                          leavesOutcomeUnknown: { $0 == .network || $0 == .eventCreationFailed },
                          notFound: .eventNotFound,
                          lookup: { _ in try backend.lookup.get() },
                          isOurs: { _ in true })
    }

    /// One attempt of the form, which sends `details` and loses its answer.
    private func submitLosingTheAnswer(_ details: String) async -> Item? {
        await flow.submit(clientID: "c-1",
                          details: details,
                          describing: { _ in "" },
                          send: { throw AppError.network },
                          update: { [backend] in
                              backend.updates += 1
                              return Item(id: "updated")
                          })
    }

    /// The finding's journey: the create and its lookup are both lost, the host corrects the time, the second
    /// create's answer is lost as well and the lookup finds the game: it is updated, not taken as it stands.
    @Test func aLostAnswerAfterAnEditedDraftUpdatesWhatTheLookupFinds() async {
        let first = await submitLosingTheAnswer("at six")
        #expect(first == nil && backend.reported == [.network], "nobody knows what became of it")

        backend.lookup = .success(Item(id: "stored"))
        let second = await submitLosingTheAnswer("at seven")

        #expect(second == Item(id: "updated") && backend.updates == 1)
        #expect(backend.reported == [.network], "the second attempt reports nothing")
        #expect(logger.count(in: .events, at: .warning, mentioning: "c-1", "other details") == 1)
        #expect(logger.count(in: .events, at: .info, mentioning: "landed") == 0, "never taken for the draft")
    }

    @Test func aLostAnswerAfterTheSameDraftIsLandedWithoutAnUpdate() async {
        _ = await submitLosingTheAnswer("at six")

        backend.lookup = .success(Item(id: "stored"))
        let second = await submitLosingTheAnswer("at six")

        #expect(second == Item(id: "stored") && backend.updates == 0)
        #expect(logger.count(in: .events, at: .info, mentioning: "landed", "stored") == 1)
    }

    /// The lookup said nothing lies under the id: that attempt is settled, and its details are no "earlier
    /// sending" for the next one.
    @Test func anAttemptKnownNotToHaveLandedIsNotRemembered() async {
        backend.lookup = .failure(AppError.eventNotFound)
        _ = await submitLosingTheAnswer("at six")

        backend.lookup = .success(Item(id: "stored"))
        let second = await submitLosingTheAnswer("at seven")

        #expect(second == Item(id: "stored") && backend.updates == 0)
    }

    /// A caller that names no details (the group chat's sheet settles an edited draft itself) is never updated
    /// on a lookup.
    @Test func aSubmitWithoutDetailsNeverUpdatesOnALookup() async {
        func submit() async -> Item? {
            await flow.submit(clientID: "c-1",
                              describing: { _ in "" },
                              send: { throw AppError.network },
                              update: { [backend] in
                                  backend.updates += 1
                                  return Item(id: "updated")
                              })
        }
        _ = await submit()
        backend.lookup = .success(Item(id: "stored"))

        let second = await submit()

        #expect(second == Item(id: "stored") && backend.updates == 0)
    }

    @Test func theMemoryComparesWhatWasSent() {
        let attempts = UnsettledAttempts()
        #expect(!attempts.holdsOther(than: "a"), "nothing sent yet")

        attempts.note("a")
        attempts.note("a")
        #expect(!attempts.holdsOther(than: "a") && attempts.holdsOther(than: "b"))
        #expect(attempts.holdsOther(than: 1), "another kind of details is other details")
    }
}
