import Foundation
import SwiftUI
import Testing
@testable import lily

/// The five booking notices of the inbox: Laurel's JSON decoded key for key, what each card says to which side,
/// and where a tap leads.
@MainActor
struct BookingNoticeTests {
    private static let samples: [(kind: InboxItemKind, json: String)] = [
        (.bookingRequested, ContractSamples.inboxBookingRequested),
        (.bookingApproved, ContractSamples.inboxBookingApproved),
        (.bookingDeclined, ContractSamples.inboxBookingDeclined),
        (.bookingCancelled, ContractSamples.inboxBookingCancelled),
        (.bookingReminder, ContractSamples.inboxBookingReminder),
    ]

    private func item(_ json: String) throws -> InboxItem {
        try ContractSamples.decode(InboxItem.self, from: json)
    }

    @Test func everyKindDecodesLaurelsItemAndGoesBackOutAsItCame() throws {
        for sample in Self.samples {
            let item = try item(sample.json)
            let booking = try #require(item.booking, "\(sample.kind.wireName)")
            #expect(item.kind == sample.kind && item.isVisible && item.inviteAnswer == nil)
            #expect(item.createdAt == APIJSONCoding.parseInstant("2026-09-25T10:00:00Z"))
            #expect(booking.bookingId == "b00c1e00-0000-4000-8000-000000000001")
            #expect(booking.coachId == "sub-7" && booking.coachName == "Marta Kowalska")
            #expect(booking.bookerId == "sub-1" && booking.bookerName == "Piotr")
            #expect(booking.offerName == "Private lesson" && booking.minutes == 60)
            #expect(booking.startsAt == APIJSONCoding.parseInstant("2026-09-26T16:00:00Z"))
            #expect(booking.endsAt == APIJSONCoding.parseInstant("2026-09-26T17:00:00Z"))
            #expect(booking.locationName == "Tennis Club Tiergarten")

            let wire = try ContractSamples.jsonObject(from: sample.json)
            let encoded = try ContractSamples.jsonObject(of: item)
            #expect(Set(encoded.keys) == Set(wire.keys))
            let sent = try #require(encoded["booking"] as? [String: AnyHashable])
            #expect(sent == wire["booking"] as? [String: AnyHashable], "\(sample.kind.wireName)")
        }
    }

    @Test func eachNoticeIsWrittenForOneSide() throws {
        #expect(try item(ContractSamples.inboxBookingRequested).booking?.recipientRole == .coach)
        #expect(try item(ContractSamples.inboxBookingApproved).booking?.recipientRole == .booker)
        #expect(try item(ContractSamples.inboxBookingDeclined).booking?.recipientRole == .booker)
        #expect(try item(ContractSamples.inboxBookingReminder).booking?.recipientRole == .coach)
        let cancelled = try #require(try item(ContractSamples.inboxBookingCancelled).booking)
        #expect(cancelled.recipientRole == .booker && cancelled.cancelledBy == .coach)
        #expect(try item(ContractSamples.inboxBookingReminder).booking?.cancelledBy == nil, "only a cancellation says who")

        let newer = ContractSamples.inboxBookingCancelled
            .replacingOccurrences(of: #""cancelledBy":"coach""#, with: #""cancelledBy":"operator""#)
        #expect(try item(newer).booking?.cancelledBy == .unknown("operator"), "a side a newer backend names still decodes")
    }

    /// Who and what in one line, by kind and by the side the notice was written for.
    @Test func theCardSaysWhoAndWhat() throws {
        let expected: [(json: String, card: [String])] = [
            (ContractSamples.inboxBookingRequested, ["Session request", "Piotr asks for Private lesson"]),
            (ContractSamples.inboxBookingApproved, ["Session confirmed", "Private lesson with Marta Kowalska is confirmed"]),
            (ContractSamples.inboxBookingDeclined, ["Request declined", "Marta Kowalska can't take Private lesson"]),
            (ContractSamples.inboxBookingCancelled, ["Session cancelled", "Marta Kowalska cancels Private lesson"]),
            (ContractSamples.inboxBookingReminder, ["Session reminder", "Private lesson with Piotr"]),
        ]
        for (json, card) in expected {
            let item = try item(json)
            let booking = try #require(item.booking)
            #expect([BookingNoticePayload.title(for: item.kind), booking.sentence(for: item.kind)] == card)
            #expect(item.caption == card.last)
        }

        let toBooker = ContractSamples.inboxBookingReminder
            .replacingOccurrences(of: #""recipientRole":"coach""#, with: #""recipientRole":"booker""#)
        #expect(try item(toBooker).caption == "Private lesson with Marta Kowalska", "a reminder names the other side")

        let byBooker = ContractSamples.inboxBookingCancelled
            .replacingOccurrences(of: #""recipientRole":"booker","cancelledBy":"coach""#,
                                  with: #""recipientRole":"coach","cancelledBy":"booker""#)
        let toCoach = try #require(try item(byBooker).booking)
        #expect(toCoach.sentence(for: .bookingCancelled) == "Piotr cancels Private lesson")
        #expect(toCoach.counterpartName == "Piotr" && toCoach.personName(for: .bookingCancelled) == "Piotr")
        #expect(BookingNoticePayload.title(for: .eventReminder) == nil && toCoach.sentence(for: .groupInvite) == nil)
    }

    /// The card's bold runs: the sentence with stand-ins is the copy the names go into.
    @Test func theSentenceTakesStandInsForItsBoldRuns() throws {
        let booking = try #require(try item(ContractSamples.inboxBookingRequested).booking)
        #expect(booking.sentence(for: .bookingRequested, person: "P", offer: "O") == "P asks for O")
        #expect(booking.personName(for: .bookingRequested) == "Piotr")
        #expect(booking.personName(for: .bookingApproved) == "Marta Kowalska")
    }

    @Test func theSessionsDayAndHoursFollowTheClock() throws {
        let booking = try #require(try item(ContractSamples.inboxBookingApproved).booking)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        let format = SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
        let dayBefore = CoachTime.instant("2026-09-25", "12:00")
        #expect(booking.sessionLine(now: dayBefore, format: format) == "Tomorrow, 18:00\u{2009}–\u{2009}19:00")
    }

    /// A known kind without its payload, and a kind this build cannot name, stay hidden as before.
    @Test func aNoticeWithoutItsBookingAndAnUnknownKindStayHidden() throws {
        let bare = InboxItem(id: "i1", kind: .bookingApproved, createdAt: .now)
        #expect(!bare.isVisible && bare.caption == nil)
        let unknown = try item(ContractSamples.inboxUnknownItem)
        #expect(!unknown.isVisible)
        let rows = InboxTimeline.rows([bare, unknown, try item(ContractSamples.inboxBookingReminder)])
        #expect(rows.count == 2, "a day chip and the one card")
        #expect(InboxItemKind.known.count == 12 && InboxItemKind(wireName: "booking_reminder") == .bookingReminder)
    }

    /// A tap opens the pane of the side the notice was written for; nothing is fetched by the inbox.
    @Test func aTapOpensThePaneOfTheSideItWasWrittenFor() async throws {
        let harness = GroupHarness()
        let request = try item(ContractSamples.inboxBookingRequested)
        let approval = try item(ContractSamples.inboxBookingApproved)
        let viewModel = await harness.openInbox([request, approval])

        await viewModel.openBooking(for: request)
        await viewModel.openBooking(for: approval)
        await viewModel.openBooking(for: InboxItem(id: "i9", kind: .bookingReminder, createdAt: .now))

        let id = "b00c1e00-0000-4000-8000-000000000001"
        #expect(harness.bookingNotices.opened == [
            .init(role: .coach, bookingID: id, source: "notice \(request.id)"),
            .init(role: .booker, bookingID: id, source: "notice \(approval.id)"),
        ])
        #expect(!viewModel.isBusy(request) && harness.presentedError == nil)
    }

    /// A notice counts as unread like any item, and one that arrives live is handed on, so the coaches lists can
    /// be marked stale.
    @Test func aLiveNoticeIsUnreadAndIsHandedOn() async throws {
        let harness = GroupHarness()
        var arrived: [String] = []
        harness.inbox.onLiveItem = { arrived.append($0.id) }
        let notice = try item(ContractSamples.inboxBookingApproved)

        harness.inbox.apply(notice)
        #expect(harness.inbox.hasUnread && harness.inbox.newestVisible == notice && arrived == [notice.id])
    }
}

/// Where a notice about a booking leads: the pane of the side it was written for, read anew.
@MainActor
struct BookingNoticeOpenerTests {
    private let coach = SpyCoachProfileStore()
    private let changes = ChangeTracker()
    private let navigation = AppNavigation()
    private let logger = SpyLogger()

    private func makeOpener() -> BookingNoticeOpener {
        BookingNoticeOpener(coach: coach, changes: changes, navigation: navigation, logger: logger)
    }

    @Test func aBookersNoticeLandsOnMySessionsAndMarksTheListsStale() async {
        navigation.coachesPath.append("something pushed")
        navigation.isProfilePresented = true

        await makeOpener().open(for: .booker, bookingID: "b1", from: "notice i1")

        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .mySessions)
        #expect(navigation.coachesPath.isEmpty && !navigation.isProfilePresented && navigation.coachesLanding == 1)
        #expect(changes.version == 1 && coach.loadIfStaleCount == 0)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking b1 opened from notice i1") == 1)
    }

    /// The Coaching pane is offered only once the caller's coach is known: a coach the store holds is read only
    /// when stale, never asked for anew.
    @Test func aCoachsNoticeLandsOnCoachingOnceTheCoachIsKnown() async {
        coach.coach = .fixture(id: TestFixtures.user.id)

        await makeOpener().open(for: .coach, bookingID: "b2", from: "a notification")

        #expect(coach.loadIfStaleCount == 1 && coach.reloadCount == 0)
        #expect(navigation.coachesSegment == .coaching && navigation.selectedTab == .coaches && changes.version == 1)
    }

    /// The store holds "no coach" and the notice says otherwise (the caller became a coach on another device):
    /// that answer is asked for again before the landing.
    @Test func aCoachsNoticeAsksAgainWhenTheStoreKnowsOfNoCoach() async {
        coach.hasLoaded = true
        coach.reloaded = .fixture(id: TestFixtures.user.id)

        await makeOpener().open(for: .coach, bookingID: "b5", from: "a notification")

        #expect(coach.reloadCount == 1 && coach.loadIfStaleCount == 0 && navigation.coachesSegment == .coaching)
    }

    /// Announced to a coach, but the caller is none (the profile went, another account): the pane everyone has.
    @Test func someoneWhoIsNoCoachLandsOnMySessions() async {
        await makeOpener().open(for: .coach, bookingID: "b3", from: "a conversation")
        await makeOpener().open(for: .unknown("operator"), bookingID: "b4", from: "a notification")

        #expect(navigation.coachesSegment == .mySessions && navigation.coachesLanding == 2 && coach.reloadCount == 1)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "the caller is none") == 1)
    }
}
