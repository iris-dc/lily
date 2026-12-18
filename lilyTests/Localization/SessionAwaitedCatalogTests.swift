import Foundation
import Testing
@testable import lily

/// The line of "Where it stands" that says whose answer a request waits for, in the languages that name the
/// person's part beside the name. The person who booked reads of the coach's answer; the coach, once they
/// answered with another time, reads of the answer of the person who booked, who is no coach. The language is
/// this test's task's alone (`AppLocale.scoped`); the process-wide `AppLocale` stays as it is.
@MainActor
struct SessionAwaitedCatalogTests {
    /// The word for a coach, by its stem, in the languages whose line names the part.
    private static let coachWords: [(language: AppLanguage, word: String)] = [
        (.russian, "тренер"), (.ukrainian, "тренер"), (.polish, "trener")
    ]

    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let request = Booking.fixture(startsAt: start, createdAt: start - 10 * .day)

    private static func reading<Text>(in language: AppLanguage, _ copy: () -> Text) -> Text {
        let context = AppLocale.Context(language: language, current: { Locale(identifier: "en_US") })
        return AppLocale.$scoped.withValue(context, operation: copy)
    }

    /// The last line of the steps as the side `role` is on reads it a day ahead of the start.
    private func awaited(_ booking: Booking, as role: BookingRole) -> String? {
        SessionTimeline.steps(for: booking, role: role, now: Self.start - .day).last?.title(for: booking, role: role)
    }

    @Test func theCoachReadsOfTheClientsAnswerNeverOfACoachs() throws {
        let proposed = request.proposed(by: .coach)

        for (language, word) in Self.coachWords {
            let (bookers, coachs) = Self.reading(in: language) { (awaited(request, as: .booker), awaited(proposed, as: .coach)) }
            let ofTheCoach = try #require(bookers)
            let ofTheClient = try #require(coachs)

            #expect(ofTheCoach.localizedCaseInsensitiveContains(word), "the premise, \(language): \(ofTheCoach)")
            #expect(ofTheCoach.contains(request.shownCoachName), "\(language): \(ofTheCoach)")
            #expect(!ofTheClient.localizedCaseInsensitiveContains(word), "\(language): \(ofTheClient)")
            #expect(ofTheClient.contains(proposed.shownBookerName), "\(language): \(ofTheClient)")
        }
    }
}
