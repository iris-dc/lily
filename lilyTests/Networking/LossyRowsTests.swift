import Foundation
import Testing
@testable import lily

/// A list the backend answers is read row by row: a row the app cannot read (an instant out of the range
/// ISO-8601 has four digits for) is left out and logged by its place, its kind and its id, and the rest of the list
/// reaches the screen. One object, or a list that is no list, still fails as a whole.
@MainActor
struct LossyRowsTests {
    private let logger = SpyLogger()
    private static let yearZero = "-0001-01-01T00:00:00Z"
    private static let yearTenThousand = "+10000-01-01T00:00:00Z"

    private func makeClient(_ backend: StubBackend) -> URLSessionAPIClient {
        URLSessionAPIClient(session: backend.makeSession(),
                            baseURL: backend.baseURL,
                            identity: FakeIdentityProvider(),
                            appVersion: AppVersion(marketing: "1.0", build: "42"),
                            logger: logger)
    }

    /// The contract's tournament under another id, its registration closing when `closesAt` says.
    private static func tournament(id: String, closesAt: String = "2026-10-16T10:00:00Z") -> String {
        ContractSamples.tournament
            .replacingOccurrences(of: "9c1f2e3d-4b5a-4c6d-8e7f-0a1b2c3d4e5f", with: id)
            .replacingOccurrences(of: #""registrationClosesAt":"2026-10-16T10:00:00Z""#,
                                  with: #""registrationClosesAt":"\#(closesAt)""#)
    }

    /// The contract's game under another id, starting when `startsAt` says.
    private static func event(id: String, startsAt: String = "2026-09-13T17:00:00Z") -> String {
        ContractSamples.event
            .replacingOccurrences(of: "evt_01J", with: id)
            .replacingOccurrences(of: #""startsAt":"2026-09-13T17:00:00Z""#, with: #""startsAt":"\#(startsAt)""#)
    }

    private func droppedLines(mentioning parts: String...) -> [String] {
        logger.messages(in: .network, at: .warning).mentioning(["left out"] + parts)
    }

    @Test func aPageWithARowTheAppCannotReadYieldsTheOtherRows() async throws {
        let rows = [Self.tournament(id: "t-1"), Self.tournament(id: "t-2", closesAt: Self.yearZero), Self.tournament(id: "t-3")]
        let backend = StubBackend(json: #"{"items":[\#(rows.joined(separator: ","))],"nextCursor":"c2"}"#)

        let page = try await makeClient(backend).send(APIRequest<Page<Tournament>>.get(AppConfig.API.Paths.tournaments))

        #expect(page.items.map(\.id) == ["t-1", "t-3"] && page.nextCursor == "c2")
        #expect(droppedLines().count == 1)
        #expect(droppedLines(mentioning: "GET /api/tournaments", "row 1", "Tournament", "t-2").count == 1)
        #expect(!logger.entries.contains { $0.message.contains("-0001") || $0.message.contains("Kickers Cup") },
                "the line names the row, never what it holds")
        #expect(logger.messages(in: .network, at: .error).isEmpty, "the answer was read")
    }

    /// A list that had rows and keeps none is no bad row but a contract that moved: the answer fails, as it did
    /// before lists were read row by row, under one error line with the list's kind and the number of its rows.
    @Test func aPageWhoseEveryRowIsUnreadableFailsUnderOneErrorLine() async {
        let rows = [Self.tournament(id: "t-1", closesAt: Self.yearZero),
                    Self.tournament(id: "t-2", closesAt: Self.yearTenThousand)]
        let backend = StubBackend(json: #"{"items":[\#(rows.joined(separator: ","))],"nextCursor":"c2"}"#)

        await #expect(throws: APIError.decodingFailed) {
            try await makeClient(backend).send(APIRequest<Page<Tournament>>.get(AppConfig.API.Paths.tournaments))
        }

        let errors = logger.messages(in: .network, at: .error)
        #expect(errors.count == 1)
        #expect(errors.mentioning(["GET /api/tournaments", "Tournament list", "2 rows", "none of which decodes"]).count == 1)
        #expect(droppedLines().isEmpty, "one line for the list, none per row")
        #expect(!logger.entries.contains { $0.message.contains("-0001") || $0.message.contains("Kickers Cup") })
    }

    /// One row is a list that had rows: read, it is the list; unreadable, the answer fails like any other.
    @Test func aPageOfOneUnreadableRowFails() async {
        let backend = StubBackend(json: #"{"items":[\#(Self.tournament(id: "t-1", closesAt: Self.yearZero))]}"#)

        await #expect(throws: APIError.decodingFailed) {
            try await makeClient(backend).send(APIRequest<Page<Tournament>>.get(AppConfig.API.Paths.tournaments))
        }
        #expect(logger.messages(in: .network, at: .error).mentioning(["Tournament list", "1 rows"]).count == 1)
    }

    /// An empty list from the backend is an answer: nothing to read, nothing lost, nothing logged.
    @Test func anEmptyPageStaysEmpty() async throws {
        let paged = StubBackend(json: #"{"items":[]}"#)
        let bare = StubBackend(json: "[]")

        let page = try await makeClient(paged).send(APIRequest<Page<Tournament>>.get(AppConfig.API.Paths.tournaments))
        let events = try await makeClient(bare).send(APIRequest<[SportEvent]>.get(AppConfig.API.Paths.events))

        #expect(page.items.isEmpty && page.nextCursor == nil && events.isEmpty)
        #expect(logger.messages(in: .network, at: .warning).isEmpty && logger.messages(in: .network, at: .error).isEmpty)
    }

    @Test func aBareListWhoseEveryRowIsUnreadableFails() async {
        let rows = [Self.event(id: "evt-1", startsAt: Self.yearZero), "null", "7"]
        let backend = StubBackend(json: "[\(rows.joined(separator: ","))]")

        await #expect(throws: APIError.decodingFailed) {
            try await makeClient(backend).send(APIRequest<[SportEvent]>.get(AppConfig.API.Paths.events))
        }
        #expect(logger.messages(in: .network, at: .error).mentioning(["GET /api/events", "SportEvent list", "3 rows"]).count == 1)
    }

    /// The inbox's page follows the same rule: its one notice unreadable, the page fails and the markers with it.
    @Test func anInboxPageWhoseEveryNoticeIsUnreadableFails() async {
        let invite = ContractSamples.eventInviteItem
            .replacingOccurrences(of: #""startsAt":"2026-11-16T18:00:00Z""#, with: #""startsAt":"\#(Self.yearZero)""#)
        let backend = StubBackend(json: #"{"items":[\#(invite)],"hasMore":false}"#)

        await #expect(throws: APIError.decodingFailed) {
            try await makeClient(backend).send(APIRequest<InboxPage>.get(AppConfig.API.Paths.inbox))
        }
        #expect(logger.messages(in: .network, at: .error).mentioning(["InboxItem list", "1 rows"]).count == 1)
    }

    /// A page kept on disk whose every row is unreadable is no page: whoever reads it starts without one.
    @Test func aDecoderWithNoNoteFailsOnAListItReadsNoneOf() {
        let json = #"{"items":[\#(Self.tournament(id: "t-1", closesAt: Self.yearZero))]}"#

        #expect(throws: UnreadableList(kind: "Tournament", count: 1)) {
            try ContractSamples.decode(Page<Tournament>.self, from: json)
        }
    }

    /// The games come as a bare list; a row that is no object has no id to name.
    @Test func aBareListLeavesOutTheRowsTheAppCannotRead() async throws {
        let rows = [Self.event(id: "evt-1"),
                    Self.event(id: "evt-2", startsAt: Self.yearTenThousand),
                    "null",
                    Self.event(id: "evt-4")]
        let backend = StubBackend(json: "[\(rows.joined(separator: ","))]")

        let events = try await makeClient(backend).send(APIRequest<[SportEvent]>.get(AppConfig.API.Paths.events))

        #expect(events.map(\.id) == ["evt-1", "evt-4"])
        #expect(droppedLines().count == 2)
        #expect(droppedLines(mentioning: "GET /api/events", "row 1", "SportEvent", "(id evt-2)").count == 1)
        #expect(droppedLines(mentioning: "row 2", "SportEvent").count == 1 && droppedLines(mentioning: "row 2", "(id").isEmpty)
    }

    /// A notice about a game with such a date must not cost the caller their inbox; the markers are the page's own.
    @Test func anInboxPageLeavesOutTheNoticeTheAppCannotRead() async throws {
        let invite = ContractSamples.eventInviteItem
            .replacingOccurrences(of: #""startsAt":"2026-11-16T18:00:00Z""#, with: #""startsAt":"\#(Self.yearZero)""#)
        let page = ContractSamples.inboxPage.replacingOccurrences(of: #"{"items":["#, with: #"{"items":[\#(invite),"#)
        let backend = StubBackend(json: page)

        let inbox = try await makeClient(backend).send(APIRequest<InboxPage>.get(AppConfig.API.Paths.inbox))

        #expect(inbox.items.map(\.id) == [ContractSamples.inboxInviteID, ContractSamples.inboxReminderID])
        #expect(inbox.hasMore && inbox.nextBefore == ContractSamples.inboxInviteID)
        #expect(inbox.lastReadId == ContractSamples.inboxInviteID)
        #expect(droppedLines(mentioning: "row 0", "InboxItem", ContractSamples.eventInviteItemID).count == 1)
    }

    @Test func aListThatReadsWholeLogsNothing() async throws {
        let backend = StubBackend(json: ContractSamples.tournamentList)

        let page = try await makeClient(backend).send(APIRequest<Page<Tournament>>.get(AppConfig.API.Paths.tournaments))

        #expect(page.items.count == 1 && logger.messages(in: .network, at: .warning).isEmpty)
    }

    /// The same instant in an answer that is one object is the answer's failure, as before.
    @Test func oneObjectTheAppCannotReadStillFails() async {
        let backend = StubBackend(json: Self.tournament(id: "t-1", closesAt: Self.yearZero))

        await #expect(throws: APIError.decodingFailed) {
            try await makeClient(backend).send(APIRequest<Tournament>.get(AppConfig.API.Paths.tournament(id: "t-1")))
        }
        #expect(droppedLines().isEmpty && logger.messages(in: .network, at: .error).count == 1)
    }

    @Test(arguments: [#"{"items":"none"}"#, #"{"nextCursor":"c2"}"#, #"{"items":{"id":"t-1"}}"#])
    func aPageWhoseItemsAreNoListStillFails(json: String) async {
        let backend = StubBackend(json: json)

        await #expect(throws: APIError.decodingFailed) {
            try await makeClient(backend).send(APIRequest<Page<Tournament>>.get(AppConfig.API.Paths.tournaments))
        }
    }

    /// A page kept on disk is read by a decoder with nobody to tell: the row is left out all the same.
    @Test func aDecoderWithNoNoteStillLeavesTheRowOut() throws {
        let rows = [Self.tournament(id: "t-1"), Self.tournament(id: "t-2", closesAt: Self.yearZero)]

        let page = try ContractSamples.decode(Page<Tournament>.self, from: #"{"items":[\#(rows.joined(separator: ","))]}"#)

        #expect(page.items.map(\.id) == ["t-1"])
    }

    /// A page is written under the backend's keys, the cursor left out when there is none, never `null`.
    @Test func aPageIsWrittenUnderTheWiresKeys() throws {
        let page = try ContractSamples.decode(Page<Tournament>.self, from: ContractSamples.tournamentList)

        let paged = try ContractSamples.jsonObject(of: Page(items: page.items, nextCursor: "c2"), as: Any.self)
        #expect(Set(paged.keys) == ["items", "nextCursor"] && paged["nextCursor"] as? String == "c2")
        #expect((paged["items"] as? [[String: Any]])?.map { $0["id"] as? String } == page.items.map(\.id))

        let last = try APIJSONCoding.makeEncoder().encode(Page(items: page.items))
        let written = try #require(String(data: last, encoding: .utf8))
        #expect(written.hasPrefix(#"{"items":["#) && !written.contains("nextCursor") && !written.contains("null"))
    }

    /// The lists that stay strict, by decision: a chat page (a watermark is taken from its last row, and a line
    /// missing from the room's cache cannot be noticed), the polls' counts and a caller's packs. One unreadable
    /// row fails the answer; reading them row by row is a rule to change on purpose, not by a helpful edit.
    @Test func aChatPageWithAnUnreadableRowFailsWhole() async {
        let broken = ContractSamples.message
            .replacingOccurrences(of: #""sentAt":"2026-09-24T18:00:00Z""#, with: #""sentAt":"\#(Self.yearZero)""#)
        let rows = [ContractSamples.systemMessage, broken].joined(separator: ",")
        let backend = StubBackend(json: #"{"items":[\#(rows)],"hasMore":false,"channelEpoch":3}"#)

        await #expect(throws: APIError.decodingFailed) {
            try await makeClient(backend).send(APIRequest<MessagePage>.get(AppConfig.API.Paths.tournaments))
        }
        #expect(droppedLines().isEmpty && logger.messages(in: .network, at: .error).count == 1)
    }

    @Test func thePollsCountsWithAnUnreadableRowFailWhole() async {
        let states = #"{"items":[{"messageId":"m-1","poll":\#(ContractSamples.poll)},{"messageId":"m-2"}],"pollRevision":12}"#
        let backend = StubBackend(json: states)

        await #expect(throws: APIError.decodingFailed) {
            try await makeClient(backend).send(APIRequest<PollStates>.get(AppConfig.API.Paths.tournaments))
        }
        #expect(droppedLines().isEmpty && logger.messages(in: .network, at: .error).count == 1)
    }

    @Test func thePacksWithAnUnreadableRowFailWhole() async {
        let broken = ContractSamples.activePack
            .replacingOccurrences(of: #""createdAt":"2026-11-24T09:00:00Z""#, with: #""createdAt":"\#(Self.yearTenThousand)""#)
        let backend = StubBackend(json: #"{"packs":[\#(ContractSamples.pendingPack),\#(broken)]}"#)

        await #expect(throws: APIError.decodingFailed) {
            try await makeClient(backend).send(APIRequest<PacksResponse>.get(AppConfig.API.Paths.tournaments))
        }
        #expect(droppedLines().isEmpty && logger.messages(in: .network, at: .error).count == 1)
    }
}
