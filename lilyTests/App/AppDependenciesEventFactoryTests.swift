import Foundation
import Testing
@testable import lily

/// How the composition root builds the create-event flow for the two places it opens from, and what it tells
/// Home's list of a game written on any screen.
@MainActor
struct AppDependenciesEventFactoryTests {
    /// The create sheet opened from a group is locked to it; from Explore the host chooses.
    @Test func createEventViewModelTakesTheLockedGroup() throws {
        let dependencies = makePreviewDependencies()
        let kickers = try #require(MockGroupFixtures.ref(for: MockGroupFixtures.kickersID))

        let locked = dependencies.makeCreateEventViewModel(onCreated: { _ in }, lockedGroup: kickers)
        let free = dependencies.makeCreateEventViewModel(onCreated: { _ in })

        #expect(locked.lockedGroup == kickers && locked.draft.group == kickers)
        #expect(free.lockedGroup == nil && free.draft.group == nil)
    }

    /// A join on a detail no list of Home's stands behind (Explore, Chats, a profile, the Coaches tab) reaches
    /// Home's own games as a write too, not only as a change to read: the list then holds it over an answer the
    /// backend's index lags with.
    @Test func aJoinMadeOnAnyDetailIsNotedByHomesList() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let listed = try await dependencies.eventRepository.events(in: .upcoming, near: nil)
        let open = try #require(listed.first { !$0.participates && !$0.isFull })
        let detail = dependencies.makeEventDetailViewModel(for: open) { _ in }
        #expect(dependencies.lists.homeEvents.paging.ownWrites.isEmpty)

        await detail.join()

        #expect(detail.event.participates)
        #expect(dependencies.lists.homeEvents.paging.ownWrites[open.id]?.event.participates == true)
    }

    /// A game made from Explore's "+" or a group's page is the caller's own as well.
    @Test func aGameMadeOnAnyScreenIsNotedByHomesList() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let made = Recorded<SportEvent>()
        let create = dependencies.makeCreateEventViewModel(onCreated: made.record)
        create.draft.fillRequired(coordinate: AppConfig.Location.mockCenter)

        await create.submit()

        let event = try #require(made.values.first)
        #expect(dependencies.lists.homeEvents.paging.ownWrites[event.id]?.event == event)
    }

    /// `-mock-events-fail` is read only together with `-mock-events`: alone it selects the remote repository.
    @Test func mockEventsFailMakesTheFirstMockLoadFailAndTheDefaultDoesNot() async throws {
        let flags = AppConfig.LaunchArguments.self
        let failing = AppDependencies.makeDefault(arguments: [flags.mockEvents, flags.mockEventsFail],
                                                  defaults: makeTestDefaults())
        let failingEvents = try #require(failing.eventRepository as? MockEventRepository)

        await #expect(throws: AppError.network) { try await failingEvents.events(in: .upcoming, near: nil) }
        #expect(try await failingEvents.events(in: .upcoming, near: nil).isEmpty == false)

        let plain = AppDependencies.makeDefault(arguments: [flags.mockEvents], defaults: makeTestDefaults())
        let plainEvents = try #require(plain.eventRepository as? MockEventRepository)
        #expect(try await plainEvents.events(in: .upcoming, near: nil).isEmpty == false)

        let remote = AppDependencies.makeDefault(arguments: [flags.mockEventsFail], defaults: makeTestDefaults())
        #expect(remote.eventRepository is RemoteEventRepository)
    }
}
