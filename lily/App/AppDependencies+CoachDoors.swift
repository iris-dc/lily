import Foundation

/// The ways into coaching, as the Coaches root takes them from the composition root.
extension AppDependencies {
    /// What this device remembers of how a caller answered the ways into coaching: kept with the session's
    /// snapshots, so it is each caller's own, gone with the session and on a fresh start, and nothing in a mock
    /// run.
    var coachDoorHints: any CoachDoorHints {
        SnapshotCoachDoorHints(snapshots: listSnapshots, logger: logger)
    }

    /// The door on the Coaches root: where it stands on Find, what a tap on it or an ask from the profile's row
    /// comes to, and the flow it opens, made once per presentation. An ask that waited for the backend's answer
    /// asks the windows whether anything is presented, as the review prompt does.
    func makeCoachDoor() -> CoachDoor {
        CoachDoor(identity: identity,
                  store: myCoach,
                  navigation: navigation,
                  hints: coachDoorHints,
                  probe: WindowPresentationProbe(),
                  logger: logger,
                  makeWizard: makeCoachWizardModel)
    }

    /// The become-a-coach flow. With the coach stored the caller lands on the Coaching pane, at the tab's root,
    /// under the flow's end, which offers the notification permission and leads on to the pane or to the
    /// schedule over it, where single days are blocked. Each way out lands where it says: a link or a notice
    /// may have taken the tab under the flow since the submit.
    func makeCoachWizardModel() -> CoachWizardModel {
        CoachWizardModel(editor: makeCoachProfileEditor(),
                         logger: logger,
                         notifications: makeNotificationsViewModel(),
                         photos: offersPhotos ? makeCoachPhotosModel(defersAdding: true) : nil,
                         onDone: { [navigation] _ in navigation.showCoaches(.coaching) },
                         onCoaching: { [navigation] in navigation.showCoachesRootUnlessShown(.coaching) },
                         onSchedule: { [navigation] in
                             navigation.showCoaches(.coaching, pushing: CoachingDestination.schedule)
                         })
    }
}
