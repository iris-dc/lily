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
}
