import Foundation
import Testing
@testable import lily

/// What the delete-account flow reads of the caller's subscription, and a purchase that names no account or
/// another one, which is handed to the backend like the caller's own: whose it is, is the backend's to say.
@MainActor
struct PremiumStoreBillingTests {
    private let repository = FakePremiumRepository()
    private let purchaser = FakePremiumPurchaser()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let store: PremiumStore

    /// On the samples' clock, never the wall's: a record that runs until `PremiumSamples.later` is read again
    /// once that day has come.
    init() {
        store = PremiumStore(repository: repository,
                             purchaser: purchaser,
                             identity: identity,
                             logger: logger,
                             sleep: { _ in },
                             now: { PremiumSamples.now })
    }

    /// The state's read is the shell's last step and may have failed or not run yet: until someone answers, the
    /// caller is not "no member".
    @Test func aCallerWhoseStateIsUnreadIsNotTreatedAsNoMemberOnTheDeletePage() async {
        #expect(store.billing == .unknown, "nobody has asked yet")
        repository.stateResult = .failure(.network)

        await store.readBilling()

        #expect(store.billing == .unknown, "a read that failed says nothing")
        #expect(repository.stateCount == 1 && purchaser.receiptsCount == 1)
        #expect(logger.count(in: .premium, at: .warning, mentioning: "not read before the account's deletion") == 1)
    }

    @Test func theDeletePageReadsTheStateNobodyReadAndThenKnows() async {
        await store.readBilling()
        #expect(store.billing == .none && repository.stateCount == 1, "the backend says no member, the device holds nothing")

        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        store.sessionDidEnd()
        #expect(store.billing == .unknown, "the next account starts unread")
        await store.readBilling()
        #expect(store.billing == .subscribed)
    }

    @Test func aStateAlreadyReadIsNotAskedForAgain() async throws {
        try await store.load()

        await store.readBilling()

        #expect(repository.stateCount == 1 && store.billing == .none)
    }

    /// A purchase the device holds for the caller is billed whatever the backend says or fails to say: one whose
    /// claim never landed, or a state that cannot be read offline.
    @Test func aPurchaseHeldForTheCallerOnTheDeviceIsASubscription() async {
        purchaser.held = [PremiumSamples.receipt(id: 3)]
        repository.stateResult = .failure(.network)
        await store.readBilling()
        #expect(store.billing == .subscribed)

        repository.stateResult = .success(.none)
        await store.readBilling()
        #expect(store.isKnown && !store.isPremium && store.billing == .subscribed)
    }

    @Test func aPurchaseHeldForSomeoneElseOrNobodyIsNotTheCallers() async {
        purchaser.held = [PremiumSamples.receipt(id: 3, for: "someone-else"), PremiumSamples.receipt(id: 4, for: nil)]

        await store.readBilling()

        #expect(store.billing == .none && store.holdsPurchase == false)
    }

    @Test func anAnswerForAnAccountThatLeftMeanwhileIsDropped() async {
        purchaser.held = [PremiumSamples.receipt(id: 3)]
        identity.currentUserID = nil
        await store.readBilling()
        #expect(store.holdsPurchase == nil && purchaser.receiptsCount == 0, "a guest is asked nothing")
    }

    // MARK: A purchase that names no account, or another one

    /// A subscription started or changed on the store's own pages carries no account. Whose it is, is the
    /// backend's to say: on "Restore purchases" it is handed over, and taken where the backend takes it.
    @Test func restoreHandsOverAPurchaseMadeUnderNoAccount() async throws {
        purchaser.held = [PremiumSamples.receipt(id: 8, for: nil)]

        try await store.restore()

        #expect(repository.claims == ["signed-8"] && store.isPremium && store.boughtHere)
        #expect(purchaser.finished == [8])
    }

    /// One bought under an account that was deleted since is taken by whoever presents it first: the backend
    /// decides, so it is handed over like any other.
    @Test func restoreHandsOverAPurchaseMadeUnderAnotherAccountToo() async throws {
        purchaser.held = [PremiumSamples.receipt(id: 6, for: "someone-who-left")]

        try await store.restore()

        #expect(repository.claims == ["signed-6"] && store.isPremium && store.boughtHere)
    }

    /// The backend's refusal is the answer "another account's": with nothing restored, the caller who asked is
    /// told so, and is no buyer.
    @Test func aRefusalIsToldWhenNothingWasRestored() async {
        purchaser.held = [PremiumSamples.receipt(id: 8, for: nil), PremiumSamples.receipt(id: 9, for: "someone-else")]
        repository.claimResult = .failure(.premium(.notYours))

        await #expect(throws: AppError.premium(.notYours)) { try await store.restore() }

        #expect(repository.claims == ["signed-8", "signed-9"] && !store.isPremium && !store.boughtHere)
        #expect(purchaser.finished == [8, 9], "refused for good: the store is told each is done with")
    }

    /// Beside a purchase that was taken, another account's is nothing to hear of.
    @Test func aRefusalBesideAPurchaseThatWasTakenIsNotTold() async throws {
        purchaser.held = [PremiumSamples.receipt(id: 9, for: "someone-else", expires: PremiumSamples.muchLater),
                          PremiumSamples.receipt(id: 4)]
        repository.claimVerdicts = ["signed-9": .premium(.notYours)]

        try await store.restore()

        #expect(repository.claims == ["signed-4", "signed-9"], "the caller's own is asked first")
        #expect(store.isPremium && store.boughtHere)
    }

    /// No connection while another's is handed over: the caller asked and is no member, so that is the answer;
    /// the purchase stays open with the store for the next restore.
    @Test func aLostConnectionWhileHandingOverOneThatIsNotTheCallersIsToldAsItIs() async {
        purchaser.held = [PremiumSamples.receipt(id: 8, for: nil)]
        repository.claimResult = .failure(.network)

        await #expect(throws: AppError.network) { try await store.restore() }

        #expect(!store.isPremium && !store.boughtHere && purchaser.finished.isEmpty)
    }

    /// The session's own run hands it over too: a renewal made on the store's pages while the app was closed
    /// reaches the backend at the next launch, with nobody asking.
    @Test func aPurchaseMadeUnderNoAccountIsHandedOverAtLaunchToo() async {
        purchaser.held = [PremiumSamples.receipt(id: 8, for: nil)]

        await store.settle()

        #expect(repository.claims == ["signed-8"] && store.isPremium && purchaser.finished == [8])
        #expect(!store.boughtHere, "nobody tapped anything")
    }

    /// The caller's own purchase made them a member for as long as the other runs: there is nothing to ask.
    @Test func oneTheRecordAlreadyRunsAsLongAsIsLeftAlone() async throws {
        purchaser.held = [PremiumSamples.receipt(id: 4), PremiumSamples.receipt(id: 8, for: nil)]

        try await store.restore()

        #expect(repository.claims == ["signed-4"])
    }
}
