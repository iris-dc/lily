import Foundation
@testable import lily

/// A `CoachRepository` over the scriptable fake whose read of the starts can be parked. The fake records the
/// request and its answer is taken when the request is made, then handed over when the hold lifts, as a
/// response that was on its way: a test can move the page while a read is out and see what its answer does. A
/// caller cancelled while parked learns of it when the hold lifts, as a URLSession task does.
@MainActor
final class HeldCoachRepository: CoachRepository {
    let fake: FakeCoachRepository
    /// Parks the read of the starts.
    let slotsHold = RequestHold()

    init(_ fake: FakeCoachRepository) {
        self.fake = fake
    }

    func coaches(near position: Coordinate?, type: EventType?) async throws -> [Coach] {
        try await fake.coaches(near: position, type: type)
    }

    func coach(id: String) async throws -> Coach {
        try await fake.coach(id: id)
    }

    func slots(coachID: String, offerID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots {
        let answer: Result<CoachSlots, any Error>
        do {
            answer = .success(try await fake.slots(coachID: coachID, offerID: offerID, from: day, days: days))
        } catch {
            answer = .failure(error)
        }
        try await slotsHold.waitOrThrow()
        return try answer.get()
    }

    func reviews(coachID: String, cursor: String?) async throws -> Page<CoachReview> {
        try await fake.reviews(coachID: coachID, cursor: cursor)
    }
}
