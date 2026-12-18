import Foundation
import Observation

/// `PacksStore` over the packs boundary: one list and one loader per side (`GET /api/me/packs?role=booker|coach`),
/// each through `StoreLoader` (the lists' staleness rules, one request at a time, judged against the coach-changes
/// version, so a session booked from a pack or cancelled anywhere makes both sides stale). Takes a write's answer
/// in place, moves a pack's count with a write on one of its sessions, and is cleared on sign-out. Nothing is
/// kept on the device, as the bookings are not.
@Observable
final class MyPacksStore: PacksStore, SessionObserver {
    /// The sides a pack has, each with the noun its loader's log lines use.
    private static let sides: [(role: BookingRole, noun: String)] = [(.booker, "packs asked for"), (.coach, "packs to coach")]

    private var packsBySide: [BookingRole: [SessionPack]] = [:]
    /// The list answers each side has taken in, sign-outs notwithstanding: a count only ever compared.
    @ObservationIgnored private var answersBySide: [BookingRole: Int] = [:]
    private let loaders: [BookingRole: StoreLoader]

    private let repository: any PackRepository
    private let identity: any IdentityProvider
    private let changes: ChangeTracker
    private let logger: any Logging
    private let now: () -> Date

    init(repository: any PackRepository,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.identity = identity
        self.changes = changes
        self.logger = logger
        self.now = now
        loaders = Dictionary(uniqueKeysWithValues: Self.sides.map { side in
            (side.role, StoreLoader(noun: side.noun,
                                    category: .coaches,
                                    identity: identity,
                                    errorCenter: errorCenter,
                                    logger: logger,
                                    now: now,
                                    version: { changes.version }))
        })
    }

    func packs(as role: BookingRole) -> [SessionPack] {
        packsBySide[role] ?? []
    }

    func listState(as role: BookingRole) -> ListState {
        ListState(isInitialLoad: !hasLoaded(as: role) && !loadFailed(as: role),
                  isEmpty: packs(as: role).isEmpty,
                  loadFailed: loadFailed(as: role))
    }

    func isLoading(as role: BookingRole) -> Bool { loaders[role]?.isLoading ?? false }
    func loadFailed(as role: BookingRole) -> Bool { loaders[role]?.loadFailed ?? false }
    func hasLoaded(as role: BookingRole) -> Bool { loaders[role]?.hasLoaded ?? false }

    func listAnswers(as role: BookingRole) -> Int { answersBySide[role] ?? 0 }

    func pack(id: String) -> SessionPack? {
        for side in packsBySide.values {
            if let held = side.first(where: { $0.id == id }) { return held }
        }
        return nil
    }

    func bookablePack(coachID: String, offerID: String) -> SessionPack? {
        packs(as: .booker)
            .filter { $0.canBook && $0.coachId == coachID && $0.offer.id == offerID }
            .min { SessionPack.listsBefore($1, $0) }
    }

    func loadIfStale(as role: BookingRole, quietly: Bool) async {
        guard let loader = signedInLoader(for: role) else { return }
        await loader.loadIfStale(quietly: quietly,
                                 fetch: { [self] in try await fetch(as: role) },
                                 apply: { [self] in place($0, as: role) })
    }

    func reload(as role: BookingRole, quietly: Bool) async {
        guard let loader = signedInLoader(for: role) else { return }
        await loader.reload(quietly: quietly,
                            fetch: { [self] in try await fetch(as: role) },
                            apply: { [self] in place($0, as: role) })
    }

    func apply(_ pack: SessionPack) {
        guard let role = pack.role(of: identity.currentUserID), let loader = loaders[role] else {
            logger.debug(.cache, "Pack \(pack.id) is not the caller's own; left out of their packs")
            return
        }
        var next = packs(as: role)
        next.removeAll { $0.id == pack.id }
        next.insert(pack, at: next.firstIndex { SessionPack.listsBefore(pack, $0) } ?? next.endIndex)
        packsBySide[role] = next
        // Recorded so the lists and pages behind reload; this side already shows it and does not, unless a
        // change it has not read yet was recorded before this one.
        let previous = changes.version
        changes.recordChange()
        loader.acknowledge(version: changes.version, after: previous)
        logger.debug(.cache, "Pack \(pack.id) placed in the caller's packs; sibling screens invalidated")
    }

    /// The pack's count follows the booking: one more when the session now holds its place and did not before,
    /// one fewer the other way round, as the backend counts a pack's sessions. A read off the backend's index
    /// just after the write could still miss it, so the side is acknowledged for the write's own change instead
    /// of being read for it; a change it had not read before is still owed a read. A side that took in a list
    /// since the write was sent may hold the session already, or not yet: nothing is counted, and it owes a
    /// read. A pack the side does not hold is left to the next read.
    func countSession(_ booking: Booking, was before: Booking?, sentAfter answers: Int, recordedAfter previous: Int) {
        guard let role = booking.role(of: identity.currentUserID), let loader = loaders[role],
              let index = packs(as: role).firstIndex(where: { $0.holds(booking) && $0.coachId == booking.coachId }) else {
            return
        }
        let pack = packs(as: role)[index]
        guard listAnswers(as: role) == answers else {
            logger.debug(.cache, "Pack \(pack.id) was read while booking \(booking.id) was written; left to the next read")
            return
        }
        let moment = now()
        let counted = before.map { $0.packId == booking.packId && $0.holdsTime(now: moment) } ?? false
        if booking.holdsTime(now: moment) != counted {
            packsBySide[role]?[index] = pack.counting(used: pack.used + (counted ? -1 : 1))
            logger.debug(.cache, "Pack \(pack.id) counts one session \(counted ? "fewer" : "more") with booking \(booking.id)")
        }
        loader.acknowledge(version: changes.version, after: previous)
    }

    func sessionDidEnd() {
        clear()
        logger.debug(.cache, "Packs cleared on sign-out")
    }

    /// The loader of a side for a signed-in caller. A guest has no packs, so both sides are cleared and nothing
    /// is asked; a side this build cannot name has no loader.
    private func signedInLoader(for role: BookingRole) -> StoreLoader? {
        guard identity.currentUserID != nil else {
            clear()
            return nil
        }
        return loaders[role]
    }

    /// Someone who is no coach has no packs on that side: an answer, not a failure to report.
    private func fetch(as role: BookingRole) async throws -> [SessionPack] {
        do {
            return try await repository.packs(as: role)
        } catch AppError.coachNotFound where role == .coach {
            logger.debug(.coaches, "The caller is no coach: no packs on the coach's side")
            return []
        }
    }

    private func place(_ loaded: [SessionPack], as role: BookingRole) {
        packsBySide[role] = loaded
        answersBySide[role, default: 0] += 1
        logger.info(.coaches, "Loaded \(loaded.count) packs as the \(role.wireName)")
    }

    private func clear() {
        packsBySide = [:]
        loaders.values.forEach { $0.reset() }
    }
}
