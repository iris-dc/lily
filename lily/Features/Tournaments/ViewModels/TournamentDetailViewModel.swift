import Foundation
import Observation

/// Owns the tournament shown on the detail screen: fetched by id; a card or a tile hands its copy over and the screen
/// draws it until the fetch answers (a chat's info button or a room row know the id and the name alone). A loaded
/// detail is kept on a failed reload, and changed through the entry actions in the `+Entries` file and the start and the
/// results in the `+Matches` file. Who sees the menu, its items, the entries segment and the organiser's profile is
/// `TournamentPermissions`, decided from the tournament on screen (loaded, else the opener's copy) and the caller.
@Observable
final class TournamentDetailViewModel {
    enum State: Equatable {
        case loading
        /// The opener's copy, drawn while the detail loads; its entries and matches are not known yet.
        case previewing(Tournament)
        case loaded(TournamentDetail)
        /// Gone, or private and the caller may not see it: "This tournament is no longer available".
        case notFound
        /// Something else went wrong before anything loaded; the popup said what, the screen offers to try again.
        case failed
    }

    let destination: TournamentDestination
    /// Set by the extension files too (`show(_:)`), so the setter is the module's.
    var state: State
    /// A load that failed while the opener's copy is on screen: the copy stays, the segment slot offers Try again.
    private(set) var previewLoadFailed = false
    private(set) var isBusy = false
    /// The tournament was there and is gone now (an operator deleted it): the screen dismisses, as a gone group's does.
    private(set) var isGone = false

    /// Shared with the `+Actions`, `+Entries` and `+Matches` files, hence not `private`.
    let repository: any TournamentRepository
    /// Entering and leaving move the caller's room, so the entry writes reload Mine and a gone tournament drops it.
    let myGroups: MyGroupsStore
    let identity: any IdentityProvider
    let logger: any Logging
    let now: () -> Date
    /// The stay of the app a read is stamped with (`AppStays`).
    let stay: () -> Int
    let pushOptIn: any PushOptIn
    private let errorCenter: ErrorCenter
    /// The detail last shown for this tournament, or fetched ahead for it: the first frame's hint, kept current here.
    private let cache: any TournamentDetailCache
    private let onChange: @MainActor (Tournament) -> Void
    /// Read by the `+Actions` file: the chat opener fetches the room, and its chat is pushed in place.
    let roomOpener: RoomChatOpener
    /// Told when the caller leaves the chat of a started tournament, so the room goes everywhere on this device.
    let rooms: any RoomEnding
    /// What the `+Room` file knows of that chat beyond what Mine holds.
    var room = TournamentRoomState()
    private let recorder: any InteractionRecorder
    private let gate: WriteGate
    /// `openChat`'s gate: the unanswerable room is its one expected refusal, warning-logged; `isTournamentRefusal` is untouched.
    private let chatGate: WriteGate
    /// Tournament changes made anywhere; the screen reloads when it moved past the version it last agreed with.
    let changes: ChangeTracker
    /// What the detail on screen was last read or asked for; the `+Freshness` file decides by it when to read again.
    var acknowledged: ReadStamp?
    /// Written by the `+Actions` file: the first-frame log line goes out once per opened screen.
    @ObservationIgnored var hasAnnouncedOpening = false
    /// The backend answered this screen with the detail at least once: a later 404 then means it was deleted
    /// meanwhile. A cached first frame alone does not count: its 404 is a stale opener's, shown as the empty state.
    private var hasFreshAnswer = false
    private var hasRecordedView = false
    /// Bumped by every load and every accepted answer, so an older load's answer is dropped, its failure too: a
    /// pull-to-refresh runs outside the keyed task and `perform` does not wait for it, so a Confirm or Join answering
    /// while a slow refresh is out would otherwise be overwritten by the older page.
    private var loadGeneration = 0
    /// The match the destination named, once the first loaded detail holds it; the view presents it and consumes it.
    private(set) var linkedMatchToShow: String?
    private var hasDecidedLinkedMatch = false
    /// The room whose chat the view pushes over the detail; SwiftUI clears it when the reader comes back.
    var openedRoom: SportGroup?

    init(destination: TournamentDestination,
         repository: any TournamentRepository,
         roomOpener: RoomChatOpener,
         rooms: any RoomEnding,
         myGroups: MyGroupsStore,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         recorder: any InteractionRecorder,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         now: @escaping () -> Date = { .now },
         stay: @escaping () -> Int = { 0 },
         pushOptIn: any PushOptIn = NoPushOptIn(),
         cache: any TournamentDetailCache = NoOpTournamentDetailCache(),
         onChange: @escaping @MainActor (Tournament) -> Void) {
        self.destination = destination
        self.stay = stay
        self.cache = cache
        state = Self.initialState(for: destination, cached: cache.detail(id: destination.id))
        self.repository = repository
        self.roomOpener = roomOpener
        self.rooms = rooms
        self.myGroups = myGroups
        self.identity = identity
        self.changes = changes
        self.errorCenter = errorCenter
        self.recorder = recorder
        self.logger = logger
        gate = WriteGate(category: .tournaments,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) },
                         isExpected: { $0.isTournamentRefusal })
        chatGate = WriteGate(category: .tournaments,
                             logger: logger,
                             tryAgainDelay: tryAgainDelay,
                             report: { errorCenter.report($0) },
                             isExpected: { $0 == .tournamentChatUnavailable })
        self.now = now
        self.pushOptIn = pushOptIn
        self.onChange = onChange
    }

    var detail: TournamentDetail? {
        if case .loaded(let detail) = state { return detail }
        return nil
    }
    /// The opener's copy while the detail is still loading.
    var preview: Tournament? {
        if case .previewing(let tournament) = state { return tournament }
        return nil
    }
    /// The loaded tournament, else the opener's copy, so the header, the facts and the control never wait for the fetch.
    var tournament: Tournament? { detail?.tournament ?? preview }
    /// What the screen draws: the loaded detail, else the opener's copy with nothing under it yet; `nil` while nothing
    /// is known. One value for both, so the screen keeps its scroll view across the switch.
    var shownDetail: TournamentDetail? { detail ?? preview.map { TournamentDetail(tournament: $0) } }
    var isPreviewing: Bool { preview != nil }
    /// The name shows until the detail answers.
    var name: String { tournament?.name ?? destination.name }

    /// Fetches the detail. With `reportingFailures` a failure reaches the popup and sets `.failed` only while nothing
    /// was loaded yet, so coming back from a pushed profile never blanks the screen. The refetch after an entry write
    /// passes `false`: the fresh detail goes on to the lists through `accept`, and a failure records a change for the
    /// view's task to reload on, because the write landed and the stale control must not stay. A 404 marks the
    /// tournament gone either way; an answer older than a write accepted meanwhile, or asked for by an account
    /// that is no longer the caller's, is dropped, its failure too. A player of a started tournament is read their
    /// place in its chat with it (`readRoom`), its organiser the removals they may take back (`readRoomRemovals`).
    /// `askedByReader` is the pull and Try again, the reader's own ask, which the room's read is told of.
    /// Answers whether the load settled: `false` only for a cancellation while this was still the current load.
    /// The detail it shows is stamped with what it was asked for, so a pull counts as a read like any other.
    @discardableResult
    func load(reportingFailures: Bool = true, askedByReader: Bool = false) async -> Bool {
        if detail == nil { state = Self.initialState(for: destination, cached: cache.detail(id: destination.id)) }
        previewLoadFailed = false
        loadGeneration += 1
        let (generation, asked, caller) = (loadGeneration, occasion, identity.currentUserID)
        var isCurrent: Bool { generation == loadGeneration && caller == identity.currentUserID }
        do {
            let fresh = try await repository.tournament(id: destination.id)
            guard isCurrent else { return true }
            if reportingFailures { show(fresh, askedAt: asked) } else { accept(fresh) }
            decideLinkedMatch(in: fresh)
            recordViewed(fresh.tournament)
            await readRoom(askedByReader: askedByReader)
            await readRoomRemovals()
        } catch AppError.tournamentNotFound {
            guard isCurrent else { return true }
            logger.info(.tournaments, "Tournament \(destination.id) is not available to the caller")
            markGone()
        } catch {
            guard isCurrent else { return true }
            guard !AppError.isCancellation(error) else { return false }
            if reportingFailures { reportLoadFailure(error) } else { noteRefreshFailure(error) }
        }
        return true
    }

    /// The opener's copy stays on screen with a Try again under it; the failed state is for a screen with nothing to show.
    private func reportLoadFailure(_ error: any Error) {
        logger.error(.tournaments, "Loading tournament \(destination.id) failed: \(error)")
        if preview != nil {
            previewLoadFailed = true
        } else if detail == nil {
            state = .failed
        }
        errorCenter.report(error)
    }

    /// The detail the cache holds, so the whole screen draws at once; else the opener's copy when it handed one over,
    /// else the name alone. A cached detail older than the opener's copy loses to it: the list knows better.
    private static func initialState(for destination: TournamentDestination, cached: TournamentDetail?) -> State {
        if let cached, cached.tournament.lastChangedAt >= (destination.preview?.lastChangedAt ?? .distantPast) {
            return .loaded(cached)
        }
        return destination.preview.map(State.previewing) ?? .loading
    }

    /// A fresh detail goes on screen and into the cache; a guest's rosterless read is nobody's first frame, so it is
    /// not kept.
    private func show(_ detail: TournamentDetail, askedAt asked: ReadStamp) {
        state = .loaded(detail)
        acknowledged = asked
        hasFreshAnswer = true
        if identity.currentUserID != nil { cache.store(detail) }
    }

    /// The popup stays with the write that did land. The change is recorded without being acknowledged, so the view's
    /// keyed task runs `loadIfNeeded` again and asks, and the lists behind reload too.
    private func noteRefreshFailure(_ error: any Error) {
        logger.warning(.tournaments, "Could not refresh tournament \(destination.id) after a write: \(error)")
        changes.recordChange()
    }

    /// Takes the detail as the edit sheet or an action answered it: shown here and handed on to the lists behind, whose
    /// change the tracker records; that version is this screen's own and needs no reload.
    func accept(_ detail: TournamentDetail) {
        loadGeneration += 1
        show(detail, askedAt: occasion)
        onChange(detail.tournament)
        acknowledgeNow()
    }

    /// A 404 shows the empty state when the backend never answered this screen (a stale row named the tournament, a
    /// cached first frame or not). After a fresh detail it means the tournament was deleted meanwhile: the screen dismisses, its room leaves Mine and the lists behind
    /// are told to reload; that version is this screen's own. A write's read-back reaches it too (`detailReadBack`).
    func markGone() {
        loadGeneration += 1
        let wasLoaded = hasFreshAnswer
        state = .notFound
        cache.remove(id: destination.id)
        guard wasLoaded else { return }
        isGone = true
        myGroups.remove(id: destination.id)
        changes.recordChange()
        acknowledgeNow()
    }

    /// The first successful load decides, whether it came from the keyed task, Try again or a pull; a reload or an own
    /// `accept` never raises the match again.
    private func decideLinkedMatch(in detail: TournamentDetail) {
        guard !hasDecidedLinkedMatch else { return }
        hasDecidedLinkedMatch = true
        if let id = destination.matchID, detail.match(id: id) != nil { linkedMatchToShow = id }
    }

    /// The view took the linked match to its sheet.
    func consumeLinkedMatch() {
        linkedMatchToShow = nil
    }

    /// One view per screen instance, however often the view's task restarts.
    private func recordViewed(_ tournament: Tournament) {
        guard !hasRecordedView else { return }
        hasRecordedView = true
        recorder.record(.tournamentViewed(tournament, at: now()))
    }

    /// One action at a time; the gate repeats a `TRY_AGAIN` once, keeps a dismissed screen quiet, logs a refusal at
    /// warning (an expected product state: the detail was stale) and sends every failure to the shared popup.
    /// Answers whether the work went through, so a sheet can
    /// close on success. Shared with the `+Actions`, `+Entries` and `+Matches` files.
    @discardableResult
    func perform(_ action: String, _ work: () async throws -> Void) async -> Bool {
        await perform(action, settling: { _ in false }, work)
    }

    /// `settling` reads a lost answer back (`LostAnswer`); `true` means the write landed and nothing is reported.
    @discardableResult
    func perform(_ action: String, settling: (any Error) async -> Bool, _ work: () async throws -> Void) async -> Bool {
        guard !isBusy, identity.currentUserID != nil else { return false }
        isBusy = true
        defer { isBusy = false }
        return await gate.run("\(action) for tournament \(destination.id)", settling: settling, work)
    }

    /// `openChat`'s `perform`: the same single-flight, through the gate whose expected refusal is the room the
    /// backend cannot answer yet, so the pre-backfill 404 logs at warning, not error.
    func performChat(_ action: String, _ work: () async throws -> Void) async {
        guard !isBusy, identity.currentUserID != nil else { return }
        isBusy = true
        defer { isBusy = false }
        await chatGate.run("\(action) for tournament \(destination.id)", work)
    }
}
