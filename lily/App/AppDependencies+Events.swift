import Foundation

/// Where the lists' filters are kept between launches: Explore's events and Find's coaches. Nothing is stored unless
/// a launch says so (previews and tests keep none).
struct FilterStores {
    var events: any EventFilterStore = NoOpEventFilterStore()
    var coaches: any CoachFilterStore = NoOpCoachFilterStore()
}

/// The event screens' and the landing's view models over the shared repositories, changes tracker and the push opt-in.
extension AppDependencies {
    /// Explore starts from the filter as the user last left it (the defaults, 10 km around the user, on a fresh
    /// install) and keeps every change; a list without a filter button, such as Home, must never hide a game, so it
    /// starts from `.everything` and keeps nothing. A tab's list (`ShellLists`) passes the app's snapshot store; a
    /// group's segment keeps none (the default).
    func makeEventListViewModel(scope: EventScope,
                                snapshots: any ListSnapshotStore = NoOpListSnapshotStore()) -> EventListViewModel {
        EventListViewModel(scope: scope,
                           repository: eventRepository,
                           identity: identity,
                           locationService: locationService,
                           changes: eventChanges,
                           errorCenter: errorCenter,
                           recorder: interactionRecorder,
                           logger: logger,
                           initialFilter: scope == .upcoming ? eventFilterStore.load() ?? EventFilter() : .everything,
                           filterStore: scope == .upcoming ? eventFilterStore : NoOpEventFilterStore(),
                           snapshots: snapshots)
    }

    /// Explore's filter as last set, forgotten on a fresh start (`-reset-session`, decided and logged once by
    /// `makeDefault`) like the session and the language choice, so UI tests and screenshot runs start from the defaults.
    static func makeEventFilterStore(startsFresh: Bool, defaults: UserDefaults, logger: any Logging) -> any EventFilterStore {
        let store = UserDefaultsEventFilterStore(defaults: defaults, logger: logger)
        if startsFresh { store.clear() }
        return store
    }

    /// The two filters a launch restores, built together so the root takes them as one argument.
    static func makeFilterStores(startsFresh: Bool, defaults: UserDefaults, logger: any Logging) -> FilterStores {
        FilterStores(events: makeEventFilterStore(startsFresh: startsFresh, defaults: defaults, logger: logger),
                     coaches: makeCoachFilterStore(startsFresh: startsFresh, defaults: defaults, logger: logger))
    }

    /// The landing's intro and its two ways in (enter as a guest, sign in); the intro's sample cards are dated from
    /// launch.
    func makeLandingViewModel() -> LandingViewModel {
        LandingViewModel(session: sessionController, logger: logger)
    }

    /// The detail owns the join/leave write, the room sync behind it and the in-place chat, so it takes the group
    /// repository and Mine beside the event repository. `context` is `.fromChat` behind a room's info button, where
    /// Open chat is hidden.
    func makeEventDetailViewModel(for event: SportEvent,
                                  context: GroupDetailContext = .standalone,
                                  onChange: @escaping @MainActor (SportEvent) -> Void) -> EventDetailViewModel {
        EventDetailViewModel(event: event,
                             repository: eventRepository,
                             identity: identity,
                             myGroups: myGroups,
                             groupRepository: groupRepository,
                             roomOpener: makeRoomChatOpener(),
                             context: context,
                             errorCenter: errorCenter,
                             recorder: interactionRecorder,
                             logger: logger,
                             changes: eventChanges,
                             pushOptIn: pushCoordinator,
                             joins: premium.moments,
                             onChange: tellingHome(onChange))
    }

    /// A game the caller joined, left, made or changed on whichever screen is told to Home's list of their own
    /// games as well: the list reads again on the tracker, and the write stands over an answer the backend's
    /// index has not caught up with, as it does for a write made from Home.
    private func tellingHome(_ told: @escaping @MainActor (SportEvent) -> Void) -> @MainActor (SportEvent) -> Void {
        { [weak self] event in
            told(event)
            self?.lists.homeEvents.noteOwnWrite(event)
        }
    }

    /// A private group takes its games with it, and a game's room is the caller's place in that game: once either
    /// leaves Mine (the caller left or was taken out, here or elsewhere), every list of games reads again and a
    /// game on screen is read again. A private group takes its private tournaments too: the ones the cache holds
    /// leave it and their rooms leave Mine, and every tournament list and a tournament on screen read again.
    func wireGamesToMemberships() {
        let tournamentDetails = groups.tournamentDetails
        myGroups.onLeft = { [eventChanges, tournamentChanges, weak myGroups] group in
            let isPrivateCommunity = group.isCommunity && !group.isPublic
            guard group.isEventRoom || isPrivateCommunity else { return }
            eventChanges.recordChange()
            guard isPrivateCommunity else { return }
            for roomID in tournamentDetails.removePrivate(hostedIn: group.id) { myGroups?.remove(id: roomID) }
            tournamentChanges.recordChange()
        }
    }

    /// What opens the chat behind an event or a tournament from its detail, for the caller who asked.
    func makeRoomChatOpener() -> RoomChatOpener {
        RoomChatOpener(groupRepository: groupRepository, myGroups: myGroups, places: places)
    }

    /// The pushed "Who's in" list behind the detail's People card; its own fetch, so any stack can push it by value.
    /// What the host changes there reaches the detail and the lists through the events tracker.
    func makeEventPeopleViewModel(for event: SportEvent) -> EventPeopleViewModel {
        EventPeopleViewModel(event: event,
                             repository: eventRepository,
                             identity: identity,
                             changes: eventChanges,
                             errorCenter: errorCenter,
                             logger: logger)
    }

    /// The loader behind an event room's info button and row: fetches the event by id, then shows the detail.
    func makeEventLoaderViewModel(for destination: EventDestination) -> EventLoaderViewModel {
        EventLoaderViewModel(destination: destination, repository: eventRepository, errorCenter: errorCenter, logger: logger)
    }

    /// `onChange` receives the event as the backend stored it after the host's edit; the detail behind the sheet takes
    /// it through `EventDetailViewModel.accept`.
    func makeEditEventViewModel(for event: SportEvent,
                                onChange: @escaping @MainActor (SportEvent) -> Void) -> EditEventViewModel {
        EditEventViewModel(event: event,
                           repository: eventRepository,
                           geocoder: geocoder,
                           errorCenter: errorCenter,
                           logger: logger,
                           currencyCode: currency.currencyCode,
                           onChange: onChange)
    }

    /// `onCreated` receives the event as the backend stored it; the list behind the sheet adds it in place. A sheet
    /// opened from a group's Events segment passes the group as `lockedGroup`, so the game is hosted there.
    func makeCreateEventViewModel(onCreated: @escaping @MainActor (SportEvent) -> Void,
                                  lockedGroup: EventGroupRef? = nil) -> CreateEventViewModel {
        CreateEventViewModel(repository: eventRepository,
                             identity: identity,
                             locationService: locationService,
                             geocoder: geocoder,
                             groups: myGroups,
                             errorCenter: errorCenter,
                             logger: logger,
                             currencyCode: currency.currencyCode,
                             pushOptIn: pushCoordinator,
                             lockedGroup: lockedGroup,
                             onCreated: tellingHome(onCreated))
    }
}
