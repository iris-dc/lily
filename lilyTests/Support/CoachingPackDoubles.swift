import Foundation
@testable import lily

/// The Coaching pane's packs over the packs store and the pack writer on a fake boundary, wired as the
/// composition root wires them, with the test user as the coach every seeded pack was asked of.
@MainActor
struct CoachingPacksHarness {
    /// The caller's own coach: the fixture offer, a sixty-minute private lesson for €45.
    static let own = Coach.fixture(id: TestFixtures.user.id)
    /// When the newest seeded request was made; each further one is an hour older.
    static let asked = Date(timeIntervalSince1970: 1_799_000_000)

    let packs = PackHarness()

    var repository: FakePackRepository { packs.packs }
    var store: MyPacksStore { packs.store }
    var logger: SpyLogger { packs.logger }
    var presentedError: AppError? { packs.errorCenter.current?.error }
    /// How often the popup was raised: every report leaves one line.
    var reports: Int { packs.logger.count(in: .ui, at: .info, mentioning: "Presenting error") }

    /// The pane's packs over the real pack writer, or over `writer` when a test scripts the writes itself.
    func makeViewModel(writer: (any PackWriting)? = nil) -> CoachingPacksViewModel {
        CoachingPacksViewModel(store: packs.store, writer: writer ?? packs.writer, logger: packs.logger)
    }

    /// Stores a pack of five lessons someone asked the caller's coach for, `hoursAgo` before the newest: a
    /// request that waits, or, with `used` given, a pack approved an hour later with that many sessions taken.
    @discardableResult
    func seed(_ id: String, from name: String, hoursAgo: Double = 0, used: Int? = nil) -> SessionPack {
        let request = SessionPack.fixture(id: id,
                                          coach: Self.own,
                                          bookerId: "u-\(name.lowercased())",
                                          bookerName: name,
                                          createdAt: Self.asked - hoursAgo * .hour)
        let pack = used.map { request.approving(at: request.createdAt + .hour).counting(used: $0) } ?? request
        packs.packs.stored[id] = pack
        return pack
    }
}

/// A `PackWriting` that parks an approval and a close until released and then answers the pack approved, or
/// closed by the coach, so a test can act while the write is out; every other write answers nothing and is
/// counted.
@MainActor
final class ParkedPackWriter: PackWriting, HoldsRequests {
    let hold = RequestHold()
    private(set) var approvedIDs: [String] = []
    private(set) var closedIDs: [String] = []
    private(set) var otherWrites = 0

    func approve(_ pack: SessionPack) async -> SessionPack? {
        approvedIDs.append(pack.id)
        await hold.wait()
        return pack.approving(at: pack.createdAt)
    }

    func request(_ request: PackRequest) async -> SessionPack? {
        otherWrites += 1
        return nil
    }

    func decline(_ pack: SessionPack) async -> SessionPack? {
        otherWrites += 1
        return nil
    }

    func cancel(_ pack: SessionPack) async -> SessionPack? {
        otherWrites += 1
        return nil
    }

    func close(_ pack: SessionPack) async -> SessionPack? {
        closedIDs.append(pack.id)
        await hold.wait()
        return pack.closing(by: .coach, at: pack.createdAt)
    }
}
