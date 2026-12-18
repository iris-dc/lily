import Foundation
import Testing
@testable import lily

/// A `PackRepository` over the fake whose request, close and withdrawal can each be parked between the backend's
/// commit and its answer.
@MainActor
final class HeldPackRepository: PackRepository {
    let fake: FakePackRepository
    /// Parks a request for a pack, which the fake has stored or refused by then, as the backend commits before
    /// it answers.
    let requestHold = RequestHold()
    /// Parks a close or a withdrawal, which the fake has stored or refused by then as well.
    let changeHold = RequestHold()
    /// The ids of the requests that were answered as repeats, in order.
    private(set) var replays: [String] = []
    /// Thrown by the next requests, one each, before the backend is reached: a sending that never arrived.
    var unsentErrors: [AppError] = []

    init(_ fake: FakePackRepository) {
        self.fake = fake
    }

    /// A request under an id the fake holds, for what that pack was asked as, is a repeat: the stored pack is
    /// answered again as it stands now, before anything else is judged, and nothing more is stored.
    func request(_ request: PackRequest) async throws -> SessionPack {
        if !unsentErrors.isEmpty { throw unsentErrors.removeFirst() }
        let answer: Result<SessionPack, any Error>
        if let stored = fake.stored[request.clientPackId], request.describes(stored) {
            replays.append(stored.id)
            answer = .success(stored)
        } else {
            do {
                answer = .success(try await fake.request(request))
            } catch {
                answer = .failure(error)
            }
        }
        await requestHold.wait()
        return try answer.get()
    }

    func packs(as role: BookingRole) async throws -> [SessionPack] {
        try await fake.packs(as: role)
    }

    func pack(coachID: String, id: String) async throws -> SessionPack {
        try await fake.pack(coachID: coachID, id: id)
    }

    func approve(coachID: String, id: String) async throws -> SessionPack {
        try await fake.approve(coachID: coachID, id: id)
    }

    func decline(coachID: String, id: String) async throws -> SessionPack {
        try await fake.decline(coachID: coachID, id: id)
    }

    func cancel(coachID: String, id: String) async throws -> SessionPack {
        try await changed { try await fake.cancel(coachID: coachID, id: id) }
    }

    func close(coachID: String, id: String) async throws -> SessionPack {
        try await changed { try await fake.close(coachID: coachID, id: id) }
    }

    private func changed(_ write: () async throws -> SessionPack) async throws -> SessionPack {
        let answer: Result<SessionPack, any Error>
        do {
            answer = .success(try await write())
        } catch {
            answer = .failure(error)
        }
        await changeHold.wait()
        return try answer.get()
    }
}

/// The pack screens of the person who books over fakes: the packs store and the pack writer real over a fake
/// boundary whose request can be parked and repeated, the ids of the requests still to settle over snapshots in
/// memory, a scripted coaches boundary and the session's cache for "Book a session", and one change counter,
/// caller, popup and log for all of them.
@MainActor
struct PlayerPackHarness {
    /// The fixture lesson, listing the fixture pack of five and a pack of ten.
    /// `nonisolated`: a default argument reads it off the main actor.
    nonisolated static let lesson = CoachOffer.fixture(packs: [.fixture(), .fixture(sessions: 10, euros: 400)])

    let packs = FakePackRepository()
    let held: HeldPackRepository
    let coaches = FakeCoachRepository()
    let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    let changes = ChangeTracker()
    let logger = SpyLogger()
    let navigation = AppNavigation()
    let errorCenter: ErrorCenter
    let store: MyPacksStore
    let writer: PackWriter
    let cache: InMemoryCoachCache
    /// What the device keeps for a caller across sheets and launches.
    let snapshots = InMemoryListSnapshotStore()
    /// Where "Get a pack" stands: the host the Coaches tab presents it from, over the two ways it leads a
    /// caller on, with the wait for the sent page to stand held until a test releases it.
    let sheet: PackRequestSheetHost
    let growth = HeldSleep()
    /// The frame an early Done gives the landing, held until a test lets it pass.
    let frames = HeldSleep()
    /// The requests the caller was led on with under the sheet, and with no sheet up.
    let ledOnUnderSheet = Recorded<SentRequest>()
    let ledOn = Recorded<SentRequest>()
    let coach = Coach.fixture(offers: [lesson])

    init() {
        held = HeldPackRepository(packs)
        errorCenter = ErrorCenter(logger: logger)
        store = MyPacksStore(repository: packs, identity: identity, changes: changes, errorCenter: errorCenter, logger: logger)
        writer = PackWriter(repository: held,
                            store: store,
                            changes: changes,
                            identity: identity,
                            errorCenter: errorCenter,
                            logger: logger,
                            tryAgainDelay: .zero)
        cache = InMemoryCoachCache(logger: logger)
        sheet = RequestSheetHost(logger: logger,
                                 sleep: { [growth] in try await growth.sleep(for: $0) },
                                 frame: { [frames] in try? await frames.sleep(for: .zero) },
                                 leadsOnUnderSheet: ledOnUnderSheet.record,
                                 leadsOn: ledOn.record)
        coaches.coaches = [coach.id: coach]
    }

    var presentedError: AppError? { errorCenter.current?.error }

    /// Stores packs as the backend holds them.
    func seed(_ seeded: SessionPack...) {
        for pack in seeded {
            packs.stored[pack.id] = pack
        }
    }

    /// The caller's approved pack of five lessons with the fixture coach, `used` of them taken.
    func activePack(id: String = "9ac4e700-0000-4000-8000-000000000002", used: Int = 3) -> SessionPack {
        SessionPack.active(id: id, coach: coach, used: used)
    }

    /// The caller's request for five lessons that waits for the fixture coach.
    func waitingPack(id: String = "9ac4e700-0000-4000-8000-000000000001") -> SessionPack {
        SessionPack.fixture(id: id, coach: coach)
    }

    /// The requests still to settle, as each sheet's factory makes them: nothing is held but what the device
    /// keeps.
    var requests: SnapshotPackRequestLedger {
        SnapshotPackRequestLedger(snapshots: snapshots, identity: identity, packs: store, logger: logger)
    }

    /// "Get a pack" as a tap on a pack's row makes it: a new sheet, for `pack` of `offer` of the fixture coach.
    func makeRequestViewModel(pack: OfferPack = .fixture(),
                              offer: CoachOffer = PlayerPackHarness.lesson) -> PackRequestViewModel {
        PackRequestViewModel(coach: coach,
                             offer: offer,
                             pack: pack,
                             requests: requests,
                             writer: writer,
                             packs: store,
                             logger: logger,
                             sheet: sheet)
    }

    /// "Get a pack" raised on the tab's sheet, as the tap on a pack's row leaves it.
    func makeRaisedRequest(pack: OfferPack = .fixture()) -> PackRequestViewModel {
        let viewModel = makeRequestViewModel(pack: pack)
        sheet.raise(viewModel)
        return viewModel
    }

    /// The sent page stands: the wait for it ends, and what it held back has run.
    func letTheSheetStandWhole() async {
        await settle { !growth.held.isEmpty }
        growth.release()
        await drain()
    }

    /// "My packs" with its ways out, or without them for a list that leads nowhere.
    func makeMyPacksViewModel(leadsOn: Bool = true) -> MyPacksViewModel {
        let places = ShellPlaceKeeper(identity: identity, navigation: navigation, logger: logger)
        let routes = MyPacksViewModel.Routes(coaches: coaches, cache: cache, places: places, navigation: navigation)
        return MyPacksViewModel(store: store,
                                writer: writer,
                                changes: changes,
                                errorCenter: errorCenter,
                                logger: logger,
                                routes: leadsOn ? routes : nil)
    }
}
