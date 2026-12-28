# Events: Views

Source: `lily/Features/Events/Views/`

The screens of games: Explore (the list, its filter and the floating "+"), the map of Explore with the panel of a
selected spot, an event's detail with its people list and its loader, the host's edit form, and the place fields
and the map picker that every form asking for a spot shares.

The views decide nothing about a game: the view models (`EventListViewModel`, `EventDetailViewModel`,
`EventPeopleViewModel`, `EventLoaderViewModel`, an `EventDraftEditing` model) and the pure rules of
`lily/Features/Events/Models` decide (`EventListLayout`, `CreateIntentPolicy`, `ExploreListTop`, `EventMapStack`,
`MapTap`, `MapPanelPaging`, `MapPanelSelection`, `MapFraming`, `PickerSettlePolicy`), and the views draw. No view
calls a repository, and the map asks the backend for nothing of its own. No `ProgressView` stands anywhere. A
sheet never presents another sheet. Motion that is not the user's own drag reads `\.motion`. An adaptive view
switches on `LayoutMode`, never on the device.

The directory's contract is in parts. Each part is whole by itself (Interface, Invariants, Side Effects,
Verification); read the part of the files you touch.

| Part | Files | What it holds |
|---|---|---|
| [`EGM-Explore.md`](EGM-Explore.md) | `EventListView`, `EventListView+Content`, `EventCard`, `EventCardList`, `EventFilterButton`, `EventFilterSheet`, `CreateButton` | The Explore screen in its two layouts, the list's column and its states, the one sheet slot, the "+", the cards, the filter's button and form |
| [`EGM-Map.md`](EGM-Map.md) | `EventsMapView`, `EventsMapHost`, `EventMapPanel`, `EventMapPanelPage`, `MapPanelChrome`, `MapPanelPagesLayout`, `MapPanelPagesRow`, `MapTapGesture`, `EventLocationMap` | Explore's map: pins and selection, the tap the app answers itself, the panel and its pages, and the map card of a detail |
| [`EGM-Detail.md`](EGM-Detail.md) | `EventDetailView`, `EventDetailForms`, `EventFactsCard`, `EventMenu`, `EventPeopleView`, `ParticipantRow`, `EventLoaderView` | An event's detail and its pinned bar, the people list and the host's Remove, the detail reached by id |
| [`EGM-Forms.md`](EGM-Forms.md) | `EditEventSheet`, `EventDraftSheet`, `EventDraftForm`, `EventDraftForm+Place`, `EventDetailsFields`, `EventPlayersFields`, `EventFinishTimeControl`, `HostingGroupRow`, `SkillLevelPicker`, `PriceAmountField`, `LocationPickerView`, `PlaceFields`, `PlaceNameField`, `PlaceDetailField`, `PlacePickerRow` | The host's edit form and the fields the creation wizard and other features' forms draw too: the pickers, the price, the place name with its suggestions, the map picker |
