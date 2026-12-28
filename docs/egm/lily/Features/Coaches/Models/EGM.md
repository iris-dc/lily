# Coaches: Models

Source: `lily/Features/Coaches/Models/`

The values of the Coaches feature: what the backend sends and takes (the coach, a booking, a pack, a review,
slots and the schedule, the request bodies), the drafts the forms fill, and the pure rules and wordings every
coaching screen shares (who may do what at a moment, the slot calendar, the week grid, the layouts of My
sessions and the Coaching pane). The directory's contract is in parts, one per sub-area the file names show;
each part is whole by itself, with its own Interface, Invariants, Side Effects and Verification. Read the part
of the files you touch.

This directory never asks the network, reads or writes the disk, logs, navigates or reads the clock: a rule that
depends on the moment takes `now`, and a wording that depends on the zone takes a calendar or a zone.

## Parts

- [`EGM-Coach.md`](EGM-Coach.md): the coach and its offers, the page's share and routes, Find's filter and its
  scales, reviews, photos, and every request body of the coaches' routes.
- [`EGM-Hours.md`](EGM-Hours.md): dates and times of day, a coach's hours, the slot rules (`SlotCalendar`), the
  slots and schedule answers, the week grid, the weeks a page of starts keeps, the schedule's pending edits.
- [`EGM-Bookings.md`](EGM-Bookings.md): a booking and its states, a proposed new time and the notes, the request
  and the review, the invitation an approval carries, a word on a booking and its questions, the session page's
  values, My sessions' and the Coaching pane's layouts.
- [`EGM-Packs.md`](EGM-Packs.md): a pack on an offer, a pack a person holds, the pack request, what both sides'
  screens say of a pack, the offer editor's pack rows.
- [`EGM-Setup.md`](EGM-Setup.md): the coach's draft and its area, one offer's and one rule's draft, the steps of
  the become-a-coach wizard.

## Interface

The types and members are listed in the parts. What holds for the directory as a whole:

- A wire type decodes the backend's shape directly, with the backend's key names:
  `lily/Features/Coaches/Models/Coach.swift:Coach`, `lily/Features/Coaches/Models/Booking.swift:Booking`,
  `lily/Features/Coaches/Models/SessionPack.swift:SessionPack`,
  `lily/Features/Coaches/Models/CoachReview.swift:CoachReview`,
  `lily/Features/Coaches/Models/CoachSlots.swift:CoachSlots`,
  `lily/Features/Coaches/Models/CoachSlots.swift:CoachSchedule`.
- A request body is an `Encodable` payload beside the model it is made from:
  `lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload` and its siblings.
- A page is pushed by a `Hashable` value:
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachDestination`,
  `lily/Features/Coaches/Models/SessionDestination.swift:SessionDestination`,
  `lily/Features/Coaches/Models/NewTimeDestination.swift:NewTimeDestination`.

## Invariants

- Every type is `nonisolated` and `Sendable`, so it can cross actors and be used from the test targets; the
  exceptions are `lily/Features/Coaches/Models/PendingCoachPhoto.swift:PendingCoachPhoto` (it carries a
  `UIImage`), `lily/Features/Coaches/Models/StartsOccasion.swift:StartsOccasion`, the main-actor
  `lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver`, and the two extensions of main-actor
  protocols (`lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileStore.profileRow`, the
  `WizardPresentable` conformance of `lily/Features/Coaches/Models/CoachesSheet.swift:CoachesSheet`).
- Wire types omit optionals, never send `null`, and read and write ISO-8601 instants; a date without a time is
  `yyyy-MM-dd` (`lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.wireText`) and a time of day `HH:mm`
  (`lily/Features/Coaches/Models/ClockTime.swift:ClockTime.wireText`).
- A kind a newer backend may extend is a `WireNamedKind` with `unknown(String)`:
  `lily/Features/Coaches/Models/Booking.swift:BookingStatus`,
  `lily/Features/Coaches/Models/Booking.swift:BookingRole`,
  `lily/Features/Coaches/Models/CoachReview.swift:ReviewTag`,
  `lily/Features/Coaches/Models/SessionPack.swift:PackStatus`. Nothing is offered for a booking or a pack whose
  status this build cannot name.
- A hand-written `init(from:)` only defaults a missing key: `about` and `photos` on
  `lily/Features/Coaches/Models/Coach.swift:Coach`, `packs` on
  `lily/Features/Coaches/Models/Coach.swift:CoachOffer`, `tags` on
  `lily/Features/Coaches/Models/CoachReview.swift:CoachReview`, every key of
  `lily/Features/Coaches/Models/PersistedCoachFilter.swift:PersistedCoachFilter`.
- Limits and numbers come from `AppConfig.Coaches` (and `AppConfig.Media` for photos); copy comes from
  `AppBranding`; no literal of either stands in a model.
- The mutating copies on `lily/Features/Coaches/Models/Coach.swift:Coach`,
  `lily/Features/Coaches/Models/Booking.swift:Booking` and
  `lily/Features/Coaches/Models/SessionPack.swift:SessionPack` (`approving`, `cancelling`,
  `read(by:now:sessionsTogether:)` and their like) are what the mock world stores and answers; they build the
  shapes the backend builds, and a rule that changes there changes here.
- A client-chosen id is a lower-case UUID from `lily/Features/Coaches/Models/Coach.swift:CoachOffer.newID()`: an
  offer's id, a booking's `clientBookingId`, a pack's `clientPackId`.

## Side Effects

- None. The one reference type, `lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver`, calls
  the closure it is made with.

## Verification

Run `./scripts/ci.sh unit`; the suites are named in each part, under `lilyTests/Coaches/`. `./scripts/ci.sh
lint` checks the copy the wording members read (`scripts/l10n-check.py`).
