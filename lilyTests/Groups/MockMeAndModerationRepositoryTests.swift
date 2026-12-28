import Foundation
import Testing
@testable import lily

@MainActor
struct MockMeAndModerationRepositoryTests {
    private let identity = FakeIdentityProvider(currentUserID: MockUsers.user(for: .apple).id)
    private let logger = SpyLogger()

    @Test func theAppleTesterIsAnOperatorWithTheTermsStampedAccepted() async throws {
        let repository = MockMeRepository(identity: identity, logger: logger)

        let account = try await repository.me()
        #expect(account.userId == identity.currentUserID && account.isOperator)
        #expect(account.acceptedTermsVersion == account.termsVersion, "stamped at creation, as Laurel stamps them")
        #expect(account.realtimeEndpoint == nil && account.attachmentsEnabled, "the mock store stands in for the bucket")

        identity.currentUserID = "mock-google"
        #expect(try await repository.me().isOperator == false)

        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await repository.me() }
    }

    /// The mock delete rehearses the contract: a replay while the job runs answers the claim again, the poll's first
    /// read still answers, then the account is deleted: the reads are the tombstone's 401 and a replay of the
    /// delete is told so in the gate's own word. With nobody signed in the delete is the bare 401, which says
    /// nothing of the account.
    @Test func theMockDeletionRunsTheContractsStateMachine() async throws {
        let repository = MockMeRepository(identity: identity, logger: logger)
        let plan = try await repository.deletionPlan()
        #expect(plan == DeletionPlan(groupsTransferring: 2,
                                     groupsDeleted: 1,
                                     eventsCancelled: 1,
                                     entriesWithdrawn: 3,
                                     tournamentsCancelled: 0,
                                     bookingsCancelled: 2,
                                     packsClosed: 1),
                "the contract's sample counts, and a pack so the seventh row is drawn")

        #expect(try await repository.deleteAccount() == .claimed)
        #expect(try await repository.deleteAccount() == .claimed)
        _ = try await repository.me()

        await #expect(throws: AppError.sessionExpired) { try await repository.me() }
        #expect(try await repository.deleteAccount() == .alreadyDeleted)
        await #expect(throws: AppError.sessionExpired) { try await repository.deletionPlan() }

        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await repository.deleteAccount() }
    }

    @Test func blocksAreKeptAndCapped() async throws {
        let repository = MockModerationRepository(logger: logger)

        #expect(try await repository.blocks().isEmpty)
        #expect(try await repository.block(userID: "u-2") == ["u-2"])
        #expect(try await repository.block(userID: "u-2") == ["u-2"])

        for index in 0..<AppConfig.Moderation.maxBlocks {
            _ = try await repository.block(userID: "u-\(index)")
        }
        await #expect(throws: AppError.blockLimitReached) { try await repository.block(userID: "one-too-many") }
        #expect(try await repository.block(userID: "u-1").count == AppConfig.Moderation.maxBlocks, "an existing block is fine")
    }

    @Test func reportsAreAcceptedAndLoggedWithoutText() async throws {
        let repository = MockModerationRepository(logger: logger)

        let report = ReportPayload(target: .group(id: "g1"), reason: .spam, comment: "secret")
        let receipt = try await repository.report(report)

        #expect(!receipt.id.isEmpty)
        #expect(logger.messages(in: .groups, at: .info) == ["Mock report filed on group g1"])
    }

    /// The backend's day: twenty new reports, the next refused with the wait until the oldest is a day old; a
    /// report already filed answers its receipt again and counts nothing.
    @Test func reportsAreCappedByTheDayAndARepeatCountsNone() async throws {
        let clock = DateClock()
        let repository = MockModerationRepository(logger: logger, now: { clock.now })
        func report(_ number: Int) async throws -> ReportReceipt {
            try await repository.report(ReportPayload(target: .group(id: "g\(number)"), reason: .spam))
        }

        let first = try await report(0)
        clock.now = clock.now.addingTimeInterval(.hour)
        for number in 1..<AppConfig.Moderation.maxReportsPerDay { _ = try await report(number) }

        #expect(try await report(0) == first, "a repeat is answered as before")
        await #expect(throws: AppError.rateLimited(retryAfter: 23 * .hour)) { try await report(99) }

        clock.now = clock.now.addingTimeInterval(23 * .hour)
        #expect(try await report(99).id != first.id, "the oldest is a day old: one more is taken")
        #expect(AppConfig.Moderation.maxReportsPerDay == 20)
    }

    /// Nobody reports themselves, and a world built without its people takes anyone else.
    @Test func aPersonIsReportedByAnyoneButThemselves() async throws {
        let world = MockGroupRepository(identity: FakeIdentityProvider(currentUserID: "me"), logger: logger)
        let repository = MockModerationRepository(logger: logger, people: world)

        await #expect(throws: AppError.reportFailed) {
            try await repository.report(ReportPayload(target: .user("me"), reason: .harassment))
        }
        let receipt = try await MockModerationRepository(logger: logger)
            .report(ReportPayload(target: .user("person-a"), reason: .harassment))
        #expect(!receipt.id.isEmpty)
        #expect(ReportTarget.user("person-a").kind.rawValue == "user" && ReportTarget.user("person-a").groupID == nil)
    }

    /// The backend's gate: a person is reportable by somebody who shares a room with them (a group, a chat, a
    /// tournament's room, the conversation with them) or a game; to anybody else they read as out of reach,
    /// whether or not the account is there.
    @Test func aPersonTheCallerNeverMetIsOutOfReach() async throws {
        let world = MockGroupRepository(identity: identity, logger: logger)
        let games = MockEventRepository(now: .now, identity: identity, logger: logger)
        games.rooms = world
        let repository = MockModerationRepository(logger: logger, people: world, events: games)
        func report(_ userID: String) async throws -> ReportReceipt {
            try await repository.report(ReportPayload(target: .user(userID), reason: .harassment))
        }

        await #expect(throws: AppError.overtaken(.personOutOfReach)) { try await report("a-stranger") }
        #expect(logger.messages(in: .groups, at: .info).mentioning("Mock report filed").isEmpty, "a refused report is not filed")

        let marta = MockGroupFixtures.memberID(for: "Marta")
        #expect(try await !report(marta).id.isEmpty, "Marta is on a roster of the caller's groups")

        let game = try #require(games.gamesOfCaller().first)
        let player = try #require(try await games.participants(eventId: game.id).first { $0.userId != identity.currentUserID })
        for groupID in world.rosters.keys { world.rosters[groupID]?.removeAll { $0.userId == player.userId } }
        #expect(try await !report(player.userId).id.isEmpty, "a game in common is enough")

        _ = world.startDirect(with: "a-stranger", name: "Stranger")
        #expect(try await !report("a-stranger").id.isEmpty, "and so is the conversation with them")
    }

    /// Somebody who left every room the two shared is out of reach, while their invite may still stand in the
    /// caller's inbox; the gate is asked before a repeat is answered, as on the backend.
    @Test func aPersonWhoLeftWhatTheTwoSharedIsOutOfReach() async throws {
        let world = MockGroupRepository(identity: identity, logger: logger)
        let repository = MockModerationRepository(logger: logger, people: world)
        let noor = MockGroupFixtures.memberID(for: MockInboxFixtures.inviterName)
        let report = ReportPayload(target: .user(noor), reason: .spam)
        #expect(try await !repository.report(report).id.isEmpty, "Noor shares rooms with the caller")

        for groupID in world.rosters.keys { world.rosters[groupID]?.removeAll { $0.userId == noor } }

        await #expect(throws: AppError.overtaken(.personOutOfReach)) { try await repository.report(report) }
    }
}
