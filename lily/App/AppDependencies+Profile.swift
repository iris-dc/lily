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

    /// The caller's photo page: the store's photo, and the way a picked picture is prepared and sent.
    func makeProfilePhotoModel() -> ProfilePhotoModel {
        ProfilePhotoModel(store: profile, photos: photos, errorCenter: errorCenter, logger: logger)
    }

    /// Whether the backend takes photos, so the ways to add one are offered.
    var offersPhotos: Bool { me.photosEnabled }

    /// The delete-account flow over the me repository, the session's dedicated account-deleted end and, in a
    /// build with Premium, the caller's subscription, which the deletion does not end.
    func makeDeleteAccountViewModel() -> DeleteAccountViewModel {
        DeleteAccountViewModel(repository: meRepository,
                               session: sessionController,
                               subscription: AppConfig.FeatureFlags.premium ? premium.store : nil,
                               errorCenter: errorCenter,
                               logger: logger)
    }

    /// The caller's own history: past games over the events boundary, finished tournaments over the tournaments one
    /// and, while the build has `coaches`, the finished coach sessions; without the feature Activity reads and
    /// shows none.
    func makeActivityViewModel(coaches: Bool = AppConfig.FeatureFlags.coaches) -> ActivityViewModel {
        ActivityViewModel(events: eventRepository,
                          tournaments: tournamentRepository,
                          sessions: coaches ? makeSessionHistoryReader() : nil,
                          errorCenter: errorCenter,
                          logger: logger)
    }

    /// The finished coach sessions behind Activity: the caller's bookings and own coach off their stores, the
    /// sessions they gave over the bookings boundary, and a row's way to the session's page, which is the one a
    /// notice about the booking takes.
    func makeSessionHistoryReader() -> any SessionHistoryReading {
        SessionHistoryReader(bookings: myBookings,
                             coach: myCoach,
                             repository: bookingRepository,
                             opener: bookingNotices,
                             logger: logger)
    }
}
