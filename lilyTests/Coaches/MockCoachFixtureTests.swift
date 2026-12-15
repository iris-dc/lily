import Foundation
import Testing
@testable import lily

/// The mock's seeded world is the one section 5 of the coaches plan states, relative to now.
@MainActor
struct MockCoachFixtureTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }

    @Test func theListIsThePlansSixCoaches() async throws {
        let coaches = try await mock.coaches(near: nil, type: nil)

        #expect(coaches.map(\.id) == MockCoachFixtures.coachIDs)
        #expect(coaches.map(\.displayName) == ["Marta Kowalska", "Jonas Weber", "Aylin Demir", "Tomasz Nowak", "Lena Fischer",
                                               "Daniel Okafor"])
        #expect(coaches.map(\.types) == [[.tennis], [.football], [.yoga, .running], [.padel], [.swimming], [.basketball]])
        #expect(coaches.map(\.venueName) == ["Tennis Club Tiergarten", nil, "Volkspark Friedrichshain",
                                             "Padel Berlin Mitte", "Stadtbad Mitte", "Mauerpark Courts"])
        #expect(coaches[1].coordinate == Coordinate(latitude: 52.54, longitude: 13.41), "Jonas has an area and no venue")
        #expect(coaches.map(\.rating.count) == [38, 21, 12, 54, 9, 0])
        #expect(coaches.map(\.rating.average) == [4.9, 4.8, 5.0, 4.7, 4.6, nil])
        #expect(coaches.map(\.sessionCount) == [214, 96, 41, 302, 27, 0])
        #expect(coaches.map(\.availableDays) == [[1, 2, 4, 6], [1, 2, 3, 4, 5], [2, 4, 6, 7], [1, 2, 3, 4, 5], [3, 5, 7], [6, 7]])
        #expect(coaches.allSatisfy { $0.listed && $0.timeZone == "Europe/Berlin" })
        #expect(coaches.allSatisfy { $0.weeklyHours == nil && $0.nextFreeAt != nil })
        #expect(coaches[5].isNew && coaches[0].headline == "Former WTA-ranked player, all levels")
        #expect(coaches[0].about == MockCoachFixtures.martaAbout && coaches[0].about.hasPrefix("I played on the WTA tour"))
    }

    @Test func theOffersAreThePlansWithLowerCaseUUIDs() async throws {
        let coaches = try await mock.coaches(near: nil, type: nil)
        let offers = coaches.map { $0.offers.map { "\($0.name) \($0.minutes) \($0.price?.amount ?? 0)" } }

        #expect(offers[0] == ["Private lesson 60 45", "Extended session 90 60", "Junior lesson 45 30"])
        #expect(offers[1] == ["Goalkeeper session 60 35", "Match analysis 90 50"])
        #expect(offers[2] == ["Running form check 60 30", "Mobility session 45 25"])
        #expect(offers[3] == ["Padel lesson 90 50", "Intro lesson 60 35"])
        #expect(offers[4] == ["Technique lesson 45 40"] && offers[5] == ["Shooting session 60 25"])
        let ids = coaches.flatMap { $0.offers.map(\.id) }
        #expect(Set(ids).count == ids.count && ids.allSatisfy { TestFixtures.isBackendEventId($0) && $0 == $0.lowercased() })
        #expect(coaches.flatMap(\.offers).allSatisfy { $0.price?.currencyCode == "EUR" && $0.hasValidLength })
    }

    /// The caller, as the person who booked: a request waiting with Marta, a confirmed session with Aylin and
    /// yesterday's session with Marta, still to be reviewed; by start, as the backend lists them, between the
    /// earlier session that has notes and the later one that has a new time to answer
    /// (`MockSessionChangeFixtureTests`).
    @Test func theCallersBookingsAreThePlansThree() async throws {
        let bookings = try await mock.bookings(as: .booker)
        try #require(bookings.count == 5)
        let (finished, pending, upcoming) = (bookings[1], bookings[2], bookings[3])

        #expect(bookings.map(\.id) == [MockCoachFixtures.callerNotedBookingID, MockCoachFixtures.callerFinishedBookingID,
                                       MockCoachFixtures.callerPendingBookingID, MockCoachFixtures.callerUpcomingBookingID,
                                       MockCoachFixtures.callerNewTimeBookingID])
        #expect(bookings.allSatisfy { $0.bookerId == TestFixtures.user.id && $0.sessionsTogether == nil })
        #expect(pending.status == .pending && pending.coachName == "Marta Kowalska" && pending.offer.name == "Private lesson")
        #expect(pending.startsAt == CoachTime.instant("2026-12-08", "18:00"))
        #expect(pending.note == "First session. I would like to work on my backhand." && !pending.canReview)
        #expect(upcoming.status == .approved && upcoming.coachId == MockCoachFixtures.aylinID)
        #expect(upcoming.offer.name == "Running form check" && upcoming.startsAt == CoachTime.instant("2026-12-12", "09:00"))
        #expect(finished.status == .approved && finished.coachId == MockCoachFixtures.martaID)
        #expect(finished.endsAt == CoachTime.instant("2026-12-05", "19:00") && !finished.reviewed && finished.canReview)
        #expect(pending.locationName == "Tennis Club Tiergarten" && pending.types == [.tennis])
        #expect(pending.zone == CoachTime.berlin)
        #expect(TestFixtures.isBackendEventId(pending.id))
    }

    /// Other people's sessions and the caller's own request hold half hours of Marta's coming week.
    @Test func martasGridShowsTakenStarts() async throws {
        #expect(try await world.isFreeAtMarta("2026-12-07", "16:00") == true)
        #expect(try await world.isFreeAtMarta("2026-12-07", "17:00") == false, "Felix's lesson")
        #expect(try await world.isFreeAtMarta("2026-12-08", "18:00") == false, "the caller's own request")
        #expect(try await world.isFreeAtMarta("2026-12-08", "17:30") == false, "an hour from 17:30 runs into it")
        #expect(try await world.isFreeAtMarta("2026-12-08", "19:00") == true)
        #expect(try await world.isFreeAtMarta("2026-12-10", "19:00") == false, "Sara's ninety minutes from 18:00")
        #expect(try await world.isFreeAtMarta("2026-12-10", "19:30") == true)
        #expect(try await world.isFreeAtMarta("2026-12-12", "10:30") == false, "Piotr's junior lesson holds two half hours")
        #expect(try await world.isFreeAtMarta("2026-12-12", "11:00") == true)
        #expect(try await world.isFreeAtMarta("2026-12-09", "16:00") == nil, "Marta is closed on Wednesdays")
        let marta = try await mock.coach(id: MockCoachFixtures.martaID)
        #expect(marta.nextFreeAt == CoachTime.instant("2026-12-07", "16:00"), "the junior lesson's first free start")
    }

    @Test func withoutTheLaunchArgumentTheCallerIsNoCoach() async throws {
        #expect(try await mock.coach() == nil)
        await #expect(throws: AppError.coachNotFound) { try await mock.bookings(as: .coach) }
        await #expect(throws: AppError.coachNotFound) { try await mock.schedule(from: CoachTime.day("2026-12-07"), days: 7) }
    }

    /// `-mock-coach`: the caller's own coach, two requests waiting, a confirmed session, and after those the
    /// session a client proposed a new time for (`MockSessionChangeFixtureTests`).
    @Test func withTheLaunchArgumentTheCallerIsACoachWithRequestsWaiting() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true).mock
        let own = try #require(try await coaching.coach())
        let received = try await coaching.bookings(as: .coach)
        let coming = received.filter { $0.startsAt > MockCoachWorld.start }
        let (piotr, sara, mia) = (coming[0], coming[1], coming[2])

        #expect(own.id == TestFixtures.user.id && own.types == [.tennis] && own.listed && own.sessionCount == 4 && own.isNew)
        #expect(own.headline == "Club coach for adults, beginners welcome" && own.locationName == "Tennisplätze Monbijoupark")
        #expect(own.offers.map { "\($0.name) \($0.minutes) \($0.price?.amount ?? 0)" } == ["Lesson 60 40"])
        #expect(own.weeklyHours == [.fixture(days: [1, 2, 3, 4, 5], from: 17, to: 21), .fixture(days: [6], from: 9, to: 13)])
        #expect(received.count == 6, "two earlier sessions and four to come")
        #expect(received.allSatisfy { $0.coachId == TestFixtures.user.id })
        #expect(piotr.id == MockCoachFixtures.piotrRequestID && piotr.status == .pending && piotr.bookerName == "Piotr")
        #expect(piotr.startsAt == CoachTime.instant("2026-12-08", "18:00") && piotr.note == "Second session, still the serve")
        #expect(piotr.sessionsTogether == 2 && !piotr.isNewClient)
        #expect(sara.id == MockCoachFixtures.saraRequestID && sara.status == .pending && sara.note == nil && sara.isNewClient)
        #expect(sara.startsAt == CoachTime.instant("2026-12-10", "17:00") && sara.sessionsTogether == 0)
        #expect(mia.id == MockCoachFixtures.miaSessionID && mia.status == .approved)
        #expect(mia.startsAt == CoachTime.instant("2026-12-12", "10:00"))
        #expect(try await coaching.bookings(as: .booker).count == 5, "the caller's own bookings stay")
        #expect(try await coaching.coaches(near: nil, type: nil).first?.id == MockCoachFixtures.martaID)
        #expect(try await coaching.coaches(near: nil, type: nil).count == 7, "the caller's coach is listed too")
    }

    /// As many reviews as the star counts say, newest first, twenty to a page; Marta's newest four are the quoted ones.
    @Test func reviewsMatchTheRatingsAndPage() async throws {
        let first = try await mock.reviews(coachID: MockCoachFixtures.martaID, cursor: nil)
        let second = try await mock.reviews(coachID: MockCoachFixtures.martaID, cursor: first.nextCursor)
        let all = first.items + second.items

        #expect(first.items.count == 20 && first.nextCursor == first.items.last?.id && second.items.count == 18)
        #expect(second.nextCursor == nil)
        #expect(all.map(\.createdAt) == all.map(\.createdAt).sorted(by: >) && Set(all.map(\.id)).count == 38)
        #expect(first.items.prefix(4).map(\.authorName) == ["Piotr", "Sara", "Mia", "Felix"])
        #expect(first.items.prefix(4).map(\.stars) == [5, 5, 4, 5])
        #expect(first.items[0].text == "Fixed my serve toss in one session. Clear and patient.")
        #expect(first.items[0].tags == [.clearExplanations, .punctual] && first.items[2].tags == [.clearExplanations, .goodValue])
        #expect(all.filter { $0.stars == 4 }.count == 3 && all.filter { $0.stars == 5 }.count == 35)
        #expect(all.contains { $0.text == nil } && all.allSatisfy { $0.coachId == MockCoachFixtures.martaID })

        for coach in try await mock.coaches(near: nil, type: nil) {
            var reviews: [CoachReview] = []
            var cursor: String?
            repeat {
                let page = try await mock.reviews(coachID: coach.id, cursor: cursor)
                reviews += page.items
                cursor = page.nextCursor
            } while cursor != nil
            let counted = (1...5).map { stars in reviews.filter { $0.stars == stars }.count }
            #expect(counted == coach.rating.distribution, "\(coach.displayName)")
        }
    }

    /// The fixtures hold whenever the mock starts: any weekday, and the two nights the clocks change in Berlin.
    @Test(arguments: ["2026-12-07 08:00", "2026-12-08 19:00", "2026-12-12 23:30", "2027-03-27 12:00", "2027-03-28 12:00",
                      "2027-10-30 22:00", "2027-10-31 04:00", "2027-01-01 00:00"])
    func theWorldHoldsWheneverItStarts(start: String) async throws {
        let parts = start.split(separator: " ").map(String.init)
        let now = CoachTime.instant(parts[0], parts[1])
        let coaching = MockCoachWorld(callerIsCoach: true, now: now).mock
        let mine = Dictionary(uniqueKeysWithValues: try await coaching.bookings(as: .booker).map { ($0.id, $0) })
        let received = Dictionary(uniqueKeysWithValues: try await coaching.bookings(as: .coach).map { ($0.id, $0) })
        let finished = try #require(mine[MockCoachFixtures.callerFinishedBookingID])
        let pending = try #require(mine[MockCoachFixtures.callerPendingBookingID])
        let upcoming = try #require(mine[MockCoachFixtures.callerUpcomingBookingID])
        let piotr = try #require(received[MockCoachFixtures.piotrRequestID])
        let sara = try #require(received[MockCoachFixtures.saraRequestID])
        let mia = try #require(received[MockCoachFixtures.miaSessionID])

        #expect(mine.count == 5 && received.count == 6)
        #expect(finished.canReview && finished.endsAt <= now && finished.endsAt > now - 2 * .day)
        #expect(pending.status == .pending && upcoming.status == .approved && mia.status == .approved)
        #expect(piotr.status == .pending && piotr.sessionsTogether == 2 && sara.status == .pending && sara.sessionsTogether == 0)
        for booking in [pending, upcoming, piotr, sara, mia] {
            let coach = try coaching.stored(booking.coachId)
            #expect(booking.startsAt > now + AppConfig.Coaches.minLead, "\(booking.id) can still be answered and cancelled")
            #expect(booking.startsAt <= now + 8 * .day, "\(booking.id) is within the coming week")
            #expect(coaching.calendar(of: coach).isStart(booking.startsAt, minutes: booking.offer.minutes), "\(booking.id)")
        }
    }
}
