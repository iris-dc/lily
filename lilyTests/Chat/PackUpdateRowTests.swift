import Foundation
import Testing
@testable import lily

/// The `pack_update` row of a conversation: Laurel's JSON decoded for each event, an event a newer backend names
/// kept by name, a row that names the pack alone and one without its payload still read, a system row the
/// timeline shows only with its pack and in a build with coaches, the plain line of an update this build cannot
/// name, and a reason for the coaches' lists and the packs to read again when it arrives live in the open
/// conversation (one that is not open: `RealtimeCoachingRowRoutingTests`).
@MainActor
struct PackUpdateRowTests {
    private typealias Samples = ContractSamples

    private func row(_ json: String) throws -> ChatMessage {
        try Samples.decode(ChatMessage.self, from: json)
    }

    @Test func eachEventDecodesWithWhatItCarries() throws {
        let requested = try row(Samples.packRequestedRow)
        #expect(requested.kind == .packUpdate && requested.kind.wireName == "pack_update" && requested.isSystem)
        #expect(requested.senderUserId == "sub-2" && requested.senderName == "Piotr")
        #expect(requested.text == nil && requested.clientMessageId == nil && requested.booking == nil)
        let pack = try #require(requested.pack)
        #expect(pack.packId == Samples.packID && pack.coachId == "sub-9" && pack.offerName == "Private lesson")
        #expect(pack.sessions == 5 && pack.price == Price(amount: 200, currencyCode: "EUR"))
        #expect(pack.event == .requested && pack.closedBy == nil)

        let answers: [(json: String, event: PackEvent)] = [
            (Samples.packApprovedRow, .approved), (Samples.packDeclinedRow, .declined),
        ]
        for answer in answers {
            let message = try row(answer.json)
            #expect(message.senderUserId == "sub-9" && message.senderName == "Marta", "\(answer.event.wireName)")
            #expect(message.pack?.event == answer.event && message.pack?.closedBy == nil && message.pack?.sessions == 5)
        }

        let withdrawn = try row(Samples.packCancelledRow)
        #expect(withdrawn.senderUserId == "sub-2" && withdrawn.pack?.event == .cancelled && withdrawn.pack?.closedBy == nil)
        let closed = try row(Samples.packClosedRow)
        #expect(closed.senderUserId == "sub-9" && closed.pack?.event == .closed && closed.pack?.closedBy == .coach)
        let byBooker = try row(Samples.packClosedByBookerRow)
        #expect(byBooker.senderUserId == "sub-2" && byBooker.pack?.closedBy == .booker && byBooker.pack?.coachId == "sub-9")
    }

    @Test func theKindAndTheEventsRoundTripThroughTheirWireNames() throws {
        #expect(MessageKind(wireName: "pack_update") == .packUpdate && MessageKind.known.contains(.packUpdate))
        #expect(!MessageKind.packUpdate.isWrittenByMember && !MessageKind.packUpdate.isTournamentNote)
        #expect(MessageKind.packUpdate.isPackNote && !MessageKind.packUpdate.isBookingNote)
        #expect(MessageKind.packUpdate.isCoachingNote && MessageKind.bookingUpdate.isCoachingNote)
        #expect(MessageKind.bookingRequested.isCoachingNote && !MessageKind.bookingUpdate.isPackNote)
        #expect(!MessageKind.text.isCoachingNote && !MessageKind.eventCreated.isPackNote)
        #expect(!MessageKind.unknown("pack_moved").isPackNote, "a kind this build does not know is no pack's")

        let names = ["requested", "approved", "declined", "cancelled", "closed"]
        #expect(PackEvent.known.map { $0.wireName } == names)
        #expect(PackEvent(wireName: "approved") == .approved && PackEvent(wireName: "closed") == .closed)
        let json = try #require(String(bytes: try JSONEncoder().encode(PackEvent.known), encoding: .utf8))
        let quoted = names.map { #""\#($0)""# }.joined(separator: ",")
        #expect(json == "[\(quoted)]")
        #expect(try JSONDecoder().decode([PackEvent].self, from: Data(json.utf8)) == PackEvent.known)
    }

    /// A row's `pack` goes back out key for key as it came, and so does one whose event or closing side a newer
    /// backend names.
    @Test func aRowsPackGoesBackOutAsItCameAndANewerEventIsKeptByName() throws {
        for json in [Samples.packRequestedRow, Samples.packClosedRow, Samples.packNewerUpdateRow] {
            let wire = try Samples.jsonObject(from: json)
            let message = try row(json)
            let encoded = try Samples.jsonObject(of: message)
            #expect(encoded["kind"] as? String == "pack_update")
            let sent = try #require(encoded["pack"] as? [String: AnyHashable])
            #expect(sent == wire["pack"] as? [String: AnyHashable])
        }

        let newer = try row(Samples.packNewerUpdateRow)
        let event = try #require(newer.pack?.event)
        #expect(newer.kind == .packUpdate && event == .unknown("paused"))
        #expect(event.isUnknown && event.wireName == "paused" && event.title == nil)

        let byOperator = Samples.packClosedRow.replacingOccurrences(of: #""closedBy":"coach""#, with: #""closedBy":"operator""#)
        #expect(try row(byOperator).pack?.closedBy == .unknown("operator"), "a side a newer backend names still decodes")
    }

    /// Only the pack's id is counted on: a row that names nothing else decodes, draws no card, and goes back
    /// out without a key it did not come with. A row of the kind without its payload decodes too.
    @Test func aRowThatNamesThePackAloneAndOneWithoutItsPayloadStillDecode() throws {
        let bare = try row(Samples.packBareRow)
        let pack = try #require(bare.pack)
        #expect(pack.packId == Samples.packID && pack.coachId == nil && pack.offerName == nil)
        #expect(pack.sessions == nil && pack.price == nil && pack.event == nil && pack.closedBy == nil)
        #expect(pack.updateTitle == nil && pack.termsLine == nil && pack.offerLine == nil)
        let encoded = try Samples.jsonObject(of: bare)
        let payload = try #require(encoded["pack"] as? [String: Any])
        #expect(Set(payload.keys) == ["packId"])

        let withoutPayload = Samples.packBareRow
            .replacingOccurrences(of: #","pack":{"packId":"9ac00000-0000-4000-8000-000000000001"}"#, with: "")
        try #require(withoutPayload != Samples.packBareRow)
        let empty = try row(withoutPayload)
        #expect(empty.kind == .packUpdate && empty.pack == nil && empty.isSystem)
        let reencoded = try Samples.jsonObject(of: empty)
        #expect(!reencoded.keys.contains("pack"), "nothing is written for a pack that did not come")
    }

    /// A system row between its neighbours, whatever the event, an unknown one included (a line that leads
    /// nowhere); hidden without its pack, from a blocked sender and in a build without coaches.
    @Test func theTimelineShowsItOnlyWithItsPackAndInABuildWithCoaches() throws {
        let samples = [Samples.packRequestedRow, Samples.packClosedRow, Samples.packNewerUpdateRow, Samples.packBareRow]
        for update in try samples.map(row) {
            let line = ChatMessage.fixture(id: "01ARYZ6S41TSV4RRFFQ69G5FD0",
                                           senderUserID: update.senderUserId,
                                           sentAt: update.sentAt + 60)
            let rows = timeline([update, line])
            #expect(rows.count == 3 && rows[1] == .system(update), "the day, the update, the message after it")
            guard case .message(let after)? = rows.last else {
                Issue.record("the message after the update is a bubble")
                continue
            }
            #expect(after.isFirstInRun, "a system row joins no run")

            let hidden = timeline([update, line], showsBookings: false)
            #expect(hidden.count == 2 && !hidden.contains(.system(update)), "a build without coaches draws no card")
            #expect(timeline([update], blocked: [update.senderUserId]).isEmpty)

            let tombstone = update.markingDeleted()
            #expect(tombstone.pack == nil && tombstone.kind == .packUpdate)
            #expect(timeline([tombstone]).isEmpty, "a card about nothing")
        }
    }

    /// A row is judged by what its own kind carries: a pack's row that came with a booking and no pack is a card
    /// about nothing, and a session's row is shown with its booking as before.
    @Test func aPacksRowIsNotShownForABookingItCarries() throws {
        let session = try #require(try row(Samples.bookingApprovedRow).booking)
        let stray = ChatMessage(id: "m1",
                                groupId: "d1",
                                senderUserId: "sub-9",
                                senderName: "Marta",
                                kind: .packUpdate,
                                sentAt: Date(timeIntervalSince1970: 1_800_000_000),
                                booking: session)
        #expect(timeline([stray]).isEmpty)
        let approved = try row(Samples.bookingApprovedRow)
        #expect(timeline([approved]).contains(.system(approved)))
    }

    /// An update this build cannot name is the one pack row drawn as a line, which says only that the pack
    /// changed; a session's line is its own.
    @Test func anUpdateThisBuildCannotNameReadsAsOneLine() throws {
        let links = SystemRowLinks(events: FakeEventRepository(),
                                   tournaments: FakeTournamentRepository(),
                                   eventChanges: ChangeTracker(),
                                   tournamentChanges: ChangeTracker(),
                                   coachChanges: ChangeTracker())
        let content = SystemRowContent(links: links, groupID: "d1", logger: SpyLogger())
        let newer = try row(Samples.packNewerUpdateRow)
        let line = content.text(for: newer)
        #expect(line.contains("Pack") && !line.contains("paused"), "the event's wire name is never shown")
        #expect(content.text(for: newer.markingDeleted()) == line, "a row without its pack names nothing")
        let moved = try row(Samples.bookingNewerUpdateRow)
        let session = content.text(for: moved)
        #expect(session.contains("Session") && !session.contains("Pack"))
    }

    /// Arriving live in the open conversation, every pack row Laurel posts, one this build cannot name
    /// included, marks the coaches' lists, which the packs read with, stale: once each, through the chat's
    /// own handling of what arrives, and nothing of games or tournaments. Words mark nothing.
    @Test func aRowThatArrivesInTheOpenConversationMarksTheCoachesListsStale() async throws {
        let harness = RealtimeHarness()
        let viewModel = harness.makeChatViewModel(for: .conversationFixture(id: "d1"))
        let samples = [Samples.packRequestedRow, Samples.packApprovedRow, Samples.packDeclinedRow, Samples.packCancelledRow,
                       Samples.packClosedRow, Samples.packNewerUpdateRow, Samples.packBareRow]

        for (index, json) in samples.enumerated() {
            let arrived = try row(json)
            await viewModel.handle(.message(arrived))
            #expect(harness.coachChanges.version == index + 1, "\(json)")
        }
        await viewModel.handle(.message(.fixture(id: "01ARYZ6S41TSV4RRFFQ69G5FD9", groupID: "d1")))

        #expect(harness.coachChanges.version == samples.count, "words are no news of a pack")
        #expect(harness.eventChanges.version == 0 && harness.tournamentChanges.version == 0)
        await viewModel.cancel()
    }

    private func timeline(_ messages: [ChatMessage], blocked: Set<String> = [], showsBookings: Bool = true) -> [ChatRow] {
        ChatTimeline.rows(ChatTimeline.Input(messages: messages,
                                             blockedUserIDs: blocked,
                                             currentUserID: "sub-5",
                                             showsBookings: showsBookings))
    }
}
