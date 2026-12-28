import Foundation

#if DEBUG
/// The coaches of a mock run, the world the plan's fixtures name, around Berlin and relative to now: six coaches,
/// five at real venues and Jonas at none, his spot being the centre of the area he works in (Marta with three
/// offers, two pages of reviews and some of her coming half hours taken; Daniel new, with no review yet; Marta,
/// Aylin and Tomasz with a meeting point; Marta's private lesson and Aylin's running form check with packs,
/// `+Packs`), the caller's own bookings (`+Bookings`: a
/// request waiting with Marta, a confirmed session with Aylin, a session with Marta that ended yesterday and is
/// still to be reviewed, a confirmed one Marta proposed a new time for and an earlier one she wrote notes on) and,
/// when the caller is a coach (`-mock-coach`), their own coach with two requests waiting, a confirmed session and
/// one a client proposed a new time for. The caller is `callerMarker` in every stored row; the repository swaps
/// in whoever is signed in when it answers.
nonisolated enum MockCoachFixtures {
    /// Stands for the caller wherever a fixture names them, the marker the other mocks use.
    static let callerMarker = MockTournamentFixtures.callerMarker
    static let martaID = "mock-coach-marta"
    static let jonasID = "mock-coach-jonas"
    static let aylinID = "mock-coach-aylin"
    static let tomaszID = "mock-coach-tomasz"
    static let lenaID = "mock-coach-lena"
    static let danielID = "mock-coach-daniel"
    /// The six coaches of the list, newest coach first, which is the order a list without a position answers.
    static let coachIDs = [martaID, jonasID, aylinID, tomaszID, lenaID, danielID]
    /// Every fixture coach's hours are local to Berlin.
    static let timeZone = "Europe/Berlin"
    static let currencyCode = "EUR"
    static let martaPrivateLessonID = offerID("6d617274", 1)
    static let martaExtendedSessionID = offerID("6d617274", 2)
    static let martaJuniorLessonID = offerID("6d617274", 3)
    static let aylinRunningFormID = offerID("61796c69", 1)
    static let callerLessonID = offerID("63616c6c", 1)
    static let martaAbout = "I played on the WTA tour for six years and have coached adults and juniors since 2019. "
        + "Sessions are built around one thing you want to fix, with video of your stroke at the end."
    static let martaMeetingPoint = "Court 4, behind the clubhouse"
    static let aylinMeetingPoint = "Märchenbrunnen, by the fountain steps"
    static let tomaszMeetingPoint = "Reception desk, first floor"
    /// The caller's own coach: where they meet people, and what they usually send with an approval.
    static let callerMeetingPoint = "Clubhouse door, court 3"
    static let callerInvitation = "We meet at the clubhouse door. Bring water and flat shoes."
    /// What Aylin sent when she approved the caller's session.
    static let aylinInvitation = "See you there! We meet at the Märchenbrunnen, by the fountain steps. "
        + "Bring running shoes and a bottle of water."

    static var zone: TimeZone { TimeZone(identifier: timeZone) ?? .gmt }
    private static let weekdaysMondayToFriday = Array(1...5)
    private static let daysPerWeek = 7

    /// One coach as the table of fixtures states it.
    struct Template {
        let id: String
        let name: String
        let types: [EventType]
        let headline: String
        let about: String
        /// The venue the coach works at; `nil` for one who agrees a place with each client.
        let venueName: String?
        /// The venue's spot, or the centre of the coach's area.
        let coordinate: Coordinate
        let offers: [CoachOffer]
        let hours: [WeeklyHours]
        /// How many reviews gave one to five stars.
        let stars: [Int]
        let sessions: Int
        /// Where exactly the coach meets people at the place; most name none.
        var meetingPoint: String?
        /// What the coach usually sends with an approval: the caller's own coach alone has one to read.
        var invitation: String?
    }

    static let templates: [Template] = [
        Template(id: martaID,
                 name: "Marta Kowalska",
                 types: [.tennis],
                 headline: "Former WTA-ranked player, all levels",
                 about: martaAbout,
                 venueName: "Tennis Club Tiergarten",
                 coordinate: spot(52.5183, 13.3398),
                 offers: [offer(martaPrivateLessonID, "Private lesson", 60, 45, packs: martaPrivateLessonPacks),
                          offer(martaExtendedSessionID, "Extended session", 90, 60),
                          offer(martaJuniorLessonID, "Junior lesson", 45, 30)],
                 hours: [hours([1, 2, 4], 16, 21), hours([6], 9, 14)],
                 stars: [0, 0, 0, 3, 35],
                 sessions: 214,
                 meetingPoint: martaMeetingPoint),
        // The coach without a venue: found by his area, around the Jahn-Sportpark, and met where the two agree.
        // His spot is as coarse as the backend keeps one without a venue.
        Template(id: jonasID,
                 name: "Jonas Weber",
                 types: [.football],
                 headline: "Goalkeeper coach, UEFA B licence",
                 about: "Ten years between the posts, now coaching keepers of every age. Footwork first, then the dives.",
                 venueName: nil,
                 coordinate: spot(52.54, 13.41),
                 offers: [offer(offerID("6a6f6e61", 1), "Goalkeeper session", 60, 35),
                          offer(offerID("6a6f6e61", 2), "Match analysis", 90, 50)],
                 hours: [hours(weekdaysMondayToFriday, 17, 20)],
                 stars: [0, 0, 1, 2, 18],
                 sessions: 96),
        Template(id: aylinID,
                 name: "Aylin Demir",
                 types: [.yoga, .running],
                 headline: "Mobility and running form",
                 about: "Yoga teacher and marathon runner. I look at how you move before how fast you go.",
                 venueName: "Volkspark Friedrichshain",
                 coordinate: spot(52.5286, 13.4336),
                 offers: [offer(aylinRunningFormID, "Running form check", 60, 30, packs: aylinRunningFormPacks),
                          offer(offerID("61796c69", 2), "Mobility session", 45, 25)],
                 hours: [hours([2, 4], 7, 10), hours([6, 7], 8, 12)],
                 stars: [0, 0, 0, 0, 12],
                 sessions: 41,
                 meetingPoint: aylinMeetingPoint),
        Template(id: tomaszID,
                 name: "Tomasz Nowak",
                 types: [.padel],
                 headline: "Padel for beginners and improvers",
                 about: "I started padel at thirty and know what a beginner needs to hear. Sessions for one or two players.",
                 venueName: "Padel Berlin Mitte",
                 coordinate: spot(52.5316, 13.3847),
                 offers: [offer(offerID("746f6d61", 1), "Padel lesson", 90, 50),
                          offer(offerID("746f6d61", 2), "Intro lesson", 60, 35)],
                 hours: [hours(weekdaysMondayToFriday, 12, 20)],
                 stars: [0, 1, 3, 7, 43],
                 sessions: 302,
                 meetingPoint: tomaszMeetingPoint),
        Template(id: lenaID,
                 name: "Lena Fischer",
                 types: [.swimming],
                 headline: "Freestyle technique for adults",
                 about: "Former club swimmer. Calm, clear cues, one fix at a time.",
                 venueName: "Stadtbad Mitte",
                 coordinate: spot(52.5296, 13.3939),
                 offers: [offer(offerID("6c656e61", 1), "Technique lesson", 45, 40)],
                 hours: [hours([3, 5], 18, 21), hours([7], 10, 13)],
                 stars: [0, 0, 1, 2, 6],
                 sessions: 27),
        Template(id: danielID,
                 name: "Daniel Okafor",
                 types: [.basketball],
                 headline: "Shooting and footwork",
                 about: "New here. I played college ball in Lagos and Berlin and am happy to work on your shot.",
                 venueName: "Mauerpark Courts",
                 coordinate: spot(52.5437, 13.4024),
                 offers: [offer(offerID("64616e69", 1), "Shooting session", 60, 25)],
                 hours: [hours([6, 7], 10, 16)],
                 stars: [0, 0, 0, 0, 0],
                 sessions: 0),
    ]

    /// The caller's own coach under `-mock-coach`: its four approved fixture sessions are its count, nobody has
    /// reviewed it yet, and it has a meeting point and a usual invitation.
    static var callerTemplate: Template {
        Template(id: callerMarker,
                 name: AppBranding.Groups.Create.mockOwnerName,
                 types: [.tennis],
                 headline: "Club coach for adults, beginners welcome",
                 about: "",
                 venueName: "Tennisplätze Monbijoupark",
                 coordinate: spot(52.5236, 13.3975),
                 offers: [offer(callerLessonID, "Lesson", 60, 40, packs: callerLessonPacks)],
                 hours: [hours(weekdaysMondayToFriday, 17, 21), hours([6], 9, 13)],
                 stars: [0, 0, 0, 0, 0],
                 sessions: 4,
                 meetingPoint: callerMeetingPoint,
                 invitation: callerInvitation)
    }

    /// The coaches as the mock stores them, by id: general hours and the usual invitation included, which the
    /// read hands to the owner alone, `nextFreeAt` left to the read.
    static func coaches(now: Date, callerIsCoach: Bool) -> [String: Coach] {
        let all = templates + (callerIsCoach ? [callerTemplate] : [])
        let made = all.enumerated().map { index, template in
            Coach(id: template.id,
                  displayName: template.name,
                  headline: template.headline,
                  about: template.about,
                  types: template.types,
                  venueName: template.venueName,
                  coordinate: template.coordinate,
                  meetingPoint: template.meetingPoint,
                  timeZone: timeZone,
                  offers: template.offers,
                  rating: CoachRating(distribution: template.stars),
                  sessionCount: template.sessions,
                  availableDays: template.hours.availableDays,
                  weeklyHours: template.hours,
                  invitationText: template.invitation,
                  createdAt: now.addingTimeInterval(-TimeInterval(index + 1) * .day * Double(daysPerWeek)))
                .holding(template.id == callerMarker ? [] : drawnPhotos(of: template.id, place: index), avatar: nil)
        }
        return Dictionary(uniqueKeysWithValues: made.map { ($0.id, $0) })
    }

    /// The first date after today, in the coaches' zone, that falls on `weekday` (ISO, Monday 1), at `hour`: the
    /// plan's "next Tuesday 18:00", never today's. `weeksLater` moves it on by whole weeks, past the week that
    /// holds today whatever day that is.
    static func next(_ weekday: Int, at hour: Int, after now: Date, weeksLater: Int = 0) -> Date {
        let today = CalendarDay(now, in: zone)
        let ahead = (weekday - today.weekday + daysPerWeek - 1) % daysPerWeek + 1
        return instant(today.adding(days: ahead + weeksLater * daysPerWeek), hour)
    }

    /// `hour` on the coaches' clock, `days` days after the date `moment` falls on there.
    static func clockTime(_ hour: Int, daysAfter days: Int, _ moment: Date) -> Date {
        instant(CalendarDay(moment, in: zone).adding(days: days), hour)
    }

    /// `days` days before today, in the coaches' zone, at `hour`.
    static func daysAgo(_ days: Int, at hour: Int, from now: Date) -> Date {
        instant(CalendarDay(now, in: zone).adding(days: -days), hour)
    }

    /// The person a fixture names, under the id scheme the other mocks give people.
    static func personID(_ name: String) -> String {
        MockGroupFixtures.memberID(for: name)
    }

    /// The display name of anyone the coaches world names (a coach, a client, a reviewer); `nil` for anyone else.
    static func displayName(ofUser userID: String) -> String? {
        if let coach = templates.first(where: { $0.id == userID }) { return coach.name }
        return people.first { personID($0) == userID }
    }

    /// Everyone but the coaches: the clients of the bookings and the authors of the reviews.
    static let people = ["Piotr", "Sara", "Mia", "Felix"] + reviewers

    private static func instant(_ day: CalendarDay, _ hour: Int) -> Date {
        day.instant(at: ClockTime(hour: hour), in: zone) ?? day.start(in: zone)
    }

    private static func spot(_ latitude: Double, _ longitude: Double) -> Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }

    /// `packs` are the ones the offer lists (`+Packs`); most list none.
    private static func offer(_ id: String,
                              _ name: String,
                              _ minutes: Int,
                              _ euros: Decimal,
                              packs: [OfferPack]? = nil) -> CoachOffer {
        CoachOffer(id: id, name: name, minutes: minutes, price: Price(amount: euros, currencyCode: currencyCode), packs: packs)
    }

    private static func hours(_ days: [Int], _ from: Int, _ to: Int) -> WeeklyHours {
        WeeklyHours(days: days, from: ClockTime(hour: from), to: ClockTime(hour: to))
    }

    /// A lower-case UUID, the shape of a client-chosen id: a coach's own prefix and the offer's number.
    private static func offerID(_ prefix: String, _ number: Int) -> String {
        String(format: "%@-0000-4000-8000-%012d", prefix, number)
    }
}
#endif
