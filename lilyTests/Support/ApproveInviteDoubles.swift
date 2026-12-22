import Foundation
@testable import lily

extension BookingRepository {
    /// An approval without a message, for the suites that are not about the invitation.
    func approve(id: String) async throws -> Booking {
        try await approve(id: id, message: nil)
    }
}

extension FakeMyCoachRepository {
    /// Keeps the usual text on the stored coach the way the backend would; someone who is no coach has none.
    /// `saveHold` parks it between its sending and its answer, as it parks a profile's save.
    func saveInvitation(_ text: String?) async throws {
        savedInvitations.append(text)
        try await saveHold.waitOrThrow()
        try throwIfScripted()
        guard let coach = stored else { throw AppError.coachNotFound }
        stored = coach.settingInvitationText(text)
        try loseAnswerIfScripted()
    }
}

/// An own-coach repository whose read answers what the backend held when the request arrived, however long the
/// answer is on its way: the read that leaves before a write and answers after it. Everything else is the
/// scripted backend's.
@MainActor
final class EarlyReadMyCoachRepository: MyCoachRepository {
    let backend: FakeMyCoachRepository
    /// Parks a read's answer, taken already, while enabled.
    let answerHold = RequestHold()

    init(backend: FakeMyCoachRepository) {
        self.backend = backend
    }

    func coach() async throws -> Coach? {
        let read = try await backend.coach()
        await answerHold.wait()
        return read
    }

    func save(_ draft: CoachDraft) async throws -> Coach { try await backend.save(draft) }

    func schedule(from day: CalendarDay, days: Int) async throws -> CoachSchedule {
        try await backend.schedule(from: day, days: days)
    }

    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async throws {
        try await backend.setHours(hours, on: day)
    }

    func resetHours(on day: CalendarDay) async throws { try await backend.resetHours(on: day) }

    func saveInvitation(_ text: String?) async throws { try await backend.saveInvitation(text) }

    func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        try await backend.requestPhotoUpload(request)
    }

    func addPhoto(_ payload: AddCoachPhotoPayload) async throws -> Coach { try await backend.addPhoto(payload) }
    func orderPhotos(_ ids: [String]) async throws -> Coach { try await backend.orderPhotos(ids) }
    func removePhoto(id: String) async throws -> Coach { try await backend.removePhoto(id: id) }
}

extension BookingWriting {
    /// An approval without a message, for the suites that are not about the invitation.
    func approve(_ booking: Booking) async -> Booking? {
        await approve(booking, message: nil)
    }
}

/// A `SessionMessaging` for someone who cannot be written to: no conversation is offered, opened or sent into.
@MainActor
final class NoChatMessaging: SessionMessaging {
    func offersChat(with person: SessionCounterpart) -> Bool { false }

    func conversation(with person: SessionCounterpart) async -> SportGroup? { nil }

    func offersChat(for booking: Booking, as role: BookingRole) -> Bool { false }

    func conversation(for booking: Booking, as role: BookingRole) async -> SportGroup? { nil }

    func send(_ text: String, about booking: Booking, as role: BookingRole) async -> MessageSendOutcome { .dropped }
}
