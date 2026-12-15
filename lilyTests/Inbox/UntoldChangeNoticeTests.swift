import Foundation
import Testing
@testable import lily

/// The three notices of a change that used to be told to nobody: a request that reached its start unanswered
/// (to both sides), a proposed time taken back (to the side that was asked) and a pack request taken back (to
/// the coach). Laurel's JSON decoded key for key, with and without the optional keys, what each card says to
/// which side, and a kind this build cannot name still tolerated. Where a tap leads and their pushes are
/// `UntoldChangeNoticeOpeningTests`.
@MainActor
struct UntoldChangeNoticeTests {
    private typealias Samples = ContractSamples

    private static let bookingID = "b00c1e00-0000-4000-8000-000000000001"
    private static let start = CoachTime.utc("2026-09-26T16:00:00Z")
    private static let proposedStart = CoachTime.utc("2026-09-27T16:00:00Z")
    private static let wireNames = ["booking_expired", "booking_time_withdrawn", "pack_cancelled"]

    private func item(_ json: String) throws -> InboxItem {
        try Samples.decode(InboxItem.self, from: json)
    }

    private func booking(_ json: String) throws -> BookingNoticePayload {
        try #require(try item(json).booking)
    }

    private func pack(_ json: String) throws -> PackNoticePayload {
        try #require(try item(json).pack)
    }

    @Test func eachKindDecodesLaurelsItemAndGoesBackOutAsItCame() throws {
        let samples: [(kind: InboxItemKind, json: String)] = [
            (.bookingExpired, Samples.inboxBookingExpired),
            (.bookingTimeWithdrawn, Samples.inboxBookingTimeWithdrawn),
            (.packCancelled, Samples.inboxPackCancelled),
        ]
        for sample in samples {
            let payload = sample.kind == .packCancelled ? "pack" : "booking"
            let item = try item(sample.json)
            #expect(item.kind == sample.kind && item.inviteAnswer == nil && item.isVisible, "\(sample.kind.wireName)")
            #expect(item.isVisible(coaches: true) && !item.isVisible(coaches: false), "hidden in a build without coaches")
            #expect(item.createdAt == APIJSONCoding.parseInstant("2026-09-25T10:00:00Z"))

            let wire = try Samples.jsonObject(from: sample.json)
            let encoded = try Samples.jsonObject(of: item)
            #expect(Set(encoded.keys) == Set(wire.keys) && encoded["kind"] as? String == sample.kind.wireName)
            let sent = try #require(encoded[payload] as? [String: AnyHashable])
            #expect(sent == wire[payload] as? [String: AnyHashable], "\(sample.kind.wireName)")
        }
        let beforeTheNewest = InboxItemKind.known.dropLast().suffix(3)
        #expect(beforeTheNewest.map { $0.wireName } == Self.wireNames && InboxItemKind.known.count == 24)
        #expect(Self.wireNames.map(InboxItemKind.init(wireName:)) == samples.map { $0.kind })

        let lapsed = try booking(Samples.inboxBookingExpired)
        #expect(lapsed.bookingId == Self.bookingID && lapsed.coachId == "sub-7" && lapsed.bookerId == "sub-1")
        #expect(lapsed.startsAt == Self.start && lapsed.endsAt == Self.start + .hour && lapsed.minutes == 60)
        #expect(lapsed.recipientRole == .booker && lapsed.cancelledBy == nil && lapsed.proposedStartsAt == nil)
        #expect(try booking(Samples.inboxBookingExpiredToCoach).recipientRole == .coach, "each side has its own copy")
        let takenBack = try booking(Samples.inboxBookingTimeWithdrawn)
        #expect(takenBack.recipientRole == .coach && takenBack.proposedStartsAt == Self.proposedStart)
        let withdrawn = try pack(Samples.inboxPackCancelled)
        #expect(withdrawn.packId == Samples.packID && withdrawn.recipientRole == .coach && withdrawn.closedBy == nil)
        #expect(withdrawn.sessions == 5 && withdrawn.offerName == "Private lesson")
    }

    /// A lapse of a request whose coach names no venue, a time taken back that names no proposed start and a
    /// pack's notice that names the three ids alone all decode, draw what they have and send no key they did
    /// not come with.
    @Test func eachKindIsReadWithoutItsOptionalKeys() throws {
        let noVenue = try item(Samples.inboxBookingExpiredWithoutVenue)
        let lapsed = try #require(noVenue.booking)
        #expect(noVenue.isVisible && lapsed.locationName == nil && lapsed.venueName == nil)
        let sent = try #require(try Samples.jsonObject(of: noVenue)["booking"] as? [String: Any])
        #expect(sent["locationName"] == nil && sent["cancelledBy"] == nil && sent["proposedStartsAt"] == nil)

        let proposed = #","proposedStartsAt":"2026-09-27T16:00:00Z""#
        let bareMove = try item(Samples.inboxBookingTimeWithdrawn.replacingOccurrences(of: proposed, with: ""))
        let kept = try #require(bareMove.booking)
        #expect(bareMove.isVisible && kept.proposedStartsAt == nil && kept.shownStart(for: bareMove.kind) == Self.start)
        #expect(bareMove.caption?.contains("keeps its time") == true)

        let barePack = try item(Samples.inboxPackBare.replacingOccurrences(of: "pack_approved", with: "pack_cancelled"))
        let named = try #require(barePack.pack)
        #expect(barePack.kind == .packCancelled && barePack.isVisible && named.recipientRole == nil)
        #expect(named.sentence(for: barePack.kind) == nil && named.termsLine == nil)
        #expect(barePack.caption == PackEvent.cancelled.title && barePack.caption?.contains("withdrawn") == true)
        #expect(named.side(of: "sub-7") == .coach && named.side(of: "sub-1") == .booker)
    }

    /// Nobody acted, so neither side is told who did what: the person who asked reads of their request to the
    /// coach, the coach of that person's request, and both that it was not answered in time.
    @Test func aLapseIsWordedForEachSideAndBlamesNobody() throws {
        let toBooker = try item(Samples.inboxBookingExpired)
        let toCoach = try item(Samples.inboxBookingExpiredToCoach)
        for notice in [toBooker, toCoach] {
            #expect(BookingNoticePayload.title(for: notice.kind) == BookingEvent.expired.title)
            #expect(BookingNoticePayload.title(for: notice.kind)?.contains("expired") == true)
            let sentence = try #require(notice.booking?.sentence(for: notice.kind))
            #expect(notice.caption == sentence && sentence.contains("Private lesson"), "\(sentence)")
            #expect(sentence.contains("not answered in time") && !sentence.contains("did not"), "\(sentence)")
        }
        let mine = try #require(toBooker.caption)
        #expect(mine.contains("Your request") && mine.contains("Marta Kowalska") && !mine.contains("Piotr"), "\(mine)")
        let theirs = try #require(toCoach.caption)
        #expect(theirs.contains("Piotr") && !theirs.contains("Your") && !theirs.contains("Marta Kowalska"), "\(theirs)")

        let booker = try #require(toBooker.booking)
        let coach = try #require(toCoach.booking)
        #expect(booker.personName(for: .bookingExpired) == "Marta Kowalska" && coach.personName(for: .bookingExpired) == "Piotr")
        for payload in [booker, coach] {
            let marked = try #require(payload.sentence(for: .bookingExpired, person: "<1>", offer: "<2>"))
            #expect(marked.contains("<1>") && marked.contains("<2>"), "stand-ins stay whole: \(marked)")
        }

        let operatorsCopy = Samples.inboxBookingExpired
            .replacingOccurrences(of: #""recipientRole":"booker""#, with: #""recipientRole":"operator""#)
        #expect(try item(operatorsCopy).caption == mine, "a side this build cannot name reads as the person who asked")
    }

    /// A proposed time taken back says what its row says: the session keeps its time, with the other side
    /// named, at the time it keeps and with no time under it.
    @Test func aTimeTakenBackSaysTheSessionKeepsItsTime() throws {
        let notice = try item(Samples.inboxBookingTimeWithdrawn)
        let payload = try #require(notice.booking)
        #expect(BookingNoticePayload.title(for: notice.kind) == BookingEvent.timeWithdrawn.title)
        #expect(BookingNoticePayload.title(for: notice.kind)?.contains("withdrawn") == true)
        let sentence = try #require(notice.caption)
        #expect(sentence.contains("Piotr") && sentence.contains("Private lesson") && sentence.contains("keeps its time"))
        #expect(sentence == payload.changeSentence(for: .bookingTimeDeclined, person: "Piotr", offer: "Private lesson"))

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        let format = SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
        let dayBefore = CoachTime.instant("2026-09-25", "12:00")
        #expect(payload.shownStart(for: notice.kind) == Self.start, "the time it keeps, not the one that was proposed")
        #expect(payload.sessionLine(for: notice.kind, now: dayBefore, format: format).hasPrefix("Tomorrow"))
        #expect(payload.replacedTimeLine(for: notice.kind, format: format) == nil)

        let byCoach = Samples.inboxBookingTimeWithdrawn
            .replacingOccurrences(of: #""recipientRole":"coach""#, with: #""recipientRole":"booker""#)
        #expect(try item(byCoach).caption?.contains("Marta Kowalska") == true, "the coach took it back")
    }

    /// A pack request taken back names whoever asked, in the pack notices' own words, under the caption its
    /// card in the conversation carries.
    @Test func aPackRequestTakenBackNamesWhoTookItBack() throws {
        let notice = try item(Samples.inboxPackCancelled)
        let payload = try #require(notice.pack)
        #expect(PackNoticePayload.title(for: notice.kind) == PackEvent.cancelled.title)
        #expect(payload.personName(for: notice.kind) == "Piotr" && payload.counterpartName == "Piotr")
        let sentence = try #require(payload.sentence(for: notice.kind))
        #expect(sentence.hasPrefix("Piotr ") && sentence.contains("withdraws") && sentence.contains("Private lesson"))
        #expect(!sentence.contains("pack of") && notice.caption == sentence, "\(sentence)")
        #expect(payload.termsLine?.hasPrefix("5 sessions for") == true)
        let marked = try #require(payload.sentence(for: notice.kind, person: "<1>", offer: "<2>"))
        #expect(marked.contains("<1>") && marked.contains("<2>"), "stand-ins stay whole: \(marked)")
    }

    /// Each is named by the event its conversation's row tells, and none is both a booking's and a pack's.
    @Test func eachKindIsNamedByTheEventItsRowTells() {
        #expect(InboxItemKind.bookingExpired.bookingEvent == .expired && InboxItemKind.bookingExpired.packEvent == nil)
        #expect(InboxItemKind.bookingTimeWithdrawn.bookingEvent == .timeWithdrawn)
        #expect(InboxItemKind.bookingTimeWithdrawn.packEvent == nil)
        #expect(InboxItemKind.packCancelled.packEvent == .cancelled && InboxItemKind.packCancelled.bookingEvent == nil)
        #expect(BookingNoticePayload.title(for: .packCancelled) == nil && PackNoticePayload.title(for: .bookingExpired) == nil)
    }

    /// A kind a newer backend names is hidden as before, beside the three, and goes back out under its name; a
    /// known kind without its payload draws nothing.
    @Test func aKindThisBuildCannotNameIsStillTolerated() throws {
        let newer = try item(Samples.inboxBookingExpired.replacingOccurrences(of: "booking_expired", with: "booking_lapsed"))
        #expect(newer.kind == .unknown("booking_lapsed") && newer.booking != nil)
        #expect(!newer.isVisible && newer.caption == nil && BookingNoticePayload.title(for: newer.kind) == nil)
        #expect(try Samples.jsonObject(of: newer)["kind"] as? String == "booking_lapsed")

        let bare = InboxItem(id: "i1", kind: .bookingExpired, createdAt: .now)
        let barePack = InboxItem(id: "i2", kind: .packCancelled, createdAt: .now)
        #expect(!bare.isVisible && bare.caption == nil && !barePack.isVisible && barePack.caption == nil)
        let known = try [Samples.inboxBookingExpired, Samples.inboxBookingTimeWithdrawn, Samples.inboxPackCancelled].map(item)
        #expect(InboxTimeline.rows([bare, barePack, newer] + known).count == 4, "a day chip and the three cards")
    }
}
