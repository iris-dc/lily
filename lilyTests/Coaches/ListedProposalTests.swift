import Foundation
import Testing
@testable import lily

/// A new time that stands for a booking, as the lists word it for each side: the one line on the session's card
/// and the row under "To answer".
struct ListedProposalTests {
    /// Saturday 12 December 2026, noon in Berlin, for an hour; the clock stands on the Sunday before.
    private static let start = CoachTime.instant("2026-12-12", "12:00")
    private static let now = CoachTime.instant("2026-12-06", "10:00")

    /// British wording on a Berlin clock, whatever the machine is set to.
    private var format: SessionTimeFormat {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        return SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
    }

    /// A confirmed hour Felix Baum booked with Marta Kowalska, for which `side` proposed an hour later.
    private func session(proposedBy side: BookingRole, coachGone: Bool = false) -> Booking {
        let asked = Booking.fixture(bookerName: "Felix Baum", startsAt: Self.start)
        return (coachGone ? asked.withCoachGone() : asked)
            .approving(at: Self.now - .day)
            .proposed(by: side, movingBy: .hour)
    }

    /// The side that is to answer reads which time is proposed, and its row says who proposes it and which time
    /// the session has now.
    @Test func theSideThatDidNotProposeReadsWhichTimeIsProposed() throws {
        let players = try #require(ListedProposal(booking: session(proposedBy: .coach), role: .booker, now: Self.now))
        let proposed = players.newTime(format)
        let current = players.currentTime(format)

        #expect(proposed.hasPrefix("Sat 12 Dec, ") && proposed.contains("13:00") && proposed.contains("14:00"))
        #expect(!players.isReadersOwn && players.cardLine(format) == "New time proposed: \(proposed)")
        #expect(players.title == "Marta Kowalska proposes a new time")
        #expect(current.hasPrefix("Instead of Sat 12 Dec, ") && current.contains("12:00") && !current.contains("14:00"))

        let coachs = try #require(ListedProposal(booking: session(proposedBy: .booker), role: .coach, now: Self.now))
        #expect(!coachs.isReadersOwn && coachs.cardLine(format) == "New time proposed: \(proposed)")
        #expect(coachs.title == "Felix Baum proposes a new time" && coachs.currentTime(format) == current)
    }

    /// The side that proposed reads that its proposal waits, for the other side by the name they are called by.
    @Test func theSideThatProposedReadsThatItWaitsForTheOther() throws {
        let players = try #require(ListedProposal(booking: session(proposedBy: .booker), role: .booker, now: Self.now))
        let proposed = players.newTime(format)
        #expect(players.isReadersOwn && players.cardLine(format) == "You proposed \(proposed), waiting for Marta")

        let coachs = try #require(ListedProposal(booking: session(proposedBy: .coach), role: .coach, now: Self.now))
        #expect(coachs.isReadersOwn && coachs.cardLine(format) == "You proposed \(proposed), waiting for Felix")
    }

    /// The line sets one time beside another, so a day is named by its date where the card's own line says
    /// "Tomorrow".
    @Test func theDaysAreNamedByTheirDate() throws {
        let dayBefore = CoachTime.instant("2026-12-11", "09:00")
        let listed = try #require(ListedProposal(booking: session(proposedBy: .coach), role: .booker, now: dayBefore))

        #expect(listed.newTime(format).hasPrefix("Sat 12 Dec, ") && listed.currentTime(format).contains("Sat 12 Dec, "))
        #expect(format.session(from: Self.start, to: Self.start + .hour, relativeTo: dayBefore).hasPrefix("Tomorrow, "))
    }

    /// The row's last line is one sentence, the time the session has now and what the session is: the row draws
    /// it whole, on as many lines as it takes, so nothing of it may be left to a cut.
    @Test func theRowsLastLineNamesTheSessionsOwnTimeAndItsOffer() throws {
        let listed = try #require(ListedProposal(booking: session(proposedBy: .coach), role: .booker, now: Self.now))
        let line = listed.sessionLine(format)

        #expect(line == AppBranding.Groups.caption([listed.currentTime(format), "Private lesson"]))
        #expect(line.hasPrefix("Instead of Sat 12 Dec, ") && line.contains("12:00") && line.contains("13:00"))
        #expect(line.hasSuffix("Private lesson"))
    }

    /// Nothing is said without a proposal that stands: there is none, it was dropped, the session was called
    /// off or began, or the proposed time itself has passed.
    @Test func nothingIsSaidOnceNoProposalStands() {
        let booking = session(proposedBy: .coach)
        let earlier = Booking.fixture(startsAt: Self.start)
            .approving(at: Self.now - .day)
            .proposed(by: .coach, movingBy: -1 * .day)

        #expect(ListedProposal(booking: booking, role: .booker, now: Self.start - 1) != nil)
        #expect(ListedProposal(booking: booking, role: .booker, now: Self.start) == nil, "the session began")
        #expect(ListedProposal(booking: booking.droppingProposal(), role: .booker, now: Self.now) == nil)
        #expect(ListedProposal(booking: booking.cancelling(by: .coach), role: .booker, now: Self.now) == nil)
        #expect(ListedProposal(booking: earlier, role: .booker, now: Self.start - .day - 1) != nil)
        #expect(ListedProposal(booking: earlier, role: .booker, now: Self.start - .day) == nil, "its time has passed")
    }

    /// A proposal by a side this build cannot name is somebody else's to both sides, and a side this build cannot
    /// name proposed nothing. Someone whose account is gone is waited for under the name their cards show.
    @Test func aSideThisBuildCannotNameAndAnAccountThatIsGoneAreWordedPlainly() throws {
        let foreign = session(proposedBy: .unknown("operator"))
        for role in [BookingRole.booker, .coach, .unknown("operator")] {
            let listed = try #require(ListedProposal(booking: foreign, role: role, now: Self.now))
            #expect(!listed.isReadersOwn && listed.cardLine(format).hasPrefix("New time proposed: "), "\(role)")
        }

        let gone = session(proposedBy: .booker, coachGone: true)
        let listed = try #require(ListedProposal(booking: gone, role: .booker, now: Self.now))
        #expect(listed.isReadersOwn && listed.cardLine(format).hasSuffix("waiting for \(AppBranding.DeletedUser.name)"))
    }
}
