import Foundation

/// Gives `work` a head start of at most `timeout` before `then` runs, and waits for it: `then` runs once `work` has
/// returned or the time has passed, whichever is first, and a `work` still running then goes on to its end, which
/// the call returns after. The time being up cancels nothing but the timer, where `Deadline.within` cancels the
/// loser: Explore's lists give the position lookup a head start so their first request carries it, and a fix that
/// comes later still lands and reloads. A caller cancelled meanwhile (a run replaced, a screen gone) runs no `then`
/// (the timer's early return is not the time being up), and `work`, a child of the call, is cancelled with it: it
/// goes on only as far as it does not listen, and is waited for.
enum HeadStart {
    static func give(_ timeout: Duration,
                     sleep: @escaping Sleep = systemSleep,
                     to work: @escaping () async -> Void,
                     then: @escaping () async -> Void) async {
        await withTaskGroup(of: Bool.self) { group in
            group.addTask { await work(); return true }
            group.addTask { try? await sleep(timeout); return false }
            if await group.next() == true { group.cancelAll() }
            guard !Task.isCancelled else { return }
            await then()
        }
    }
}
