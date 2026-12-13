import Foundation
@testable import lily

extension OfferPack {
    /// Five sessions for €210, a little under five of the fixture offer's €45, unless a test says otherwise.
    static func fixture(sessions: Int = 5, euros: Decimal = 210) -> OfferPack {
        OfferPack(sessions: sessions, price: Price(amount: euros, currencyCode: "EUR"))
    }
}

extension SessionPack {
    /// A request for the fixture pack that waits with the fixture coach, asked by the test user.
    static func fixture(id: String = "9ac4e700-0000-4000-8000-000000000001",
                        coach: Coach = .fixture(),
                        bookerId: String = TestFixtures.user.id,
                        bookerName: String = TestFixtures.displayName,
                        pack: OfferPack = .fixture(),
                        createdAt: Date = Date(timeIntervalSince1970: 1_799_000_000)) -> SessionPack {
        SessionPack(id: id,
                    coach: coach,
                    bookerId: bookerId,
                    bookerName: bookerName,
                    offer: coach.offers[0],
                    pack: pack,
                    createdAt: createdAt)
    }

    /// The fixture once its coach approved it, with `used` of its sessions taken.
    static func active(id: String = "9ac4e700-0000-4000-8000-000000000002",
                       coach: Coach = .fixture(),
                       bookerId: String = TestFixtures.user.id,
                       used: Int = 0) -> SessionPack {
        let request = SessionPack.fixture(id: id, coach: coach, bookerId: bookerId)
        return request.approving(at: request.createdAt + .hour).counting(used: used)
    }
}

extension PackRequest {
    /// A request for the fixture pack of the fixture offer, which lists it.
    static func fixture(coachID: String = "coach-1",
                        pack: OfferPack = .fixture(),
                        clientPackId: String = "9ac4e700-0000-4000-8000-000000000001") -> PackRequest {
        PackRequest(coachID: coachID, offer: .fixture(packs: [pack]), pack: pack, clientPackId: clientPackId)
    }
}

/// Scriptable `PackRepository`: holds packs by id, changes them the way the backend would, records every call,
/// and can lose a write's answer after storing it. While `holdsRequests`, a list read parks until released.
@MainActor
final class FakePackRepository: PackRepository, HoldsRequests {
    /// Every pack the fake knows, by id; a side's list answers the ones `caller` holds on it, newest first.
    var stored: [String: SessionPack] = [:]
    /// Whose packs the lists answer.
    var caller = TestFixtures.user.id
    var listError: (any Error)?
    /// Thrown by `pack(coachID:id:)` when set (a lookup or read-back that fails).
    var lookupError: (any Error)?
    /// Thrown by every write when set, before anything is stored.
    var writeError: (any Error)?
    /// Thrown by the next writes, one each, before `writeError` is consulted.
    var transientErrors: [AppError] = []
    /// Thrown once by a write after it stored its result, as a commit whose answer never arrived.
    var lostAnswerError: (any Error)?
    /// Who closes: the side the caller is on in the test's pack.
    var closingSide = BookingRole.booker
    let hold = RequestHold()
    private(set) var requests: [PackRequest] = []
    private(set) var listedRoles: [BookingRole] = []
    /// Every read of one pack, as "coach/pack".
    private(set) var lookups: [String] = []
    /// Every answer, withdrawal and close, as "verb coach/pack", in order.
    private(set) var writes: [String] = []

    func request(_ request: PackRequest) async throws -> SessionPack {
        requests.append(request)
        try throwIfScripted()
        let coach = Coach.fixture(id: request.coachID, offers: [request.offer])
        let pack = SessionPack.fixture(id: request.clientPackId, coach: coach, bookerId: caller, pack: request.pack)
        stored[pack.id] = pack
        try loseAnswerIfScripted()
        return pack
    }

    func packs(as role: BookingRole) async throws -> [SessionPack] {
        listedRoles.append(role)
        try await hold.waitOrThrow()
        if let listError { throw listError }
        return stored.values
            .filter { $0.role(of: caller) == role }
            .sorted(by: SessionPack.listsBefore)
    }

    func pack(coachID: String, id: String) async throws -> SessionPack {
        lookups.append("\(coachID)/\(id)")
        if let lookupError { throw lookupError }
        guard let pack = stored[id], pack.coachId == coachID else { throw AppError.packNotFound }
        return pack
    }

    func approve(coachID: String, id: String) async throws -> SessionPack {
        try change("approve", coachID, id) { $0.approving(at: .now) }
    }

    func decline(coachID: String, id: String) async throws -> SessionPack {
        try change("decline", coachID, id) { $0.declining(at: .now) }
    }

    func cancel(coachID: String, id: String) async throws -> SessionPack {
        try change("cancel", coachID, id) { $0.cancelling(at: .now) }
    }

    /// A pack that is closed already is answered again as it stands, as the backend answers a repeat.
    func close(coachID: String, id: String) async throws -> SessionPack {
        try change("close", coachID, id) { [closingSide] in
            $0.status == .closed ? $0 : $0.closing(by: closingSide, at: .now)
        }
    }

    private func change(_ verb: String,
                        _ coachID: String,
                        _ id: String,
                        _ transition: (SessionPack) -> SessionPack) throws -> SessionPack {
        writes.append("\(verb) \(coachID)/\(id)")
        try throwIfScripted()
        guard let pack = stored[id], pack.coachId == coachID else { throw AppError.packNotFound }
        let changed = transition(pack)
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

/// The packs store and the pack writer over a fake boundary, wired as `PackDependencies` wires them.
@MainActor
struct PackHarness {
    let packs = FakePackRepository()
    let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    let changes = ChangeTracker()
    let logger = SpyLogger()
    let errorCenter: ErrorCenter
    let store: MyPacksStore
    let writer: PackWriter

    init() {
        errorCenter = ErrorCenter(logger: logger)
        store = MyPacksStore(repository: packs, identity: identity, changes: changes, errorCenter: errorCenter, logger: logger)
        writer = PackWriter(repository: packs,
                            store: store,
                            changes: changes,
                            identity: identity,
                            errorCenter: errorCenter,
                            logger: logger,
                            tryAgainDelay: .zero)
    }

    /// Stores packs as the backend holds them.
    func seed(_ packs: SessionPack...) {
        for pack in packs {
            self.packs.stored[pack.id] = pack
        }
    }

    /// A request someone else made of the test user as their coach.
    func received(_ id: String = "9ac4e700-0000-4000-8000-000000000031") -> SessionPack {
        SessionPack.fixture(id: id, coach: .fixture(id: TestFixtures.user.id), bookerId: "u-piotr", bookerName: "Piotr")
    }
}
