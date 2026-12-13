import Foundation

/// What waits for the caller's answer on each pane of the Coaches root, for the panes' titles: on My sessions
/// the new times the caller's coaches proposed, on Coaching the requests, the new times the coach's clients
/// proposed and the packs asked of the coach. Each number is read off a list that is held already and kept fresh
/// by its own rules: the caller's bookings in their store, which the root, the shell and Home load, the Coaching
/// pane's list, which the root reads ahead of the pane, and the coach's side of the caller's packs in their
/// store, which the root and the pane load. A count asks the backend nothing and reports nothing, and is judged
/// at the moment the root names, the minute the Coaching pane is drawn at, so a title and the heading under it
/// turn together and a proposed time that has passed counts no more.
struct CoachPaneCounts {
    let bookings: any BookingsStore
    let coaching: CoachingDashboardViewModel
    let packs: any PacksStore

    func waiting(on segment: CoachesSegment, at moment: Date) -> Int {
        switch segment {
        case .find: 0
        case .mySessions: bookings.bookings.count { $0.mustAnswerProposal(as: .booker, now: moment) }
        case .coaching: coaching.waitingCount(at: moment) + CoachingPacks(packs: packs.packs(as: .coach)).toAnswerCount
        }
    }

    /// The pane's title in the picker: its name, and after it the number of things that wait on it at `moment`.
    func title(of segment: CoachesSegment, at moment: Date) -> String {
        segment.title(waiting: waiting(on: segment, at: moment))
    }
}
