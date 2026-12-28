import Foundation
import Testing
@testable import lily

/// An event this build cannot read is dropped with one line that names it: its type and, for an inbox event, the
/// item's id and kind, each cut to what an id is made of.
@MainActor
struct UnreadEventTests {
    private func logTail(of json: String) throws -> String {
        try APIJSONCoding.makeDecoder().decode(UnreadEvent.self, from: Data(json.utf8)).logTail
    }

    @Test func anInboxItemIsNamedByItsIdAndKind() throws {
        let event = #"{"type":"inbox_item","item":{"id":"01J9B4X6KQ","kind":"booking_requested","booking":{}}}"#

        let tail = try logTail(of: event)

        #expect(tail == ": inbox_item (item 01J9B4X6KQ, kind booking_requested)")
    }

    @Test func anEventWithoutAnItemIsNamedByItsTypeAlone() throws {
        let typed = try logTail(of: #"{"type":"member_joined","groupId":"g1"}"#)
        let untyped = try logTail(of: #"{"groupId":"g1"}"#)

        #expect(typed == ": member_joined")
        #expect(untyped.isEmpty, "no type, nothing to name")
    }

    /// Nothing but the characters of an id reaches the line: no line break that would start a line of its own, no
    /// words of the event, and no more than an id's length.
    @Test func aNameIsCutToWhatAnIdIsMadeOf() throws {
        let long = String(repeating: "k", count: 200)
        let hostile = #"{"type":"inbox_item\nERROR forged","item":{"id":"a b\r\nc","kind":"\#(long)"}}"#

        let tail = try logTail(of: hostile)

        #expect(!tail.contains("\n") && !tail.contains("\r") && !tail.contains(" forged"))
        #expect(tail.hasPrefix(": inbox_itemERRORforged (item abc, kind kkk"))
        #expect(tail.count < 120)
    }

    /// The stream stands, the next event arrives, and the one warning says which item was left out.
    @Test func anInboxItemTheBuildCannotReadIsDroppedByNameAndTheStreamStands() async throws {
        let harness = AppSyncTransportHarness()
        try await harness.connect()
        let (reader, id) = await harness.subscribe(to: .user(sub: "sub-1"))

        harness.socket.feed(["type": "subscribe_success", "id": id])
        harness.socket.feed(["type": "data", "id": id,
                             "event": FakeEventsSocket.json(["type": "inbox_item",
                                                             "item": ["id": "01J9B4X6KQ", "kind": "booking_requested"]])])
        harness.socket.feed(["type": "data", "id": id,
                             "event": FakeEventsSocket.json(["type": "group_deleted", "groupId": "g1"])])

        await settle(until: { reader.received.count == 1 })
        #expect(reader.received == [.groupDeleted(groupID: "g1")] && !reader.hasEnded)
        let warnings = harness.logger.messages(in: .chat, at: .warning)
        #expect(warnings.mentioning("undecodable event", "inbox_item", "01J9B4X6KQ", "booking_requested").count == 1)
        await harness.transport.disconnect()
    }
}
