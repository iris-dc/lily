import Foundation
import Testing
@testable import lily

/// What Home says about Premium, when, and how often.
@MainActor
struct PremiumMomentsTests {
    private let repository = FakePremiumRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let snapshots = InMemoryListSnapshotStore()
    private let logger = SpyLogger()
    private let clock = DateClock(PremiumSamples.now)
    private let store: PremiumStore

    init() {
        store = PremiumStore(repository: repository, purchaser: FakePremiumPurchaser(), identity: identity, logger: logger)
    }

    private func makeMoments(startingGames: Int = 0, isEnabled: Bool = true) -> PremiumMoments {
        let clock = clock
        return PremiumMoments(store: store,
                              identity: identity,
                              snapshots: snapshots,
                              logger: logger,
                              startingGames: startingGames,
                              isEnabled: isEnabled) { clock.now }
    }

    private func know(_ state: PremiumState) async throws {
        repository.stateResult = .success(state)
        try await store.load()
    }

    @Test func nothingIsSaidUntilTheStateIsKnown() {
        let moments = makeMoments(startingGames: 9)

        moments.noteJoinedGame("game-1")

        #expect(moments.card == nil, "the backend has not said whether the caller is a member")
    }

    @Test func theTenthJoinedGameRaisesTheCardOnceAndClosingItIsFinal() async throws {
        try await know(.none)
        let moments = makeMoments(startingGames: 8)

        moments.noteJoinedGame("game-2")
        #expect(moments.card == nil)
        moments.noteJoinedGame("game-3")
        #expect(moments.card == .milestone(games: 10))
        #expect(logger.count(in: .premium, at: .info, mentioning: "Milestone", "10") == 1)

        moments.close(.milestone(games: 10))
        moments.noteJoinedGame("game-4")
        #expect(moments.card == nil)
    }

    @Test func twoMilestoneCardsNeverComeWithinTheInterval() async throws {
        try await know(.none)
        let moments = makeMoments(startingGames: 9)
        moments.noteJoinedGame("game-5")
        moments.close(.milestone(games: 10))

        (11...25).forEach { moments.noteJoinedGame("later-\($0)") }
        #expect(moments.card == nil, "the twenty-fifth game came inside the interval")

        clock.now = PremiumSamples.now.addingTimeInterval(AppConfig.Premium.momentInterval)
        moments.noteJoinedGame("game-7")
        #expect(moments.card == .milestone(games: 25))
    }

    @Test func aGameLeftAndJoinedAgainCountsOnce() async throws {
        try await know(.none)
        let moments = makeMoments(startingGames: 9)

        moments.noteJoinedGame("same")
        moments.close(.milestone(games: 10))
        clock.now = PremiumSamples.now.addingTimeInterval(AppConfig.Premium.momentInterval)
        (11...24).forEach { moments.noteJoinedGame("later-\($0)") }
        moments.noteJoinedGame("same")
        #expect(moments.card == nil, "twenty-four games, one of them joined twice")

        moments.noteJoinedGame("another")
        #expect(moments.card == .milestone(games: 25))
    }

    @Test func aMilestoneHeldBackAtTheLastCountedGameIsSaidAtALaterJoin() async throws {
        try await know(.none)
        let moments = makeMoments(startingGames: 98)
        moments.noteJoinedGame("ninety-ninth")
        #expect(moments.card == .milestone(games: 50), "the highest reached")
        moments.noteJoinedGame("hundredth")
        moments.close(.milestone(games: 50))
        #expect(moments.card == nil, "a card stood when the hundredth came")

        clock.now = PremiumSamples.now.addingTimeInterval(AppConfig.Premium.momentInterval)
        moments.noteJoinedGame("one more")

        #expect(moments.card == .milestone(games: 100))
    }

    @Test func aMemberIsToldNothing() async throws {
        try await know(.premium(until: PremiumSamples.later))
        let moments = makeMoments(startingGames: 9)

        moments.noteJoinedGame("game-8")

        #expect(moments.card == nil)
    }

    @Test func anEndedTrialIsSaidOncePerSubscriptionAndComesBeforeAMilestone() async throws {
        try await know(.lapsed(at: PremiumSamples.now))
        let moments = makeMoments(startingGames: 9)
        moments.noteJoinedGame("game-9")
        #expect(moments.card == .lapsed(trial: true))

        moments.close(.lapsed(trial: true))
        #expect(moments.card == .milestone(games: 10))

        try await know(.lapsed(at: PremiumSamples.later, trial: false))
        #expect(moments.card == .lapsed(trial: false), "another subscription ran out")
    }

    @Test func theRecordIsKeptForTheCallerAndGoesWithTheSession() async throws {
        try await know(.none)
        let first = makeMoments(startingGames: 9)
        first.noteJoinedGame("game-10")

        #expect(makeMoments().card == .milestone(games: 10), "what the device kept is read again")

        let key = ListSnapshotKey(list: AppConfig.Lists.premiumMomentsSnapshot, userID: TestFixtures.user.id)
        let kept = snapshots.load(PremiumMomentsRecord.self, for: key)
        #expect(kept?.joinedGames == 10)
        first.sessionDidEnd()
        identity.currentUserID = nil
        #expect(first.card == nil)
        first.noteJoinedGame("game-11")
        #expect(snapshots.load(PremiumMomentsRecord.self, for: key) == kept, "a guest's join counts for nobody")
    }

    @Test func aBuildWithoutPremiumCountsAndSaysNothing() async throws {
        try await know(.lapsed(at: PremiumSamples.now))
        let moments = makeMoments(startingGames: 9, isEnabled: false)

        moments.noteJoinedGame("game-12")

        #expect(moments.card == nil)
        #expect(snapshots.load(PremiumMomentsRecord.self,
                               for: ListSnapshotKey(list: AppConfig.Lists.premiumMomentsSnapshot,
                                                    userID: TestFixtures.user.id)) == nil, "nothing was counted")
    }
}

/// The welcome offer: for whom, when, and once.
@MainActor
struct PremiumWelcomeTests {
    private let repository = FakePremiumRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let snapshots = InMemoryListSnapshotStore()
    private let logger = SpyLogger()
    private let purchaser = FakePremiumPurchaser()
    private let store: PremiumStore

    init() {
        store = PremiumStore(repository: repository, purchaser: purchaser, identity: identity, logger: logger)
        purchaser.purchaseResult = .success(.bought(PremiumSamples.receipt()))
    }

    private func makeWelcome(isEnabled: Bool = true) -> PremiumWelcome {
        PremiumWelcome(store: store, identity: identity, snapshots: snapshots, logger: logger, isEnabled: isEnabled)
    }

    @Test func anAccountThatSignsInToAnExistingAccountIsNotOffered() {
        let welcome = makeWelcome()

        welcome.sessionDidSignIn(overShell: false, isNewAccount: false)

        #expect(!welcome.isDue)
    }

    @Test func aRegistrationOnTheLandingIsOfferedAtOnceAndClosingIsFinal() {
        let welcome = makeWelcome()

        welcome.sessionDidSignIn(overShell: false, isNewAccount: true)
        #expect(welcome.isDue)

        welcome.settle()
        #expect(!welcome.isDue)
        #expect(!makeWelcome().isDue, "the next launch does not offer again")
    }

    @Test func aRegistrationInsideTheAppIsOfferedAtTheNextLaunch() {
        let welcome = makeWelcome()

        welcome.sessionDidSignIn(overShell: true, isNewAccount: true)
        #expect(!welcome.isDue)

        #expect(makeWelcome().isDue)
    }

    @Test func aMemberTheBackendKnowsAndABuildWithoutPremiumAreNeverOffered() async throws {
        let off = makeWelcome(isEnabled: false)
        off.sessionDidSignIn(overShell: false, isNewAccount: true)
        #expect(!off.isDue && !makeWelcome().isDue)

        let welcome = makeWelcome()
        welcome.sessionDidSignIn(overShell: false, isNewAccount: true)
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        try await store.load()
        #expect(!welcome.isDue)
    }

    @Test func aMemberFoundWhileTheOfferIsUpIsNotOfferedAgain() async throws {
        let welcome = makeWelcome()
        welcome.sessionDidSignIn(overShell: false, isNewAccount: true)
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        try await store.load()

        welcome.dropIfMember()

        #expect(!makeWelcome().isDue, "what was kept for the next launch went with it")
    }

    @Test func whoSubscribesOnThePageKeepsItForItsWelcome() async throws {
        let welcome = makeWelcome()
        welcome.sessionDidSignIn(overShell: false, isNewAccount: true)

        _ = try await store.buy(PremiumSamples.yearly)
        welcome.dropIfMember()

        #expect(store.isPremium && welcome.isDue, "the page ends with the welcome, and is closed by its own buttons")
        #expect(!makeWelcome().isDue, "a launch that follows a page nobody closed offers a member nothing")
        welcome.settle()
        #expect(!welcome.isDue && !makeWelcome().isDue)
    }

    @Test func aSubscriptionMadeElsewhereDropsTheOfferKeptForTheNextLaunch() async throws {
        let welcome = makeWelcome()
        welcome.sessionDidSignIn(overShell: true, isNewAccount: true)
        welcome.dropIfMember()
        #expect(makeWelcome().isDue, "no member yet: the offer is still owed")

        _ = try await store.buy(PremiumSamples.yearly)
        welcome.dropIfMember()

        #expect(!makeWelcome().isDue)
        #expect(logger.count(in: .premium, at: .info, mentioning: "welcome offer is dropped") == 1)
        welcome.dropIfMember()
        #expect(logger.count(in: .premium, at: .info, mentioning: "welcome offer is dropped") == 1, "said once")
    }

    @Test func theSessionsEndTakesTheOfferAway() {
        let welcome = makeWelcome()
        welcome.sessionDidSignIn(overShell: false, isNewAccount: true)

        welcome.sessionDidEnd()

        #expect(!welcome.isDue)
    }
}
