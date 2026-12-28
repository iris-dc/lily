import Foundation
import Testing
@testable import lily

/// A system row names whoever made it as every other row does: by the name stored with it, and by "Deleted
/// user" once their account is gone, never by the placeholder the backend keeps in the name's place.
@MainActor
struct SystemRowSenderNameTests {
    private let content = SystemRowContent(links: SystemRowLinks(events: FakeEventRepository(),
                                                                 tournaments: FakeTournamentRepository(),
                                                                 eventChanges: ChangeTracker(),
                                                                 tournamentChanges: ChangeTracker(),
                                                                 coachChanges: ChangeTracker()),
                                           groupID: "g",
                                           logger: SpyLogger())

    private func row(_ kind: MessageKind, deleted: Bool?, quoting quote: ReplyQuote? = nil) -> ChatMessage {
        ChatMessage(id: "s1",
                    groupId: "g",
                    senderUserId: "u-9",
                    senderName: AppConfig.DisplayName.backendDefault,
                    deleted: deleted,
                    kind: kind,
                    eventId: kind == .eventCreated ? "e" : nil,
                    sentAt: Date(timeIntervalSince1970: 1_800_000_000),
                    replyTo: quote)
    }

    @Test func aDeletedSendersNoteReadsDeletedUser() {
        let name = AppBranding.DeletedUser.name
        let placeholder = AppConfig.DisplayName.backendDefault

        let created = content.text(for: row(.eventCreated, deleted: true))
        let pinned = content.text(for: row(.messagePinned, deleted: true, quoting: .fixture(excerpt: "Bring bibs")))
        let pinnedBare = content.text(for: row(.messagePinned, deleted: true))

        #expect(created == AppBranding.Chat.eventCreated(by: name, title: AppBranding.Chat.eventCreatedFallbackTitle))
        #expect(pinned == AppBranding.Chat.messagePinned(by: name, excerpt: "Bring bibs"))
        #expect(pinnedBare == AppBranding.Chat.messagePinned(by: name))
        #expect(![created, pinned, pinnedBare].contains { $0.contains(placeholder) })
    }

    /// An account that is there keeps the name stored with the row, whatever it is.
    @Test func aStandingSendersNoteKeepsTheStoredName() {
        let stored = AppConfig.DisplayName.backendDefault

        #expect(content.text(for: row(.messagePinned, deleted: nil)) == AppBranding.Chat.messagePinned(by: stored))
        #expect(content.text(for: row(.messagePinned, deleted: false)) == AppBranding.Chat.messagePinned(by: stored))
    }
}
