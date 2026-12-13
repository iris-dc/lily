import Observation
import SwiftUI

/// The ways into coaching on the Coaches root, and what an ask at one of them comes to: the become-a-coach flow for
/// a caller the backend answered is no coach, the Coaching pane for a coach, the sign-in sheet for a guest. An ask
/// that cannot be answered at once is kept, so nobody has to find the door twice: a guest's through the sign-in,
/// and a signed-in caller's until the backend has said whether they are a coach, for a moment and no longer
/// (`AppConfig.Coaches.doorAskWait`). It is dropped when the sign-in sheet is closed without a sign-in, when that
/// read fails (nobody knows then, and nothing is guessed), when the caller leaves the tab's root or the session
/// meanwhile or raises the profile over the root, when the answer finds something else presented, and when it
/// does not come in time: the flow opens for a caller who has just asked, never under or over what they turned
/// to since. The tab presents `sheet`, reports its dismissal, and settles the door whenever `occasion` changes.
/// Where the door stands on Find is `placement`: the card first, the quiet row once the caller put the card away
/// on this device, which the tab has the door recall as it appears and for every new caller (`recall()`).
@Observable
final class CoachDoor {
    /// What a kept ask waits for.
    nonisolated enum Ask: Hashable, Sendable {
        /// The sign-in sheet is up for a guest who asked.
        case signIn
        /// The caller is signed in; the backend has not said yet whether they are a coach.
        case answer
    }

    /// Everything a kept ask and an ask from elsewhere are judged by.
    nonisolated struct Occasion: Hashable, Sendable {
        let userID: String?
        let isCoach: Bool
        let hasAnswer: Bool
        let readFailed: Bool
        /// Whether a kept ask's caller went elsewhere; where the caller stands is watched only while one waits.
        let hasLeftRoot: Bool
        let isAskedFromElsewhere: Bool
    }

    /// What the tab presents over itself: the flow, or the sign-in sheet a guest gets first.
    var sheet: CoachesSheet?
    /// The flow behind the door, made once per presentation and kept above both of the tab's presenters, so a
    /// width-class change mid-flow re-hosts the same flow.
    private(set) var wizard: CoachWizardModel?
    private(set) var ask: Ask? {
        didSet { if ask != oldValue { boundTheWait() } }
    }
    /// The callers who said "Not now" while this door stood, a guest being `nil`: observed, so Find redraws.
    private var putAwayHere: Set<String?> = []
    /// What the device kept for the caller, read by `recall()` and held from then on: it costs a file, which
    /// neither Find as it draws nor a door the tab made again and did not keep must read.
    private var kept: KeptHint?
    /// Ends the wait for the backend's answer.
    @ObservationIgnored private var deadline: Task<Void, Never>?

    private struct KeptHint {
        let caller: String?
        let isCardPutAway: Bool
    }

    private let identity: any IdentityProvider
    private let store: any CoachProfileStore
    private let navigation: AppNavigation
    private let hints: any CoachDoorHints
    private let probe: any PresentationProbing
    private let logger: any Logging
    private let sleep: Sleep
    private let makeWizard: @MainActor () -> CoachWizardModel

    init(identity: any IdentityProvider,
         store: any CoachProfileStore,
         navigation: AppNavigation,
         hints: any CoachDoorHints,
         probe: any PresentationProbing,
         logger: any Logging,
         sleep: @escaping Sleep = systemSleep,
         makeWizard: @escaping @MainActor () -> CoachWizardModel) {
        self.identity = identity
        self.store = store
        self.navigation = navigation
        self.hints = hints
        self.probe = probe
        self.logger = logger
        self.sleep = sleep
        self.makeWizard = makeWizard
    }

    deinit {
        deadline?.cancel()
    }

    var occasion: Occasion {
        Occasion(userID: identity.currentUserID,
                 isCoach: store.isCoach,
                 hasAnswer: store.hasLoaded,
                 readFailed: store.loadFailed,
                 hasLeftRoot: ask == .answer && !isOnRoot,
                 isAskedFromElsewhere: navigation.pendingCoachWizard)
    }

    /// How Find offers the door: to a guest and to a caller the backend answered is no coach, as the card until
    /// they put it away on this device, as the quiet row from then on, and not before the device was asked
    /// about them (`recall()`): a card put away never shows for a frame.
    var placement: CoachDoorPlacement {
        guard store.offersBecomingCoach(signedIn: isSignedIn), let isCardPutAway else { return .hidden }
        return isCardPutAway ? .row : .card
    }

    /// Reads what the device kept for the caller, once per caller: run by the tab as it appears and when the
    /// caller changes, so Find never reads a file as it draws.
    func recall() {
        let caller = identity.currentUserID
        if let kept, kept.caller == caller { return }
        kept = KeptHint(caller: caller, isCardPutAway: hints.isCardPutAway(for: caller))
    }

    /// A tap on the door. Over a sheet that is already up nothing opens.
    func open() {
        guard sheet == nil else {
            logger.debug(.coaches, "Become-a-coach ask dropped: a sheet is already up")
            return
        }
        guard isSignedIn else {
            logger.info(.auth, "Sign-in asked for to become a coach")
            ask = .signIn
            sheet = .signIn
            return
        }
        answer()
    }

    /// "Not now": the card gives way to the quiet row under the list, for this caller on this device.
    func putCardAway() {
        guard isCardPutAway != true else { return }
        let caller = identity.currentUserID
        putAwayHere.insert(caller)
        hints.putCardAway(for: caller)
        logger.info(.coaches, "Become-a-coach card put away")
    }

    /// The tab's presenter reports a real dismissal. The flow's close is booked with the flow. The sign-in
    /// sheet closed by a sign-in keeps the ask for the answer that follows; closed without one, the ask goes
    /// with it.
    func sheetDismissed() {
        if let wizard {
            wizard.noteClosed()
            self.wizard = nil
            return
        }
        guard ask == .signIn else { return }
        guard isSignedIn else {
            drop("the sign-in was closed")
            return
        }
        logger.info(.coaches, "Become-a-coach ask kept through the sign-in")
        answer()
    }

    /// Run by the tab as it appears and whenever `occasion` changes: an ask made elsewhere
    /// (`AppNavigation.requestCoachWizard()`) is taken, once, and an ask that waited for the backend's answer is
    /// settled by it, on a root the caller still looks at with nothing presented over it.
    func settle() {
        if navigation.takeCoachWizard() { open() }
        guard ask == .answer else { return }
        guard isSignedIn, isOnRoot else {
            drop("the caller moved on before the answer")
            return
        }
        // What the model cannot see (the filter, a question on a pane, the review) is asked of the windows,
        // and only once the answer is in: a sheet that came and went meanwhile is no obstacle.
        if answerOpensSomething, probe.isPresenting {
            drop("something else is presented")
            return
        }
        answer()
    }

    private var isSignedIn: Bool { identity.currentUserID != nil }
    /// Whether the Coaches root is what the caller looks at: the tab is the one on screen, nothing is pushed on
    /// its stack and the profile sheet is not over it.
    private var isOnRoot: Bool {
        navigation.selectedTab == .coaches && navigation.coachesPath.isEmpty && !navigation.isProfilePresented
    }
    /// Whether the backend's answer changes what the caller sees: the pane for a coach, the flow for someone
    /// who is none.
    private var answerOpensSomething: Bool { store.isCoach || (store.hasLoaded && !store.loadFailed) }

    /// What a signed-in caller's ask comes to. A coach has the pane, not the flow; a caller the backend answered
    /// is none gets the flow; while that read is out the ask waits for it; and after a failed read nobody knows,
    /// so nothing opens.
    private func answer() {
        if store.isCoach {
            ask = nil
            navigation.coachesSegment = .coaching
        } else if store.loadFailed {
            ask = nil
            logger.warning(.coaches, "Become-a-coach ask dropped: whether the caller is a coach could not be read")
        } else if store.hasLoaded {
            ask = nil
            wizard = makeWizard()
            sheet = .wizard
        } else {
            ask = .answer
        }
    }

    /// A kept ask is given up, and the log says why.
    private func drop(_ reason: String) {
        ask = nil
        logger.info(.coaches, "Become-a-coach ask dropped: \(reason)")
    }

    /// The wait for the backend's answer has an end: what the model cannot see (the caller reading a list, a
    /// read that hangs) must not let the flow open long after the ask.
    private func boundTheWait() {
        deadline?.cancel()
        deadline = nil
        guard ask == .answer else { return }
        deadline = Task { [weak self, sleep] in
            guard (try? await sleep(AppConfig.Coaches.doorAskWait)) != nil, !Task.isCancelled else { return }
            self?.giveUpWaiting()
        }
    }

    private func giveUpWaiting() {
        guard ask == .answer else { return }
        drop("no answer in time")
    }

    /// Whether the caller, a guest being one, put Find's card away, here or on this device before; `nil` until
    /// the device was asked about them.
    private var isCardPutAway: Bool? {
        let caller = identity.currentUserID
        if putAwayHere.contains(caller) { return true }
        guard let kept, kept.caller == caller else { return nil }
        return kept.isCardPutAway
    }
}
