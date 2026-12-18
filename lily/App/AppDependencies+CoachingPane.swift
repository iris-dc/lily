import Foundation

/// The coach's own side of the Coaches tab as the composition root builds it: the Coaching pane with its packs,
/// the numbers in the panes' titles and the schedule page.
extension AppDependencies {
    /// The Coaching pane: the coach's bookings, their answers and cancels, what the writes of other screens
    /// answered for the coach's side, and the chat with whoever booked or asked for a pack, which is pushed on
    /// the tab's path: the pane is the stack's root, and a landing must find the chat on the path. The pane has
    /// this one messenger, so its cards open one conversation at a time between them. A card's own tap pushes
    /// its session's page on the same path.
    func makeCoachingDashboardViewModel() -> CoachingDashboardViewModel {
        CoachingDashboardViewModel(repository: bookingRepository,
                                   identity: identity,
                                   writer: bookingWriter,
                                   store: myCoach,
                                   messaging: makeSessionMessenger(),
                                   changes: coachChanges,
                                   answers: coaches.coachAnswers,
                                   words: bookingWords,
                                   errorCenter: errorCenter,
                                   logger: logger,
                                   places: places,
                                   onConversation: { [navigation] in navigation.pushOnCoaches(ChatDestination(group: $0)) },
                                   onSession: { [navigation] in navigation.pushOnCoaches($0) })
    }

    /// The packs on the Coaching pane: the requests to answer and the packs clients hold, read off the coach's
    /// side of the caller's packs, and their writes through the one pack writer.
    func makeCoachingPacksViewModel() -> CoachingPacksViewModel {
        CoachingPacksViewModel(store: myPacks, writer: packWriter, logger: logger)
    }

    /// The Coaching pane's reads as one look: the two lists the root keeps, and the own coach for a refresh.
    func makeCoachingPaneReads(coaching: CoachingDashboardViewModel, packs: CoachingPacksViewModel) -> CoachingPaneReads {
        CoachingPaneReads(bookings: coaching, packs: packs, ownCoach: myCoach)
    }

    /// What waits on each pane of the Coaches root, for its title: read off the caller's bookings, the Coaching
    /// pane's own list and the coach's side of the caller's packs, with nothing asked of the backend.
    func makeCoachPaneCounts(coaching: CoachingDashboardViewModel) -> CoachPaneCounts {
        CoachPaneCounts(bookings: myBookings, coaching: coaching, packs: myPacks)
    }

    /// The coach's own schedule page. A tap on a requested half hour lands on the Coaching pane, where the
    /// requests stand first.
    func makeCoachingScheduleViewModel() -> CoachingScheduleViewModel {
        CoachingScheduleViewModel(repository: myCoachRepository,
                                  store: myCoach,
                                  changes: coachChanges,
                                  errorCenter: errorCenter,
                                  logger: logger,
                                  onOpenRequest: { [navigation] _ in navigation.showCoaches(.coaching) })
    }
}
