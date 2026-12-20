import Foundation

/// The shell's per-user work: the restore that lands on the start tab, and the sync that runs for every scene phase
/// and user. The order in `run` is load-bearing: the account loads before the connection, because
/// `RemoteRealtimeEndpointProvider` reads `me.realtimeEndpoint`; the connection comes before Mine, because a connection
/// that opens reloads Mine itself (the resume protocol), so the store's own load afterwards is usually a no-op; the
/// inbox follows Mine, the block list the inbox (every room's rows read it), then the caller's bookings and own
/// coach (while the coaches feature is on), then the push offer and registration, and last the caller's Premium
/// (`PremiumSettling`, in a build with it: the state once a session, then the purchases the store holds). Ahead of all of it comes the interests check, so an account that just registered sees its page before anything loads,
/// and the two permission alerts (the position Explore's lists ask for, the notifications offer) wait for that page to
/// close (`interestsDidSettle`) instead of landing on top of it. A run stops at the first await after it was
/// cancelled, so the phase it read is never applied over a newer one; the check before `setDesired` matters most,
/// since `resume()` sets `isActive` unconditionally and a stale run must never reopen a connection the background run
/// closed. Every run first joins the session's check against the pool,
/// so nothing loads for a user the pool has not confirmed (the loads need the token that check obtains anyway). The
/// start tab is picked from the cached session when the root is built; a check that changed the state moves it in the
/// same turn (`AppNavigation.sessionDidRestore`, `sessionDidEnd`), before the restore opens a pending notification tap,
/// or the tab would overwrite the screen the tap opened.
/// Explore's lists load alongside the chain for a guest or a signed-in user, so the tab holds a fresh answer before it
/// is first opened; a signed-out visitor is on the landing and is asked for nothing.
final class ShellSync {
    /// The caller's side of the coaches feature: their bookings, and their own coach if they are one.
    struct Coaching {
        let bookings: any BookingsStore
        let coach: any CoachProfileStore
    }

    private let session: SessionController
    private let me: MeStore
    private let realtime: RealtimeSessionController
    private let myGroups: MyGroupsStore
    private let inbox: InboxStore
    private let blocks: BlockListStore
    private let push: PushCoordinator
    private let lists: ShellLists
    private let interests: InterestsPrompt
    /// Premium in a build that has it: the caller's state and purchases, and the welcome offer that may cover the
    /// entry after the interests page.
    struct Premium {
        let store: any PremiumSettling
        var welcome: (any WelcomeOffering)?
    }

    private let coaching: Coaching
    private let premium: Premium?
    /// A run reached its push step under a page that covers the entry and left the permission offer for its closing.
    private var holdsPushOffer = false

    init(session: SessionController,
         me: MeStore,
         realtime: RealtimeSessionController,
         myGroups: MyGroupsStore,
         inbox: InboxStore,
         blocks: BlockListStore,
         push: PushCoordinator,
         lists: ShellLists,
         interests: InterestsPrompt,
         coaching: Coaching,
         premium: Premium? = nil) {
        self.session = session
        self.premium = premium
        self.interests = interests
        self.coaching = coaching
        self.me = me
        self.realtime = realtime
        self.myGroups = myGroups
        self.inbox = inbox
        self.blocks = blocks
        self.push = push
        self.lists = lists
    }

    /// Verifies the cached session with the pool, then opens a notification tapped before the restore.
    func restore() async {
        await session.restore()
        await push.openPendingTap()
    }

    /// In the background only the connection is told to close. A guest needs no guard here: every store and coordinator
    /// guards on the identity itself and clears when the session ends. A return before the end (a cancelled run)
    /// cancels Explore's loads with it.
    func run(active: Bool, user: AuthUser?) async {
        guard await enter(active: active) else { return }
        async let explore: Void = loadExploreIfStale(active: active)
        if active { await me.loadIfNeeded() }
        guard !Task.isCancelled else { return }
        await realtime.setDesired(active: active, user: user)
        guard !Task.isCancelled else { return }
        if active { await myGroups.loadIfStale() }
        guard !Task.isCancelled else { return }
        if active { await inbox.loadIfStale() }
        guard !Task.isCancelled else { return }
        if active { await loadBlocksThenCoaching() }
        guard !Task.isCancelled, active else { return }
        await offerPushThenSettlePremium()
        await explore
    }

    /// The run's last steps for the caller: the push offer and registration, then, in a build with Premium, whether
    /// they are a member and the purchases the store holds for them; a member is owed no welcome offer.
    private func offerPushThenSettlePremium() async {
        await offerAndRegisterPush()
        guard !Task.isCancelled else { return }
        await premium?.store.settle()
        premium?.welcome?.dropIfMember()
    }

    /// A page drawn over the shell at its entry is up: the interests, or the welcome offer after them. Explore's
    /// loads and the permission offer wait for it to close.
    private var entryIsCovered: Bool {
        interests.isDue || premium?.welcome?.isDue == true
    }

    /// The session check every run joins, then, before anything loads or asks for a permission, whether the account
    /// was ever asked what it is into, which raises the page. False when the run was cancelled meanwhile.
    private func enter(active: Bool) async -> Bool {
        await session.restore()
        guard !Task.isCancelled else { return false }
        if active { await interests.refresh() }
        return !Task.isCancelled
    }

    /// The block list, then the caller's bookings and own coach while the coaches feature is on. The two stores
    /// answer a guest without a request and clear themselves when the session ends.
    private func loadBlocksThenCoaching() async {
        await blocks.loadIfNeeded()
        guard !Task.isCancelled, AppConfig.FeatureFlags.coaches else { return }
        await coaching.bookings.loadIfStale()
        guard !Task.isCancelled else { return }
        await coaching.coach.loadIfStale()
    }

    /// A signed-in user entering the app is asked for the permission once; a grant registers the device at once. Not
    /// over a page that covers the entry (`entryIsCovered`): the offer is held for its closing.
    private func offerAndRegisterPush() async {
        holdsPushOffer = entryIsCovered
        if !holdsPushOffer { await push.offerReminders() }
        await push.sync()
    }

    /// The entry is no longer covered (the interests page closed, and the welcome offer after it): what the runs
    /// held back happens now, Explore's loads and, when a run got as far as the permission offer, that offer. A page closed before a run got that far held no offer, and the run
    /// makes it itself, so the user is asked once either way. In the background nothing starts: the next active run
    /// loads Explore and makes the offer.
    func interestsDidSettle(active: Bool) async {
        guard active else { return }
        async let explore: Void = loadExploreIfStale(active: true)
        if holdsPushOffer {
            holdsPushOffer = false
            await push.offerReminders()
        }
        await explore
    }

    /// Not on the landing: a signed-out visitor may never pass it, a sign-in reloads by caller anyway, and the position
    /// the list asks for would put the permission alert over the intro; not under a page that covers the entry,
    /// for the same alert. The state is read after the session check.
    private func loadExploreIfStale(active: Bool) async {
        guard active, session.state != .signedOut, !entryIsCovered else { return }
        await lists.loadExploreIfStale()
    }
}
