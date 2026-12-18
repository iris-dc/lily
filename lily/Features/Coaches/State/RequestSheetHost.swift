import Foundation
import Observation

/// The sheet of a request, presented once for the Coaches tab from above its stack (`CoachesTab`), so nothing
/// done to the stack under it takes it down: one host for a session's request, one for "Get a pack". The page
/// a request is made on raises the sheet; a form closed unsent (Cancel, a swipe, a screen shown under it) is
/// told to what it stood for. Once the request went through the sheet says so and is this model's alone.
/// The caller is then led on under it, to where the request now waits, as soon as the sheet stands whole
/// saying so (`DesignTokens.Duration.requestSheetGrowth` after the answer): that replaces the stack the
/// request was made on, out of sight, and Done or a swipe down are from then on nothing but the sheet's
/// leaving, which uncovers the request in place. Done tapped sooner leads on first and takes the sheet down a
/// frame later: a stack replaced in the update that clears a sheet's item is drawn by the sheet's closing. For
/// the same reason a sent page the system took down before the caller was led on (a swipe before the sheet
/// stood whole) leads on once the sheet has gone, one turn after the view's word. On a regular width the form
/// sheet does not cover the page under it, which then changes beside the sheet, dimmed: the same order holds
/// there, so the sheet leaves over the request on every width.
/// A sheet that yields to a screen shown under it (`yield()`) leads nowhere, whatever it holds: the caller
/// goes where that screen is. A request still out then is answered into the lists alone, a refusal told as
/// ever, and what a request that went through was made on is told so (`ledNowhere()`), to stand again. A
/// request that went through with its sheet down for any other reason leads on at once. A sheet raised
/// meanwhile for another request changes none of that, and neither does one that yields in its turn: each
/// request that is out is remembered by itself, until it is answered or comes to nothing (`forget(yielded:)`).
/// The sheet goes with the session, and an answer that comes after it moves nobody.
@Observable
final class RequestSheetHost<Standing: RequestSheetStanding>: SessionObserver {
    /// What the sheet is up for: the tab presents the sheet while this is set, and tells `dismissed()` when
    /// the system took the sheet down.
    private(set) var presented: Standing?
    /// What the sheet says once its request went through. Kept when the sheet goes down, until the next request
    /// is asked for: the system may say a sheet has gone while its last strip is still on the screen, and a
    /// sheet that leaves says to the end what it said.
    private(set) var sent: Standing.Sent?
    /// Whether the caller was led on with the request the sheet says was sent.
    @ObservationIgnored private var hasLedOn = false
    /// The request whose caller is led on once the sheet has gone: as the log names it, and as the landing
    /// shows it.
    @ObservationIgnored private var owed: (name: String, request: SentRequest)?
    /// What stood on the sheets that yielded with their requests still to answer, by id. A form that yields
    /// with nothing out is owed no answer, and is not kept.
    @ObservationIgnored private var yielded: [Standing.ID: Standing] = [:]
    /// The session the sheet was last raised in has ended.
    @ObservationIgnored private var isOver = false
    /// The wait for the sheet to stand whole.
    @ObservationIgnored private var growth: Task<Void, Never>?
    /// The frame an early Done gives the landing before the sheet goes.
    @ObservationIgnored private var leaving: Task<Void, Never>?

    private let logger: any Logging
    private let sleep: Sleep
    private let frame: @MainActor () async -> Void
    private let leadsOnUnderSheet: @MainActor (SentRequest) -> Void
    private let leadsOn: @MainActor (SentRequest) -> Void

    /// `leadsOnUnderSheet` takes the caller to where their request waits with this sheet left standing;
    /// `leadsOn` does so with no sheet of this model's up. `frame` is the next frame the screen draws.
    init(logger: any Logging,
         sleep: @escaping Sleep = systemSleep,
         frame: @escaping @MainActor () async -> Void = nextFrame,
         leadsOnUnderSheet: @escaping @MainActor (SentRequest) -> Void,
         leadsOn: @escaping @MainActor (SentRequest) -> Void) {
        self.logger = logger
        self.sleep = sleep
        self.frame = frame
        self.leadsOnUnderSheet = leadsOnUnderSheet
        self.leadsOn = leadsOn
    }

    /// Something written on the sent page is on its way: the sheet stays until it is answered.
    var isHeld: Bool {
        guard let presented, let sent else { return false }
        return presented.holdsSheet(saying: sent)
    }

    /// Raises the sheet for `standing` and answers whether it did: one sheet stands at a time.
    @discardableResult
    func raise(_ standing: Standing) -> Bool {
        if let presented {
            logger.warning(.coaches, "No sheet raised for \(standing.logName): that of \(presented.logName) stands")
            return false
        }
        sent = nil
        hasLedOn = false
        owed = nil
        // Another request's sheet that yielded with its request out is still owed that request's answer.
        yielded[standing.id] = nil
        isOver = false
        presented = standing
        return true
    }

    /// The page takes down the sheet it raised: what the sheet is up for can no longer be asked for. A sheet
    /// that already says the request was sent stays.
    func takeDown(unsent id: Standing.ID) {
        guard sent == nil, presented?.id == id else { return }
        presented = nil
    }

    /// The request of `standing` went through: its sheet says so with `sent`, and the caller is led on under
    /// it once it stands whole. With that sheet down, see `leadOn(sheetDownFor:named:showing:)`.
    func say(_ sent: Standing.Sent, of standing: Standing) {
        guard presented?.id == standing.id else {
            return leadOn(sheetDownFor: standing.id, named: standing.logName, showing: standing.sentRequest(of: sent))
        }
        self.sent = sent
        growth = Task { [weak self, sleep] in
            guard (try? await sleep(.seconds(DesignTokens.Duration.requestSheetGrowth))) != nil else { return }
            self?.leadOnUnderSheet()
        }
    }

    /// A request went through whose sheet was down by then. The caller is led on at once, to where `request`
    /// waits, unless they went elsewhere themselves: a sheet that yielded to a screen they asked for leads
    /// nowhere and tells what the request was made on, and so does a session that has ended, which has
    /// nobody to lead.
    func leadOn(sheetDownFor id: Standing.ID, named name: String, showing request: SentRequest) {
        if isOver {
            logger.info(.coaches, "The session had ended when \(name) went through; leading nowhere")
        } else if let standing = yielded.removeValue(forKey: id) {
            logger.info(.coaches, "The sheet of \(name) had yielded to another screen when it went through; leading nowhere")
            standing.ledNowhere()
        } else {
            logger.info(.coaches, "The sheet of \(name) was down when it went through; leading on")
            leadsOn(request)
        }
    }

    /// Done on "Request sent", and a drag that ends that page: the sheet closes over where the caller was led
    /// on to. Before that, the caller is led on first and the sheet goes a frame later, once the landing is
    /// drawn. A tap while the page is held is dropped, so the outcome of what was written there is told on
    /// the sheet it was written on.
    func finish() {
        guard sent != nil, presented != nil, !isHeld, leaving == nil else { return }
        guard !hasLedOn else { return close(yielding: false) }
        leadOnUnderSheet()
        leaving = Task { [weak self, frame] in
            await frame()
            guard let self, !Task.isCancelled else { return }
            self.leaving = nil
            self.close(yielding: false)
        }
    }

    /// The system took the sheet down: Cancel, a swipe, or a drag that ended "Request sent".
    func dismissed() {
        close(yielding: false)
    }

    /// A screen is being shown under or beside the sheet (a notification's page, an invite link's sheet): it
    /// goes down as the shell's sheets do, and leads nowhere.
    func yield() {
        guard let presented else { return }
        logger.info(.coaches, "The sheet of \(presented.logName) lowered for a screen shown under it")
        close(yielding: true)
    }

    /// The request under `id` came to nothing (refused, or never sent): a sheet that yielded while it was
    /// out waits for no answer of it, and lets go of what stood on it.
    func forget(yielded id: Standing.ID) {
        yielded[id] = nil
    }

    /// The view's word that the sheet has gone from the screen: a caller who waits to be led on is, when this
    /// call has returned, not within it.
    func sheetGone() {
        guard presented == nil, let owed else { return }
        self.owed = nil
        logger.info(.coaches, "The sheet of \(owed.name) has gone; leading on")
        Task { [leadsOn] in leadsOn(owed.request) }
    }

    func sessionDidEnd() {
        growth?.cancel()
        growth = nil
        leaving?.cancel()
        leaving = nil
        presented = nil
        sent = nil
        owed = nil
        yielded = [:]
        hasLedOn = false
        isOver = true
    }

    /// The sheet goes down. A form is told to what it stood for, and remembered when it yields: its request
    /// may be out. A sent page whose caller was not led on under it owes them that once it has gone; one that
    /// is `yielding` to a screen shown under it owes nothing, and what it stood for is told so.
    private func close(yielding: Bool) {
        guard let standing = presented else { return }
        presented = nil
        growth?.cancel()
        growth = nil
        leaving?.cancel()
        leaving = nil
        guard let sent else {
            if yielding, standing.isOut { yielded[standing.id] = standing }
            return standing.sheetClosedUnsent()
        }
        logger.info(.coaches, "The sent page of \(standing.logName) closed")
        guard !hasLedOn else { return }
        if yielding {
            standing.ledNowhere()
        } else {
            owed = (standing.logName, standing.sentRequest(of: sent))
        }
    }

    /// Leads the caller on with the sheet left standing, once.
    private func leadOnUnderSheet() {
        guard let sent, let presented, !hasLedOn else { return }
        hasLedOn = true
        logger.info(.coaches, "Leading on under the sheet of \(presented.logName)")
        leadsOnUnderSheet(presented.sentRequest(of: sent))
    }
}
