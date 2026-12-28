# Events: Views, the detail and its people

Source: `lily/Features/Events/Views/` (`EventDetailView.swift`, `EventDetailForms.swift`, `EventFactsCard.swift`,
`EventMenu.swift`, `EventPeopleView.swift`, `ParticipantRow.swift`, `EventLoaderView.swift`). One part of the directory's contract;
the index is [`EGM.md`](EGM.md).

An event's own page: the sport, the title and the date on top, the facts with the map of the place, who hosts and
who is going, what the host wrote, and a pinned bar with the one thing to do; the full list of people the People
card opens; and the page reached by id and name alone.

The view model decides what the control is, whose names show and whether the caller may edit; the page only draws
it and asks for its forms (`eventDetailForms`: sheets, or pages where the detail stands in a sheet itself). What a player does lives in the pinned bar and what manages the event in the toolbar's
menu, and no action stands in both. An action never stands in two slots of the bar. Names are members-level
information: a guest gets the facts alone. Nothing guesses at a roster that has not answered.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

- `EventDetailView`: an event's detail; made with `init(viewModel:dependencies:)` by every stack that registers a
  `SportEvent` destination [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView`].
- `EventFactsCard`: place, price, level and how full; the intro's detail miniature draws it too
  [`lily/Features/Events/Views/EventFactsCard.swift:EventFactsCard`].
- `EventMenu`: the event's "more" menu; `onEdit` [`lily/Features/Events/Views/EventMenu.swift:EventMenu`].
- `eventDetailForms(editing:inviting:of:dependencies:)`: the modifier that answers the detail's two flags with
  the edit form and the invite list, as sheets or as pages
  [`lily/Features/Events/Views/EventDetailForms.swift:eventDetailForms(editing:inviting:of:dependencies:)`].
- `EventEditDestination` (`detail: EventDetailViewModel`, equal by identity) and `EventInviteDestination`
  (`eventID`): the values the forms are pushed by on a sheet's stack
  [`lily/Features/Events/Views/EventDetailForms.swift:EventEditDestination`;
  `lily/Features/Events/Views/EventDetailForms.swift:EventInviteDestination`].
- `EventPeopleDestination`: the value that opens the full list; it carries the event itself, so any stack's
  registration builds the right list [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleDestination`].
- `EventPeopleView`: everyone in a game, Hosting then Going; made with `init(viewModel:)`
  [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView`].
- `ParticipantRow`: one person of that list (`participant`, `isSelf`, `deleted`)
  [`lily/Features/Events/Views/ParticipantRow.swift:ParticipantRow`].
- `EventLoaderView`: an event reached by id and name alone; made with `init(viewModel:dependencies:)`
  [`lily/Features/Events/Views/EventLoaderView.swift:EventLoaderView`].

## Invariants

### The page

- The page stacks the header, the details (the facts card over the map of the place), the "Hosted in" card of a
  group's game, the People card and what the host wrote
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`].
- The header's caption is the start and, when the game names a finish, the finish: the time alone on the start's
  own day, the full date otherwise
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.headerCaption`;
  `lily/Features/Events/Views/EventDetailView.swift:EventDetailView.untilText`].
- The host's line is the header's status, exactly while `participation == .hosting`; the bar carries no notice
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`].
- The page hides the tab bar on a compact width and pins its bar with `pinnedBottomBar(_:)`
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`].
- The toolbar's menu shows only while `viewModel.canEdit`, and its one item is Edit
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`;
  `lily/Features/Events/Views/EventMenu.swift:EventMenu.body`].
- On appearing the page records the view and then loads the participants
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`].
- The game is read again when a game changes elsewhere: `followChanges()` runs in a task keyed by
  `eventChanges.version` [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`].
- The page dismisses itself when `viewModel.isGone` turns true (a cancelled game, a private group's game the
  caller is out of) [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`].
- The edit form's view model is made with the detail's `accept` as its `onChange`, so the page and the list
  behind it change at once [`lily/Features/Events/Views/EventDetailForms.swift:EventDetailForms`].
- The detail's two forms, the host's edit and the invite list, are sheets (`EditEventSheet`,
  `InvitePeopleSheet`), except on a stack whose `stackPush.standsInSheet` is true (the profile sheet's): there a
  sheet would stand on a sheet, so the flag is answered with a push of `EventEditDestination` or
  `EventInviteDestination` onto that stack and cleared at once, and the form is `EditEventPage` (a `DraftScreen`:
  the bar's back button, hidden while the write is out, and the sheet's swipe locked meanwhile) or
  `InvitePeoplePage`. The detail registers both destinations itself; `EventEditDestination` carries the detail's
  own view model (equal by identity), so the saved game goes back to the detail that asked whichever
  registration builds the page [`lily/Features/Events/Views/EventDetailForms.swift:EventDetailForms`;
  `lily/Features/Events/Views/EventDetailForms.swift:EventEditDestination`;
  `lily/Features/Events/Views/EditEventSheet.swift:EditEventPage`].
- The chat is pushed on the stack the page stands on (`chatDestination(item:dependencies:)` over
  `openedRoom`), so Back returns to the page
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`].
- What the host wrote draws only when the game has a description or a wish
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.aboutSection`].
- A landed write morphs the cards instead of snapping them: the content wears `detailMorph(on:)` keyed on the
  event and the participants [`lily/Features/Events/Views/EventDetailView.swift:ContentKey`].

### The People card

- The card is one `PeopleSummaryRow`: "Hosted by" over how many are going, the first circles beside it
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.peopleSection`].
- The host's name goes through `Tombstone.displayName(_:deleted:)`, and a deleted host's title wears the
  tombstone's mark [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.peopleSection`].
- The count is the event's own `participantCount` less the host, never below zero, so it matches the pushed
  Going section and is right before the roster has answered
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.peopleSection`].
- The circles are the host, then the joined players who are not the host; the photos stand in the same places,
  the host's as the roster names it [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.going`].
- The row opens the full list only while `viewModel.showsParticipants`; a guest's row is plain
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.peopleDestination`].

### The pinned bar

- The bar mounts only while its primary is not `.none`: a caller with nothing to do on the page gets no bar
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.barButtons`].
- The primary slot follows `DetailBarPrimary(offersAction:canOpenChat:canInvite:)`: the join or leave control,
  else "Open chat", else "Invite" [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.barPrimary`].
- The chat's circle shows while the caller may open the chat and the chat is not the primary; the invite's
  circle while the caller may invite and the invite is not the primary
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.barButtons`].
- An action keeps its identifier in either slot (`AccessibilityIdentifiers.eventActionChat`,
  `eventActionInvite`) [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.openChatButton`;
  `lily/Features/Events/Views/EventDetailView.swift:EventDetailView.inviteButton`].
- The control switches on `viewModel.participation`: `.join` a prominent button, `.leave` a glass one, `.full` a
  prominent one with no action, `.hidden` and `.hosting` nothing
  [`lily/Features/Events/Views/EventDetailView.swift:participationControl`].
- A landed write morphs the bar: `detailMorph(on:)` keyed on the participation and the permissions, the circles
  with `detailBarIconTransition()`; the bar's mount stands inside the morph, so the bar fades when it comes or
  goes [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.actionBar`;
  `lily/Features/Events/Views/EventDetailView.swift:BarKey`].

### The facts card

- The card leads with the place; the price shows only for a game that costs something
  [`lily/Features/Events/Views/EventFactsCard.swift:EventFactsCard.body`].
- The level shows only when the game names one this build knows (`skillLevel?.ifKnown`)
  [`lily/Features/Events/Views/EventFactsCard.swift:EventFactsCard.body`].
- A game with a capacity shows the `CapacityPanel`; one without says its count as a caption
  [`lily/Features/Events/Views/EventFactsCard.swift:EventFactsCard.capacity`].

### The people list

- The view model is `@State`: the registering stack re-runs the destination's closure with a fresh model, and the
  first one, with its loaded list, survives
  [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.init(viewModel:)`].
- The Hosting section stands whenever `viewModel.hosting` holds anyone, which is from the first frame for an
  event that names its host; the event's tombstone flag marks that row
  [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.body`].
- The Going section fades in on `viewModel.hasLoaded`: before a fetch answered it draws nothing, and the "nobody
  going yet" line shows only once one did
  [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.goingSection`].
- A row the caller may take out (`canRemove(_:)`) lifts a menu with Remove on a long press; any other row has no
  menu, so a long press lifts nothing
  [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.row(for:deleted:)`].
- The removal is asked in a centered alert with a destructive Remove, and only the confirmation calls
  `viewModel.remove(_:)` [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.body`].
- The list dismisses itself when its view model's `isGone` turns true
  [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.body`].
- The list hides the tab bar on a compact width
  [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.body`].
- A row is a `PersonRow` under `AccessibilityIdentifiers.participantRow(_:)`, with a "Host" chip on the host's
  row [`lily/Features/Events/Views/ParticipantRow.swift:ParticipantRow.body`].

### The detail reached by id

- The page goes through `LoaderScreen`: the destination's name titles it at once, and the detail is built only
  while `viewModel.event` is set [`lily/Features/Events/Views/EventLoaderView.swift:EventLoaderView.body`].
- The detail's view model is made with the destination's `context`, and its `onChange` records `eventChanges`,
  so the lists behind reload on the tracker
  [`lily/Features/Events/Views/EventLoaderView.swift:EventLoaderView.body`].
- The one task is `loadIfNeeded()`, on the `LoaderScreen` itself: a return from a pushed screen finds the event
  loaded and asks for nothing [`lily/Features/Events/Views/EventLoaderView.swift:EventLoaderView.body`].
- A gone event gets the unavailable state (`AppBranding.Events.unavailable`)
  [`lily/Features/Events/Views/EventLoaderView.swift:EventLoaderView.gone`].
- Any other failure gets a retry that calls `load()`
  [`lily/Features/Events/Views/EventLoaderView.swift:EventLoaderView.failed`].

## Side Effects

- The detail calls `recordViewed()`, `loadParticipants()`, `followChanges()`, `join()`, `leave()` and
  `openChat()` on its view model [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`].
- The detail presents `EditEventSheet` and `InvitePeopleSheet`, each a sheet of the page, or on a sheet's stack
  pushes `EditEventPage` and `InvitePeoplePage` there; it pushes the chat and `EventPeopleDestination` by value,
  and the stack roots' group destinations answer the latter
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`;
  `lily/Features/Events/Views/EventDetailForms.swift:EventDetailForms`].
- The people list calls `load()` and, after the confirmation, `remove(_:)`
  [`lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.body`].
- The loader calls `loadIfNeeded()` and, from Try again, `load()`; the detail it builds records a change on
  `eventChanges` [`lily/Features/Events/Views/EventLoaderView.swift:EventLoaderView.body`].
- The detail and the people list call `dismiss()` when the game is gone
  [`lily/Features/Events/Views/EventDetailView.swift:EventDetailView.body`;
  `lily/Features/Events/Views/EventPeopleView.swift:EventPeopleView.body`].

## Verification

- Unit tests of what these pages draw: `lilyTests/Events/EventDetailViewModelTests.swift`,
  `lilyTests/Events/EventDetailParticipantsTests.swift`, `lilyTests/Events/EventDetailPresenceTests.swift`,
  `lilyTests/Events/EventDetailRoomTests.swift`, `lilyTests/Events/EventDetailEditTests.swift`,
  `lilyTests/Events/EventDetailCapacityTests.swift`, `lilyTests/Events/EventPermissionsTests.swift`,
  `lilyTests/Events/EventPeopleViewModelTests.swift`, `lilyTests/Events/EventPeopleRemovalTests.swift`,
  `lilyTests/Events/EventLoaderViewModelTests.swift`, `lilyTests/UI/DetailBarPrimaryTests.swift`.
- UI tests: `lilyUITests/LilyPeopleTests.swift` (the participants and a profile, the host's Remove),
  `lilyUITests/LilyEventEditTests.swift` (the host's Edit, no Edit for anyone else),
  `lilyUITests/LilyEventEditTests+Rooms.swift` (the detail from a room's info button, the bar's chat in place and
  its invite sheet), `lilyUITests/LilyStateTests.swift` (a full game's disabled Join),
  `lilyUITests/lilyUITests.swift` (a join from the detail), `lilyUITests/LilySmokeTests+MapPages.swift` (the map
  under the facts), `lilyUITests/LilyGroupsTests+HostedIn.swift` (the "Hosted in" card),
  `lilyUITests/LilyEventEditTests+Begun.swift` (inside the profile's sheet the edit form is a page of that
  sheet: no Cancel, the bar's back button).
- A destructive confirmation is a centered alert: a test finds it through `app.alerts.firstMatch`.
- A change to the bar's morph is filmed on a simulator; a green test run does not cover motion.
