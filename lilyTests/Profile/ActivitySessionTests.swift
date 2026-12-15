import Foundation
import Testing
@testable import lily

/// A finished coach session as Activity's row words it, and which bookings are history at all.
@MainActor
struct ActivitySessionTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// After every fixture below that started in the past has ended.
    private static let now = start + .day

    /// A request with the fixture coach, an hour long, starting `hours` after the fixtures' start.
    private static func booking(_ id: String, startingAfter hours: Double = 0, bookerName: String = "Piotr") -> Booking {
        .fixture(id: id, bookerName: bookerName, startsAt: start + hours * .hour)
    }

    private static func confirmed(_ id: String, startingAfter hours: Double = 0) -> Booking {
        booking(id, startingAfter: hours).approving(at: start - .day)
    }

    /// Only a confirmed session whose end has passed took place: one still ahead or under way, a request left
    /// unanswered, and a declined or cancelled one are no history, on either side.
    @Test func onlyConfirmedSessionsThatEndedAreHistoryLatestFirst() {
        let taken = [Self.confirmed("older"),
                     Self.confirmed("newer", startingAfter: 5),
                     Self.confirmed("under-way", startingAfter: 23.5),
                     Self.confirmed("ahead", startingAfter: 48),
                     Self.booking("unanswered"),
                     Self.booking("declined").declining(at: Self.start - .day),
                     Self.confirmed("cancelled").cancelling(by: .coach)]
        let given = [Self.confirmed("given", startingAfter: 2), Self.booking("asked-of-the-coach")]

        let history = ActivitySession.history(taken: taken, given: given, now: Self.now)

        let (ids, roles) = (history.map(\.id), history.map(\.role))
        #expect(ids == ["newer", "given", "older"])
        #expect(roles == [.booker, .coach, .booker], "each row keeps the side the caller was on")
        #expect(ActivitySession.history(taken: [], given: [], now: Self.now).isEmpty)
    }

    /// Two sessions that began at the same instant keep one order from load to load.
    @Test func sessionsOfOneInstantAreOrderedByTheirIDs() {
        let history = ActivitySession.history(taken: [Self.confirmed("a")], given: [Self.confirmed("b")], now: Self.now)

        let ids = history.map(\.id)
        #expect(ids == ["b", "a"])
    }

    /// The row names the offer and the other person; its caption says who that person was to the caller, then
    /// the day and the place.
    @Test func aRowNamesTheOfferAndTheOtherSideAndSaysWhichSideTheCallerWasOn() {
        let booking = Self.confirmed("b1")
        let day = booking.startsAt.formatted(LilyTheme.DateStyles.date)
        let taken = ActivitySession(booking: booking, role: .booker)
        let given = ActivitySession(booking: booking, role: .coach)

        #expect(taken.title == AppBranding.Groups.caption(["Private lesson", "Marta Kowalska"]))
        #expect(taken.caption() == AppBranding.Groups.caption([AppBranding.Activity.yourCoach, day, "Tennis Club Tiergarten"]))
        #expect(given.title == AppBranding.Groups.caption(["Private lesson", "Piotr"]))
        #expect(given.caption() == AppBranding.Groups.caption([AppBranding.Activity.yourClient, day, "Tennis Club Tiergarten"]))
        #expect(AppBranding.Activity.yourCoach != AppBranding.Activity.yourClient)
    }

    /// The day is the device's, as on the session's own page, and not the coach's: a session late in the coach's
    /// evening reads the next day on a device further east, in the row as on the page it opens.
    @Test func theDayIsReadOnTheDevicesClockNotTheCoachs() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        var coachs = Calendar(identifier: .gregorian)
        coachs.timeZone = berlin
        var devices = Calendar(identifier: .gregorian)
        devices.timeZone = tokyo
        let lateEvening = try #require(coachs.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 23, minute: 30)))
        let booking = Booking.fixture(startsAt: lateEvening).approving(at: lateEvening - .day)
        let row = ActivitySession(booking: booking, role: .booker)
        var style = LilyTheme.DateStyles.date
        style.timeZone = tokyo
        let nextDay = lateEvening.formatted(style)
        style.timeZone = berlin
        let thatDay = lateEvening.formatted(style)

        #expect(booking.zone == berlin && thatDay != nextDay)
        #expect(row.caption(on: devices).contains(nextDay) && !row.caption(on: devices).contains(thatDay))
        #expect(row.caption(on: coachs).contains(thatDay))
    }

    /// A coach whose account is gone reads as the tombstone, as on every other row of theirs.
    @Test func aDeletedCoachReadsAsTheTombstone() {
        let gone = Booking.fixture(coach: .fixture(deleted: true)).approving(at: Self.start - .day)

        let row = ActivitySession(booking: gone, role: .booker)

        #expect(row.title == AppBranding.Groups.caption(["Private lesson", AppBranding.DeletedUser.name]))
    }

    /// A session with a coach who names no venue, or a blank one, says who and when and leaves no dot behind.
    @Test func aSessionWithoutAVenueLeavesItOutOfTheCaption() {
        for venueName in [nil, "  "] {
            let booking = Booking.fixture(coach: .fixture(venueName: venueName)).approving(at: Self.start - .day)

            let row = ActivitySession(booking: booking, role: .booker)

            let day = booking.startsAt.formatted(LilyTheme.DateStyles.date)
            #expect(row.caption() == AppBranding.Groups.caption([AppBranding.Activity.yourCoach, day]))
            #expect(!row.caption().hasSuffix(AppBranding.Events.captionSeparator))
        }
    }
}
