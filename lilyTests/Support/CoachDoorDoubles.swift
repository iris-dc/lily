import Foundation
@testable import lily

/// `CoachDoorHints` in memory: who put Find's card away, and for whom the device was asked.
@MainActor
final class FakeCoachDoorHints: CoachDoorHints {
    /// The callers who put the card away; `nil` is a guest.
    var putAway: Set<String?> = []
    private(set) var reads: [String?] = []

    func isCardPutAway(for userID: String?) -> Bool {
        reads.append(userID)
        return putAway.contains(userID)
    }

    func putCardAway(for userID: String?) {
        putAway.insert(userID)
    }
}

extension CoachHarness {
    /// The notification permission as the flow's end offers it, over a scripted registrar.
    func makeNotifications(registrar: FakePushRegistrar) -> NotificationsViewModel {
        NotificationsViewModel(registrar: registrar,
                               preferences: NotificationPreferences(defaults: makeTestDefaults()),
                               optIn: FakePushOptIn(),
                               pushSync: FakePushSyncing(),
                               logger: logger)
    }
}

/// The become-a-coach flow over a real profile editor and own-coach store on fakes, with what it led on to: the
/// coach `onDone` was handed, and each time the Coaching pane and the schedule were asked for.
@MainActor
struct CoachWizardHarness {
    let coach: CoachHarness
    let store: MyCoachStore
    let location = FakeLocationService()
    let registrar = FakePushRegistrar()
    let done = Recorded<Coach>()
    let coachings = Recorded<Bool>()
    let schedules = Recorded<Bool>()

    init() {
        let coach = CoachHarness()
        self.coach = coach
        store = coach.makeMyCoachStore()
    }

    func makeModel() -> CoachWizardModel {
        CoachWizardModel(editor: coach.makeEditor(store: store, location: location),
                         logger: coach.logger,
                         notifications: coach.makeNotifications(registrar: registrar),
                         onDone: done.record,
                         onCoaching: { [coachings] in coachings.record(true) },
                         onSchedule: { [schedules] in schedules.record(true) })
    }

    /// The flow with every page filled in, standing on its last step.
    func makeFilledModel() -> CoachWizardModel {
        let model = makeModel()
        model.editor.draft = .fixture()
        model.path = Array(model.steps.dropFirst())
        return model
    }
}

/// The door on the Coaches root over fakes: a caller the test signs in and out, an own-coach store whose answer
/// the test sets, the shell's navigation standing on the Coaches root, what the test says is presented over it,
/// the held wait for the backend's answer, and the flows the door made.
@MainActor
struct CoachDoorHarness {
    let coach = CoachHarness()
    let store = SpyCoachProfileStore()
    let navigation = AppNavigation()
    let hints = FakeCoachDoorHints()
    let probe = FakePresentationProbe()
    let clock = HeldSleep()
    let wizards = Recorded<CoachWizardModel>()
    var identity: FakeIdentityProvider { coach.identity }
    var logger: SpyLogger { coach.logger }

    init() {
        navigation.selectedTab = .coaches
    }

    /// A door as a shell's Coaches tab makes one; `recall()` and `settle()` are the tab's first words to it.
    func makeDoor() -> CoachDoor {
        CoachDoor(identity: identity,
                  store: store,
                  navigation: navigation,
                  hints: hints,
                  probe: probe,
                  logger: logger,
                  sleep: { [clock] in try await clock.sleep(for: $0) },
                  makeWizard: { [coach, store, wizards] in
                      let wizard = CoachWizardModel(editor: coach.makeEditor(store: store),
                                                    logger: coach.logger,
                                                    onDone: { _ in })
                      wizards.record(wizard)
                      return wizard
                  })
    }

    /// A guest's door, in the shell on the Coaches root.
    func makeGuestDoor() -> CoachDoor {
        identity.currentUserID = nil
        let door = makeDoor()
        door.recall()
        door.settle()
        return door
    }

    /// The backend answered: the caller is this coach, or none.
    func answer(coach own: Coach? = nil) {
        store.coach = own
        store.hasLoaded = true
        store.loadFailed = false
    }

    /// The sheet the door had up went away, as the root's presenter reports it.
    func dismissSheet(of door: CoachDoor) {
        door.sheet = nil
        door.sheetDismissed()
    }
}
