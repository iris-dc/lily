import Foundation

extension AppDependencies {
    /// The display name editor; the draft starts from the store's name.
    func makeDisplayNameViewModel() -> DisplayNameViewModel {
        DisplayNameViewModel(store: profile, errorCenter: errorCenter, logger: logger)
    }

    /// The "About you" editor; the draft starts from the store's bio.
    func makeAboutViewModel() -> AboutViewModel {
        AboutViewModel(store: profile, errorCenter: errorCenter, logger: logger)
    }

    /// The interests choice, for the page a new account sees once and for Profile's editor. The backend orders events,
    /// groups and tournaments by it, so a saved change makes every list of the three reload.
    func makeInterestsViewModel() -> InterestsViewModel {
        InterestsViewModel(store: profile, errorCenter: errorCenter, logger: logger) { [self] in
            eventChanges.recordChange()
            groupChanges.recordChange()
            tournamentChanges.recordChange()
        }
    }

    /// The delete-account flow over the me repository and the session's dedicated account-deleted end.
    func makeDeleteAccountViewModel() -> DeleteAccountViewModel {
        DeleteAccountViewModel(repository: meRepository, session: sessionController, errorCenter: errorCenter, logger: logger)
    }

    /// The caller's own history: past games over the events boundary, finished tournaments over the tournaments one.
    func makeActivityViewModel() -> ActivityViewModel {
        ActivityViewModel(events: eventRepository, tournaments: tournamentRepository, errorCenter: errorCenter, logger: logger)
    }
}
