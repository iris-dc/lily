import Foundation
import Testing
@testable import lily

/// The mock answers pins and voters as the backend does once an account or a message is gone: a pin does not
/// outlive its message, and a voter whose account is gone is named by the placeholder.
extension MockChatRepositoryTests {
    private var crew: String { MockGroupFixtures.padelID }

    @Test func aPinOfAMessageOlderThanRetentionIsAnsweredToNobody() async throws {
        let repository = makeRepository()
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let page = try await repository.newest(groupID: crew)
        let standing = page.pins
        let old = ChatMessage(id: "0000OLDMESSAGE",
                              groupId: crew,
                              senderUserId: MockGroupFixtures.memberID(for: "Tom"),
                              senderName: "Tom",
                              text: "Last year's plan",
                              sentAt: now.addingTimeInterval(-AppConfig.Chat.Pins.messageLifetime - 60))
        repository.rooms[crew]?.insert(old, at: 0)
        let expired = PinnedMessage(quote: ReplyQuote(quoting: old, senderName: old.senderName), pinnedAt: old.sentAt)
        repository.pins[crew]?.insert(expired, at: 0)
        #expect(repository.pins[crew]?.count == standing.count + 1)

        #expect(try await repository.newest(groupID: crew).pins == standing, "a page lists what still stands")
        let target = try #require(page.items.first { message in
            message.isLiveMemberMessage && !standing.contains { $0.messageId == message.id }
        })
        let pinned = try await repository.pin(groupID: crew, messageID: target.id)

        #expect(pinned.pins.map(\.messageId) == standing.map(\.messageId) + [target.id])
        #expect(repository.pins[crew]?.contains(expired) == false, "left out of the list the next pin writes")
    }

    /// A pin written a moment ago of a message the room holds is untouched by the rule.
    @Test func aPinWithinRetentionStands() async throws {
        let repository = makeRepository()

        let pins = try await repository.newest(groupID: crew).pins

        #expect(!pins.isEmpty && repository.standingPins(in: crew) == repository.pins[crew])
    }

    @Test func aVoterWhoseAccountIsGoneIsNamedByThePlaceholder() async throws {
        let repository = makeRepository()
        let pollID = try #require(try await repository.newest(groupID: crew).items.first { $0.kind == .poll }?.id)
        let before = try await repository.voters(groupID: crew, messageID: pollID)
        let first = try #require(before.options.first?.voters.first)
        #expect(first.name != AppConfig.DisplayName.backendDefault)
        for groupID in groups.rosters.keys { groups.rosters[groupID]?.removeAll { $0.userId == first.userId } }

        let after = try await repository.voters(groupID: crew, messageID: pollID)

        let renamed = try #require(after.options.first?.voters.first)
        #expect(renamed.userId == first.userId && renamed.name == AppConfig.DisplayName.backendDefault)
        #expect(after.options.first?.voters.dropFirst().map(\.name) == before.options.first?.voters.dropFirst().map(\.name))
    }
}
