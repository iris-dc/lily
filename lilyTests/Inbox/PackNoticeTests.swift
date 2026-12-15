import Foundation
import Testing
@testable import lily

/// The four notices about a pack of sessions in the inbox that a pack's course tells: Laurel's JSON decoded key
/// for key, with and without the side a notice was written for, what each card says, where a tap leads (the
/// pane the pack stands on for the reader), and a kind this build cannot name still tolerated. The fifth, a
/// request taken back, is `UntoldChangeNoticeTests`.
@MainActor
struct PackNoticeTests {
    private typealias Samples = ContractSamples

    private static let samples: [(kind: InboxItemKind, json: String)] = [
        (.packRequested, Samples.inboxPackRequested),
        (.packApproved, Samples.inboxPackApproved),
        (.packDeclined, Samples.inboxPackDeclined),
        (.packClosed, Samples.inboxPackClosed),
    ]
    private static let price = Price(amount: 200, currencyCode: "EUR")

    private func item(_ json: String) throws -> InboxItem {
        try Samples.decode(InboxItem.self, from: json)
    }

    private func pack(_ json: String) throws -> PackNoticePayload {
        try #require(try item(json).pack)
    }

    @Test func everyKindDecodesLaurelsItemAndGoesBackOutAsItCame() throws {
        for sample in Self.samples {
            let item = try item(sample.json)
            let pack = try #require(item.pack, "\(sample.kind.wireName)")
            #expect(item.kind == sample.kind && item.inviteAnswer == nil && item.booking == nil && item.isVisible)
            #expect(item.isVisible(coaches: true) && !item.isVisible(coaches: false), "hidden in a build without coaches")
            #expect(item.createdAt == APIJSONCoding.parseInstant("2026-09-25T10:00:00Z"))
            #expect(pack.packId == Samples.packID && pack.coachId == "sub-7" && pack.bookerId == "sub-1")
            #expect(pack.coachName == "Marta Kowalska" && pack.bookerName == "Piotr" && pack.offerName == "Private lesson")
            #expect(pack.sessions == 5 && pack.price == Self.price)

            let wire = try Samples.jsonObject(from: sample.json)
            let encoded = try Samples.jsonObject(of: item)
            #expect(Set(encoded.keys) == Set(wire.keys) && encoded["kind"] as? String == sample.kind.wireName)
            let sent = try #require(encoded["pack"] as? [String: AnyHashable])
            #expect(sent == wire["pack"] as? [String: AnyHashable], "\(sample.kind.wireName)")
        }
        let wireNames = ["pack_requested", "pack_approved", "pack_declined", "pack_closed"]
        #expect(InboxItemKind.known.dropLast(4).suffix(4).map { $0.wireName } == wireNames, "the four before the last four")
        #expect(InboxItemKind.known.count == 24)
        #expect(wireNames.map(InboxItemKind.init(wireName:)) == Self.samples.map { $0.kind })
    }

    /// A request goes to the coach, an answer to the person who asked, a close to the side that did not close.
    /// The side a notice was written for decides where it leads; one that names none, or one this build does
    /// not know, is read off the caller's id against the pack's coach.
    @Test func aNoticeIsReadWithAndWithoutTheSideItWasWrittenFor() throws {
        let requested = try pack(Samples.inboxPackRequested)
        #expect(requested.recipientRole == .coach && requested.closedBy == nil)
        #expect(requested.side(of: "sub-7") == .coach && requested.side(of: "sub-1") == .coach, "the side that was sent stands")
        #expect(requested.side(of: nil) == .coach)
        let approved = try pack(Samples.inboxPackApproved)
        #expect(approved.recipientRole == .booker && approved.side(of: "sub-7") == .booker)
        #expect(try pack(Samples.inboxPackDeclined).recipientRole == .booker)
        let closed = try pack(Samples.inboxPackClosed)
        #expect(closed.recipientRole == .coach && closed.closedBy == .booker)

        let bare = try pack(Samples.inboxPackBare)
        #expect(bare.recipientRole == nil && bare.coachName == nil && bare.bookerName == nil && bare.offerName == nil)
        #expect(bare.sessions == nil && bare.price == nil && bare.closedBy == nil)
        #expect(bare.side(of: "sub-7") == .coach && bare.side(of: "sub-1") == .booker)
        #expect(bare.side(of: "sub-9") == .booker && bare.side(of: nil) == .booker, "the pane everyone has")
        let encoded = try Samples.jsonObject(of: try item(Samples.inboxPackBare))
        let payload = try #require(encoded["pack"] as? [String: Any])
        #expect(Set(payload.keys) == ["packId", "coachId", "bookerId"])

        let newer = Samples.inboxPackRequested.replacingOccurrences(of: #""recipientRole":"coach""#,
                                                                    with: #""recipientRole":"operator""#)
        let byOperator = try pack(newer)
        #expect(byOperator.recipientRole == .unknown("operator"), "a side a newer backend names still decodes")
        #expect(byOperator.side(of: "sub-7") == .coach && byOperator.side(of: "sub-1") == .booker)
    }

    /// Who and what in one line, by kind: whoever acted and the offer, its name before the word "pack" as a
    /// session's notice names its offer, never as "a pack of" it. The captions are the conversation's card's,
    /// the Chats row reads the same sentence, and the terms are said as every screen says them.
    @Test func theCardSaysWhoAndWhat() throws {
        // The sentence, which begins with whoever acted.
        let expected: [(json: String, words: String)] = [
            (Samples.inboxPackRequested, "Piotr asks for the Private lesson pack"),
            (Samples.inboxPackApproved, "Marta Kowalska confirms the Private lesson pack"),
            (Samples.inboxPackDeclined, "Marta Kowalska declines the Private lesson pack"),
            (Samples.inboxPackClosed, "Piotr closes the Private lesson pack"),
        ]
        for (json, words) in expected {
            let item = try item(json)
            let pack = try #require(item.pack)
            let event = try #require(item.kind.packEvent)
            let person = try #require(pack.personName(for: item.kind), "\(json)")
            let sentence = try #require(pack.sentence(for: item.kind), "\(json)")
            #expect(PackNoticePayload.title(for: item.kind) == event.title && event.title != nil)
            #expect(sentence == words && sentence.hasPrefix(person + " "), "\(sentence)")
            #expect(!sentence.contains("pack of"), "an offer's name is no count: \(sentence)")
            #expect(item.caption == sentence && pack.termsLine == "5 sessions for \(Self.price.text.unbroken)")
        }
        let withdrawn = try pack(Samples.inboxPackRequested)
        #expect(PackEvent.cancelled.title != nil && InboxItemKind.packCancelled.packEvent == .cancelled,
                "a request taken back has a card in the conversation and a notice to the coach")
        #expect(withdrawn.sentence(for: .unknown("pack_expired")) == nil)

        let byCoach = Samples.inboxPackClosed
            .replacingOccurrences(of: #""recipientRole":"coach","closedBy":"booker""#, with: #""recipientRole":"booker""#)
        let toBooker = try pack(byCoach)
        #expect(toBooker.closerName == "Marta Kowalska", "a close that does not say who is the other side's")
        let closed = try #require(toBooker.sentence(for: .packClosed))
        #expect(closed.contains("Marta Kowalska") && closed.contains("closes"))

        let requested = try pack(Samples.inboxPackRequested)
        let withStandIns = try #require(requested.sentence(for: .packRequested, person: "<1>", offer: "<2>"))
        #expect(withStandIns.contains("<1>") && withStandIns.contains("<2>"), "stand-ins stay whole")
        #expect(requested.personName(for: .packRequested) == "Piotr" && requested.counterpartName == "Piotr")
        #expect(requested.personName(for: .packApproved) == "Marta Kowalska")
        #expect(requested.personName(for: .bookingApproved) == nil, "a kind that is no pack's names nobody")
        #expect(PackNoticePayload.title(for: .bookingApproved) == nil && requested.sentence(for: .groupInvite) == nil)
    }

    /// A notice that names neither a person nor an offer says its caption alone, on the card and on the Chats
    /// row.
    @Test func aNoticeThatNamesNobodyReadsAsItsCaption() throws {
        let bare = try item(Samples.inboxPackBare)
        let pack = try #require(bare.pack)
        #expect(bare.isVisible && bare.caption == PackEvent.approved.title && bare.caption?.contains("confirmed") == true)
        #expect(pack.sentence(for: bare.kind) == nil && pack.termsLine == nil && pack.counterpartName == nil)
    }

    /// Each pack kind is named by the event its conversation's row tells; no other kind is a pack's, and none
    /// of the five is a booking's.
    @Test func aNoticeIsNamedByTheEventItsRowTells() {
        let events: [InboxItemKind: PackEvent] = [
            .packRequested: .requested, .packApproved: .approved, .packDeclined: .declined, .packClosed: .closed,
            .packCancelled: .cancelled,
        ]
        for kind in InboxItemKind.known + [.unknown("pack_expired")] {
            #expect(kind.packEvent == events[kind], "\(kind.wireName)")
            #expect(kind.packEvent == nil || kind.bookingEvent == nil, "\(kind.wireName)")
        }
        #expect(BookingNoticePayload.title(for: .packApproved) == nil)
    }

    /// A kind a newer backend names is hidden as before, beside the four, and goes back out under its name; a
    /// known kind without its payload, or with a booking in its place, draws nothing.
    @Test func aKindThisBuildCannotNameIsStillTolerated() throws {
        let newer = try item(Samples.inboxPackClosed.replacingOccurrences(of: "pack_closed", with: "pack_expired"))
        #expect(newer.kind == .unknown("pack_expired") && newer.pack != nil)
        #expect(!newer.isVisible && newer.caption == nil && PackNoticePayload.title(for: newer.kind) == nil)
        #expect(try Samples.jsonObject(of: newer)["kind"] as? String == "pack_expired")

        let bare = InboxItem(id: "i1", kind: .packApproved, createdAt: .now)
        #expect(!bare.isVisible && bare.caption == nil)
        let session = try #require(try item(Samples.inboxBookingApproved).booking)
        let stray = InboxItem(id: "i2", kind: .packRequested, createdAt: .now, booking: session)
        #expect(!stray.isVisible && stray.caption == nil, "a pack's notice is judged by its pack")
        let known = try Self.samples.map { try item($0.json) }
        #expect(InboxTimeline.rows([bare, stray, newer] + known).count == 5, "a day chip and the four cards")
    }

    /// The reader's side is the one the notice was written for, and where it names none the caller's id
    /// against the pack's coach; the tap lands on that side's pane and is news of the pack.
    @Test func aTapLandsOnThePaneOfTheReadersSide() async throws {
        let harness = GroupHarness()
        let caller = TestFixtures.user.id
        let notices = [
            notice("n1", .packRequested, coach: caller, booker: "sub-2", for: .coach),
            notice("n2", .packApproved, coach: "sub-7", booker: caller, for: .booker),
            notice("n3", .packClosed, coach: caller, booker: "sub-2", for: nil),
            notice("n4", .packDeclined, coach: "sub-7", booker: caller, for: nil),
            notice("n5", .packClosed, coach: "sub-7", booker: "sub-1", for: .coach),
            notice("n6", .packClosed, coach: caller, booker: "sub-2", for: .unknown("operator")),
        ]
        let viewModel = await harness.openInbox(notices)

        for notice in notices {
            await viewModel.openPack(for: notice)
        }
        await viewModel.openPack(for: InboxItem(id: "n9", kind: .packApproved, createdAt: .now))

        let opened = harness.packNotices.opened
        #expect(opened.map { $0.role } == [.coach, .booker, .coach, .booker, .coach, .coach])
        #expect(opened.map { $0.source } == notices.map { "notice \($0.id)" })
        #expect(opened.allSatisfy { $0.packID == "p1" && $0.tellingTheLists }, "a notice is news of its pack")
        #expect(harness.bookingNotices.opened.isEmpty && harness.presentedError == nil)
        #expect(notices.allSatisfy { !viewModel.isBusy($0) })

        let panes = try notices.map { viewModel.pane(for: try #require($0.pack)) }
        #expect(panes == [.coaching, .mySessions, .coaching, .mySessions, .coaching, .coaching])
    }

    /// What a notice's card says of its tap, for VoiceOver, is where the opener would land it: in words, the
    /// Coaching pane for the pack's coach and My sessions for the person who asked, and My sessions too for a
    /// caller the notice calls a coach who is none.
    @Test func theCardSaysWhereItsTapLandsAsTheOpenerWouldLandIt() async throws {
        let harness = GroupHarness()
        let caller = TestFixtures.user.id
        let toCoach = try #require(notice("n1", .packRequested, coach: caller, booker: "sub-2", for: .coach).pack)
        let toBooker = try #require(notice("n2", .packApproved, coach: "sub-7", booker: caller, for: .booker).pack)
        let viewModel = await harness.openInbox([])

        #expect(viewModel.openLabel(for: toCoach).contains("coaching") && viewModel.pane(for: toCoach) == .coaching)
        #expect(viewModel.openLabel(for: toBooker).contains("sessions") && viewModel.pane(for: toBooker) == .mySessions)
        #expect(!viewModel.openLabel(for: toCoach).contains("Coaching"), "words for where the tap leads, never a bare pane name")

        harness.packNotices.callerIsCoach = false
        #expect(viewModel.pane(for: toCoach) == .mySessions && viewModel.openLabel(for: toCoach).contains("sessions"))
        #expect(viewModel.openLabel(for: toCoach) == viewModel.openLabel(for: toBooker))
    }

    /// A notice counts as unread like any item, and one that arrives live is handed on, so the coaches' lists
    /// and the packs can be marked stale.
    @Test func aLiveNoticeIsUnreadAndIsHandedOn() async throws {
        let harness = GroupHarness()
        var arrived: [String] = []
        harness.inbox.onLiveItem = { arrived.append($0.id) }
        let notice = try item(Samples.inboxPackApproved)

        harness.inbox.apply(notice)
        #expect(harness.inbox.hasUnread && harness.inbox.newestVisible == notice && arrived == [notice.id])
    }

    private func notice(_ id: String,
                        _ kind: InboxItemKind,
                        coach: String,
                        booker: String,
                        for role: BookingRole?) -> InboxItem {
        let payload = PackNoticePayload(packId: "p1",
                                        coachId: coach,
                                        bookerId: booker,
                                        coachName: "Marta Kowalska",
                                        bookerName: "Piotr",
                                        offerName: "Private lesson",
                                        sessions: 5,
                                        price: Self.price,
                                        recipientRole: role)
        return InboxItem(id: id, kind: kind, createdAt: Date(timeIntervalSince1970: 1_800_000_000), pack: payload)
    }
}
