import Foundation
import Observation
@testable import lily

/// Find's list over a fake repository, with every collaborator a test may want to script or read.
@MainActor
struct CoachListHarness {
    /// Sunday 6 December 2026, 10:00 in Berlin: the moment the suites' clocks stand at.
    nonisolated static let now = Date(timeIntervalSince1970: 1_796_547_600)

    let repository = FakeCoachRepository()
    let identity: FakeIdentityProvider
    let location = FakeLocationService()
    let changes = ChangeTracker()
    let logger = SpyLogger()
    let snapshots = InMemoryListSnapshotStore()
    let filterStore = SpyCoachFilterStore()
    let errorCenter: ErrorCenter

    init(identity: FakeIdentityProvider? = nil) {
        self.identity = identity ?? FakeIdentityProvider(currentUserID: TestFixtures.user.id)
        errorCenter = ErrorCenter(logger: logger)
        location.result = AppConfig.Location.mockCenter
    }

    var presentedError: AppError? { errorCenter.current?.error }

    /// Built on demand, since it reads the filter and the snapshot the test may have seeded first.
    func makeViewModel(currencyCode: String = "EUR",
                       now: @escaping () -> Date = { CoachListHarness.now },
                       sleep: @escaping Sleep = systemSleep) -> CoachListViewModel {
        CoachListViewModel(repository: repository,
                           identity: identity,
                           locationService: location,
                           changes: changes,
                           errorCenter: errorCenter,
                           logger: logger,
                           currencyCode: { currencyCode },
                           now: now,
                           sleep: sleep,
                           filterStore: filterStore,
                           snapshots: snapshots)
    }
}

/// A `CoachFilterStore` in memory that counts its saves.
@MainActor
final class SpyCoachFilterStore: CoachFilterStore {
    var stored: CoachFilter?
    private(set) var saveCount = 0

    func load() -> CoachFilter? { stored }

    func save(_ filter: CoachFilter) {
        stored = filter
        saveCount += 1
    }

    func clear() {
        stored = nil
    }
}

/// A `ConversationStarting` that answers what the test set and records who was asked for.
@MainActor
final class FakeConversationStarter: ConversationStarting, HoldsRequests {
    var result: SportGroup? = .conversationFixture()
    let hold = RequestHold()
    private(set) var startedWith: [String] = []

    func start(with userID: String) async -> SportGroup? {
        startedWith.append(userID)
        await hold.wait()
        return result
    }
}

/// A `BookingsStore` that only counts its loads, for what merely triggers them (the shell's sync).
@MainActor
@Observable
final class SpyBookingsStore: BookingsStore {
    var bookings: [Booking] = []
    var listState: ListState { ListState(isInitialLoad: !hasLoaded, isEmpty: bookings.isEmpty, loadFailed: loadFailed) }
    var isLoading = false
    var loadFailed = false
    var hasLoaded = false
    private(set) var loadIfStaleCount = 0
    /// How many of those loads were asked for quietly.
    private(set) var quietLoadCount = 0
    private(set) var reloadCount = 0
    /// How many of the reloads were asked for quietly.
    private(set) var quietReloadCount = 0
    /// What a reload leaves behind, where a test says: an answer, or another failed read. Unset, it only counts.
    var reloadAnswers: Bool?
    /// How often a screen took the failure a quiet read kept, to tell it itself.
    private(set) var takenFailureCount = 0

    func booking(id: String) -> Booking? {
        bookings.first { $0.id == id }
    }

    func bookingToReview(coachID: String) -> Booking? {
        bookings.first { $0.coachId == coachID && $0.canReview }
    }

    func loadIfStale(quietly: Bool) async {
        loadIfStaleCount += 1
        if quietly { quietLoadCount += 1 }
        hasLoaded = true
    }

    func reload(quietly: Bool) async {
        reloadCount += 1
        if quietly { quietReloadCount += 1 }
        guard let reloadAnswers else { return }
        hasLoaded = hasLoaded || reloadAnswers
        loadFailed = !reloadAnswers
    }

    @discardableResult
    func takeUntoldFailure() -> (any Error)? {
        takenFailureCount += 1
        return nil
    }

    func apply(_ booking: Booking) {
        bookings.removeAll { $0.id == booking.id }
        bookings.append(booking)
    }

    /// Every copy is of the stay a test starts in, and nothing is read again.
    func copy(of bookingID: String) -> BookingCopy? {
        booking(id: bookingID).map { BookingCopy(booking: $0, stay: 0) }
    }

    func read(_ bookingID: String) async {}
}

/// A `CoachProfileStore` that only counts its loads; `coach` is what the test set.
@MainActor
@Observable
final class SpyCoachProfileStore: CoachProfileStore {
    var coach: Coach?
    var isCoach: Bool { coach != nil }
    var isLoading = false
    var loadFailed = false
    var hasLoaded = false
    private(set) var loadIfStaleCount = 0
    private(set) var reloadCount = 0
    /// How many of the loads and of the reloads were asked for quietly.
    private(set) var quietLoadCount = 0
    private(set) var quietReloadCount = 0
    private(set) var markStaleCount = 0
    /// What a reload answers, for a caller who turns out to be a coach only once asked again.
    var reloaded: Coach?
    /// Set, a read answers nothing.
    var readFails = false
    /// How often a screen took the failure a quiet read kept, to tell it itself.
    private(set) var takenFailureCount = 0
    /// Whether a save of the usual invitation lands; a failed one was reported by the real store.
    var savesInvitation = true
    /// The usual texts asked to be kept, in order; `nil` for a clearing.
    private(set) var savedInvitations: [String?] = []
    /// Called as a load is asked for, for a test that pins what stood at that moment.
    var onLoadIfStale: (() -> Void)?

    func loadIfStale(quietly: Bool) async {
        loadIfStaleCount += 1
        if quietly { quietLoadCount += 1 }
        onLoadIfStale?()
        settle()
    }

    func reload(quietly: Bool) async {
        reloadCount += 1
        if quietly { quietReloadCount += 1 }
        settle()
        if !readFails, let reloaded { coach = reloaded }
    }

    /// An answer is recorded as before; a read scripted to fail leaves the store as a failed read does.
    private func settle() {
        guard !readFails else {
            loadFailed = true
            return
        }
        hasLoaded = true
    }

    @discardableResult
    func takeUntoldFailure() -> (any Error)? {
        takenFailureCount += 1
        return nil
    }

    func markStale() {
        markStaleCount += 1
    }

    func create(_ draft: CoachDraft, after prepare: () async -> Bool) async -> CoachSaveOutcome {
        coach.map(CoachSaveOutcome.existing) ?? .notStored
    }

    func save(_ draft: CoachDraft) async -> CoachSaveOutcome { coach.map(CoachSaveOutcome.stored) ?? .notStored }

    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async -> Bool { true }

    func resetHours(on day: CalendarDay) async -> Bool { true }

    func saveInvitation(_ text: String?) async -> Bool {
        savedInvitations.append(text)
        if savesInvitation { coach = coach?.settingInvitationText(text) }
        return savesInvitation
    }
}

/// Records where a notice about a booking was asked to lead.
@MainActor
final class SpyBookingNoticeOpener: BookingNoticeOpening {
    struct Opened: Equatable {
        let role: BookingRole
        let bookingID: String
        let source: String
        /// A notice, unless a test says the opening was no news.
        var tellingTheLists = true
        /// The booking a row handed on for the page's first frame; `nil` for an opening by the id alone.
        var preview: Booking?
    }

    private(set) var opened: [Opened] = []

    func open(for role: BookingRole, bookingID: String, from source: String, tellingTheLists: Bool) async {
        opened.append(Opened(role: role, bookingID: bookingID, source: source, tellingTheLists: tellingTheLists))
    }

    func openRow(of booking: Booking, as role: BookingRole, from source: String) async {
        opened.append(Opened(role: role, bookingID: booking.id, source: source, tellingTheLists: false, preview: booking))
    }
}

/// Answers what a test says is presented over the shell.
@MainActor
final class FakePresentationProbe: PresentationProbing {
    var isPresenting = false
}
