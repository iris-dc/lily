import Foundation
@testable import lily

/// Scriptable `CoachRepository`: every read answers what the test set, or throws `error`, and records its call.
/// While `holdsRequests`, the list read parks until released.
@MainActor
final class FakeCoachRepository: CoachRepository, HoldsRequests {
    var listed: [Coach] = []
    /// The coaches `coach(id:)` answers, by id; a miss is `.coachNotFound`.
    var coaches: [String: Coach] = [:]
    var slots = CoachSlots(timeZone: "Europe/Berlin", stepMinutes: 30, from: CoachTime.day("2026-12-07"), days: 7, slots: [])
    var reviewPages: [Page<CoachReview>] = []
    var error: AppError?
    /// Thrown by the list read alone when set (a `CancellationError`, for one), before `error` is consulted.
    var listError: (any Error)?
    /// Thrown by the reviews read alone when set, so a page can fail beside a coach that answers.
    var reviewsError: AppError?
    /// Thrown by the read of one coach alone when set: a coach that cannot be read beside starts that can.
    var coachError: AppError?
    /// Thrown by the slots read of an offer, by the offer's id: an offer the coach no longer has.
    var slotsErrors: [String: AppError] = [:]
    let hold = RequestHold()
    /// Parks the read of one coach while enabled, so a test can act while a page's read is out.
    let coachHold = RequestHold()
    private(set) var listRequests: [(position: Coordinate?, type: EventType?)] = []
    private(set) var fetchedIDs: [String] = []
    private(set) var slotRequests: [SlotRequest] = []
    private(set) var reviewCursors: [String?] = []

    struct SlotRequest: Equatable {
        let coachID: String
        let offerID: String
        let from: CalendarDay
        let days: Int
    }

    func coaches(near position: Coordinate?, type: EventType?) async throws -> [Coach] {
        listRequests.append((position, type))
        try await hold.waitOrThrow()
        if let listError { throw listError }
        if let error { throw error }
        return listed
    }

    func coach(id: String) async throws -> Coach {
        fetchedIDs.append(id)
        await coachHold.wait()
        if let failure = coachError ?? error { throw failure }
        guard let coach = coaches[id] else { throw AppError.coachNotFound }
        return coach
    }

    func slots(coachID: String, offerID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots {
        slotRequests.append(SlotRequest(coachID: coachID, offerID: offerID, from: day, days: days))
        if let refusal = slotsErrors[offerID] { throw refusal }
        if let error { throw error }
        return slots
    }

    func reviews(coachID: String, cursor: String?) async throws -> Page<CoachReview> {
        reviewCursors.append(cursor)
        if let reviewsError { throw reviewsError }
        if let error { throw error }
        return reviewPages.isEmpty ? Page(items: []) : reviewPages.removeFirst()
    }
}

/// Scriptable `MyCoachRepository`: holds the caller's coach and per-date hours the way the backend would, records
/// every call, and can lose a write's answer after storing it. While `holdsRequests`, a read parks until released.
@MainActor
final class FakeMyCoachRepository: MyCoachRepository, HoldsRequests {
    /// `nil` means the caller is no coach.
    var stored: Coach?
    var overrides: [CalendarDay: [HoursInterval]] = [:]
    /// Thrown by `coach()` when set.
    var loadError: (any Error)?
    /// Thrown by every write when set, before anything is stored.
    var writeError: (any Error)?
    /// Thrown by the next writes, one each, before `writeError` is consulted: a `.tryAgain` that a repeat gets past.
    var transientErrors: [AppError] = []
    /// Thrown once by a write after it stored its result, as a commit whose answer never arrived.
    var lostAnswerError: (any Error)?
    /// Thrown by `schedule(from:days:)` when set (a read-back that fails).
    var scheduleError: (any Error)?
    let hold = RequestHold()
    /// Holds a save between its sending and its answer.
    let saveHold = RequestHold()
    private(set) var loadCount = 0
    private(set) var savedDrafts: [CoachDraft] = []
    private(set) var scheduleRequests: [(from: CalendarDay, days: Int)] = []
    private(set) var hoursWrites: [(day: CalendarDay, hours: [HoursInterval]?)] = []
    /// The usual texts asked to be kept, in order; `nil` for a clearing.
    var savedInvitations: [String?] = []
    /// The photo routes: the tickets asked, the uploads added, the orders set and the photos removed.
    /// The ticket's answer when set; otherwise each ask gets a ticket numbered by its place (`upload-1`, ...).
    var photoTicket: Result<PhotoUploadTicket, any Error>?
    var photoTicketRequests: [PhotoUploadRequest] = []
    var addedPhotos: [AddCoachPhotoPayload] = []
    var photoOrders: [[String]] = []
    var removedPhotoIDs: [String] = []
    /// Thrown by the write that adds a photo alone, so a save before it still lands.
    var photoAddError: (any Error)?

    func coach() async throws -> Coach? {
        loadCount += 1
        try await hold.waitOrThrow()
        if let loadError { throw loadError }
        return stored
    }

    func save(_ draft: CoachDraft) async throws -> Coach {
        savedDrafts.append(draft)
        try await saveHold.waitOrThrow()
        try throwIfScripted()
        let previous = stored ?? .fixture(id: TestFixtures.user.id, displayName: TestFixtures.displayName)
        let saved = previous.saving(draft, at: draft.coordinate ?? AppConfig.Location.mockCenter)
        stored = saved
        try loseAnswerIfScripted()
        return saved
    }

    func schedule(from day: CalendarDay, days: Int) async throws -> CoachSchedule {
        scheduleRequests.append((day, days))
        if let scheduleError { throw scheduleError }
        let dates = (0..<days).map(day.adding(days:)).map { date in
            ScheduleDay(date: date, hours: overrides[date] ?? [], overridden: overrides[date] != nil)
        }
        return CoachSchedule(timeZone: stored?.timeZone ?? "Europe/Berlin",
                             stepMinutes: AppConfig.Coaches.slotStepMinutes,
                             days: dates,
                             bookings: [])
    }

    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async throws {
        hoursWrites.append((day, hours))
        try throwIfScripted()
        overrides[day] = hours
        try loseAnswerIfScripted()
    }

    func resetHours(on day: CalendarDay) async throws {
        hoursWrites.append((day, nil))
        try throwIfScripted()
        overrides[day] = nil
        try loseAnswerIfScripted()
    }

    func throwIfScripted() throws {
        if !transientErrors.isEmpty { throw transientErrors.removeFirst() }
        if let writeError { throw writeError }
    }

    func loseAnswerIfScripted() throws {
        guard let lost = lostAnswerError else { return }
        lostAnswerError = nil
        throw lost
    }
}

/// Scriptable `BookingRepository`: holds bookings by id, changes them the way the backend would, records every call,
/// and can lose a write's answer after storing it. While `holdsRequests`, the list read parks until released.
@MainActor
final class FakeBookingRepository: BookingRepository, HoldsRequests {
    /// Every booking the fake knows, by id; `bookings(as:)` answers the ones of `listed` in start order.
    var stored: [String: Booking] = [:]
    /// The ids each side's list answers; unset answers every stored booking.
    var listed: [String]?
    var listError: (any Error)?
    /// Thrown by `booking(id:)` when set (a lookup or read-back that fails).
    var lookupError: (any Error)?
    /// Thrown by every write when set, before anything is stored.
    var writeError: (any Error)?
    /// Thrown by the next writes, one each, before `writeError` is consulted.
    var transientErrors: [AppError] = []
    /// Thrown once by a write after it stored its result, as a commit whose answer never arrived.
    var lostAnswerError: (any Error)?
    /// Who cancels and who proposes: the side the caller is on in the tests' bookings.
    var cancellingSide = BookingRole.booker
    /// How many sessions each pack holds, by id: a request that names one of these answers a booking taken
    /// from it. A request that names any other pack is answered as one for a session by itself.
    var packSizes: [String: Int] = [:]
    let hold = RequestHold()
    /// Parks an approval while enabled, so a test can act while the write is out.
    let approvalHold = RequestHold()
    private(set) var requests: [BookingRequest] = []
    private(set) var listedRoles: [BookingRole] = []
    private(set) var lookedUpIDs: [String] = []
    private(set) var approvedIDs: [String] = []
    /// The message each approval carried, in order; `nil` for one without.
    private(set) var approvalMessages: [String?] = []
    private(set) var declinedIDs: [String] = []
    private(set) var cancelledIDs: [String] = []
    private(set) var reviews: [(bookingID: String, draft: ReviewDraft)] = []
    /// The writes about a new time and the notes, in order (`SessionChangeDoubles.swift`).
    var sessionChanges: [SessionChange] = []
    /// The proposal each accept and decline named, in order; `nil` for an answer that named none.
    var namedProposalIDs: [String?] = []
    /// What `moveSlots` answers, whatever booking and range are asked for: nothing until a test says.
    var movableSlots = CoachSlots(timeZone: "Europe/Berlin",
                                  stepMinutes: 30,
                                  from: CoachTime.day("2026-12-07"),
                                  days: 7,
                                  slots: [])
    /// Thrown by `moveSlots` when set.
    var moveSlotsError: AppError?
    /// Parks a `moveSlots` read while enabled, so a test can act while a page's read is out.
    let moveSlotsHold = RequestHold()
    var moveSlotRequests: [MoveSlotRequest] = []

    func request(_ request: BookingRequest) async throws -> Booking {
        requests.append(request)
        try throwIfScripted()
        // A request under an id whose booking has ended is answered that booking, as the backend answers a repeat.
        if let ended = stored[request.clientBookingId], ended.status == .declined || ended.status == .cancelled {
            return ended
        }
        let offer = CoachOffer.fixture(id: request.offerID, minutes: request.minutes, euros: request.price?.amount)
        let coach = Coach.fixture(id: request.coachID, offers: [offer])
        let asked = Booking.fixture(id: request.clientBookingId,
                                    coach: coach,
                                    startsAt: request.startsAt,
                                    note: request.trimmedNote)
        let pack = request.packID.flatMap { id in packSizes[id].map { (id: id, sessions: $0) } }
        let booking = pack.map { asked.takenFromPack(id: $0.id, sessions: $0.sessions) } ?? asked
        stored[booking.id] = booking
        try loseAnswerIfScripted()
        return booking
    }

    func bookings(as role: BookingRole) async throws -> [Booking] {
        listedRoles.append(role)
        try await hold.waitOrThrow()
        if let listError { throw listError }
        let answered = listed.map { $0.compactMap { stored[$0] } } ?? Array(stored.values)
        return answered.sorted { ($0.startsAt, $0.id) < ($1.startsAt, $1.id) }
    }

    func booking(id: String) async throws -> Booking {
        lookedUpIDs.append(id)
        if let lookupError { throw lookupError }
        guard let booking = stored[id] else { throw AppError.bookingNotFound }
        return booking
    }

    func approve(id: String, message: String?) async throws -> Booking {
        await approvalHold.wait()
        approvedIDs.append(id)
        approvalMessages.append(message)
        return try await change(id) { $0.approving(at: .now) }
    }

    func decline(id: String) async throws -> Booking {
        declinedIDs.append(id)
        return try await change(id) { $0.declining(at: .now) }
    }

    func cancel(id: String) async throws -> Booking {
        cancelledIDs.append(id)
        return try await change(id) { [cancellingSide] in $0.cancelling(by: cancellingSide) }
    }

    func review(bookingID: String, _ draft: ReviewDraft) async throws -> CoachReview {
        reviews.append((bookingID, draft))
        let reviewed = try await change(bookingID) { $0.markingReviewed() }
        return CoachReview.fixture(coachId: reviewed.coachId, stars: draft.stars, tags: draft.tags, text: draft.trimmedText)
    }

    func change(_ id: String, _ transition: (Booking) -> Booking) async throws -> Booking {
        try throwIfScripted()
        guard let booking = stored[id] else { throw AppError.bookingNotFound }
        let changed = transition(booking)
        stored[id] = changed
        try loseAnswerIfScripted()
        return changed
    }

    private func throwIfScripted() throws {
        if !transientErrors.isEmpty { throw transientErrors.removeFirst() }
        if let writeError { throw writeError }
    }

    private func loseAnswerIfScripted() throws {
        guard let lost = lostAnswerError else { return }
        lostAnswerError = nil
        throw lost
    }
}
