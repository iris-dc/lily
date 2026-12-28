# Coaches: Models, part 4: session packs

Source: `lily/Features/Coaches/Models/` (the files named below). One part of the directory's contract; the head
and the index of the parts are in [`EGM.md`](EGM.md).

A pack is several sessions of one offer at one price: an agreement and a count. Money stays outside the app.
This part holds the pack an offer lists, the pack a person holds or asks for, the request, what both sides'
screens say of a pack, and the rows of the offer editor's packs. Nothing here asks the network; what a pack has
left is the backend's count.

## Interface

- `lily/Features/Coaches/Models/OfferPack.swift:OfferPack`: several sessions of one offer at one price, as a
  coach lists it on the offer: `sessions`, `price`.
  - On the offer: `lily/Features/Coaches/Models/OfferPack.swift:CoachOffer.listedPacks`, `priceOneByOne(of:)`,
    `saving(with:)`, `lists(_:)`, `hasValidPacks`.
  - In words: `lily/Features/Coaches/Models/PackFacts.swift:CoachOffer.savingPercentText(with:)`,
    `packRowLine(_:)`, `lily/Features/Coaches/Models/PackFacts.swift:OfferPack.termsLine`,
    `termsLine(sessions:price:)`,
    `lily/Features/Coaches/Models/CoachOffer+SavingText.swift:CoachOffer.savingText(percent:)`,
    `savingNote(percent:)`.
- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack`: the backend's `Pack`, decoded directly: several
  sessions of one offer that a person asked a coach for at one price; the id is the `clientPackId` the booker's
  device chose.
  - Wire fields: `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.id`, `coachId`, `coachName`,
    `bookerId`, `bookerName`, `bookerDeleted`, `offer`, `sessions`, `price`, `status`, `closedBy`, `used`,
    `remaining`, `createdAt`, `answeredAt`, `closedAt`.
  - Derived: `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.isBookerDeleted`, `shownBookerName`,
    `terms`, `canBook`, `endedAt`, `role(of:)`, `canAnswer(as:)`, `canWithdraw(as:)`, `canClose(as:)`,
    `counterpart(for:)`, `holds(_:)`, `listsBefore(_:_:)`,
    `lily/Features/Coaches/Models/SessionPack+Left.swift:SessionPack.leftShare`.
  - Copies the mock stores and answers:
    `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.init(id:coach:bookerId:bookerName:offer:pack:createdAt:)`,
    `approving(at:)`, `declining(at:)`, `cancelling(at:)`, `closing(by:at:)`, `finishing(at:)`,
    `counting(used:)`, `replacingUser(_:with:)`.
- `lily/Features/Coaches/Models/SessionPack.swift:PackOffer`: the offer a pack is of, as it stood at the
  request: `id`, `name`, `minutes`.
- `lily/Features/Coaches/Models/SessionPack.swift:PackStatus`: `pending`, `active`, `declined`, `cancelled`,
  `closed`, `unknown(String)`; a `WireNamedKind`.
- `lily/Features/Coaches/Models/PackRequest.swift:PackRequest`: one request for a pack, as its sheet fills it:
  `clientPackId`, `coachID`, `offer`, `pack`, `describes(_:)`; `Identifiable` by `clientPackId`.
- `lily/Features/Coaches/Models/PackQuestion.swift:PackQuestion`: what "My packs" asks before it writes:
  `close(SessionPack)` or `withdraw(SessionPack)`, with the four words of a `QuestionWording`.
- `lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing`: one pack as "My packs" lists it for the
  person who asked: `init(_:)`, `isWaiting`, `coachName`, `offerLine`, `offerLine(of:)`, `countLine`,
  `leftShare`, `waitingLine`, `offersBooking`, `offersClose`, `offersWithdraw`.
- `lily/Features/Coaches/Models/CoachingPacks.swift:CoachingPacks`: the packs asked of the coach as the Coaching
  pane lays them out: `requests`, `held`, `toAnswerCount`.
- `lily/Features/Coaches/Models/CoachingPacks.swift:CoachingPackRow`: one pack on the Coaching pane as its card
  words it: `client`, `offerLine`, `terms`, `left`.
- `lily/Features/Coaches/Models/PackFacts.swift:Booking.packLine(for:)` and `offerFact`: what a session taken
  from a pack says where its price would be told.
- `lily/Features/Coaches/Models/OfferPackDraft.swift:OfferPackDraft`: one pack as the offer's editor fills it:
  `id` (the row's, never on the wire), `sessions`, `priceText`; `Issue`.
  - On the offer's draft: `lily/Features/Coaches/Models/OfferPackDraft.swift:CoachOfferDraft.canAddPack`,
    `addPack()`, `removePack(id:)`, `amount(of:)`, `saving(with:)`, `issues(of:)`, `packIssues`, `storedPacks`,
    `packDrafts(of:locale:)`.
- `lily/Features/Coaches/Models/CoachOfferPackSummary.swift:CoachOfferPackSummary`: what one pack of an offer
  comes to, in the one line the coach's own screens say it in: `init(offer:pack:)`, `init(draft:pack:)`,
  `summaries(of:)`, `terms`, `line`.
- `lily/Features/Coaches/Models/CoachOfferPackSummary.swift:CoachOfferPackNote`: what stands under a pack's row
  in the editor: `summary` or `issue`;
  `lily/Features/Coaches/Models/CoachOfferPackSummary.swift:CoachOfferDraft.showsPacks`, `packsAreFull`,
  `packNote(under:)`, `packListIssue`.

## Invariants

### A pack on an offer

- `lily/Features/Coaches/Models/OfferPack.swift:CoachOffer.hasValidPacks` keeps the backend's rules: at most
  `AppConfig.Coaches.packsPerOffer` packs, only on an offer with a price, each with a count within
  `AppConfig.Coaches.packSessionsRange` that no other pack of the offer has, and a price in the offer's currency
  that is above nothing, acceptable as a price, and no more than its sessions one by one.
- `lily/Features/Coaches/Models/OfferPack.swift:CoachOffer.saving(with:)` is the whole percent saved, rounded
  down so it never promises more than it gives; `nil` under one percent and for an offer without a price.
- `lily/Features/Coaches/Models/OfferPack.swift:CoachOffer.lists(_:)` needs the pack exactly as listed, count
  and price: what a pack request agreed to.
- `lily/Features/Coaches/Models/PackFacts.swift:OfferPack.termsLine` is the one wording both sides read a pack's
  terms in ("5 sessions for €210"); the price keeps to one line.
- `lily/Features/Coaches/Models/PackFacts.swift:OfferPack.termsLine(sessions:price:)` says the part that is
  there where a backend sent one alone, and `nil` with neither.
- `lily/Features/Coaches/Models/CoachOffer+SavingText.swift:CoachOffer.savingText(percent:)` is the one wording
  of a saving, for the coach's lines and the ones a player reads.

### A pack a person holds

- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack` keeps the backend's key names and optionality;
  the offer, the count and the price are as they stood at the request, and no pack names a deleted coach.
- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.used` counts the sessions that are confirmed,
  whenever they are, or asked for and not yet started; one cancelled before its start is back at once;
  `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.remaining` is `sessions` less `used`, never below
  nothing.
- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.canBook` is an approved pack with a session left.
- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.canAnswer(as:)` is the coach of a pending request;
  `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.canWithdraw(as:)` the person who asked, of a
  pending request; `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.canClose(as:)` either side of an
  active pack. A side this build cannot name may do none.
- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.endedAt` is `nil` for a request that waits, a pack
  that runs and an unknown status; the answer's time for a declined request; the close's time for a withdrawn or
  closed one.
- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.closedBy` is absent for a pack the backend closed
  by itself because every session took place
  (`lily/Features/Coaches/Models/SessionPack.swift:SessionPack.finishing(at:)`).
- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.cancelling(at:)` is no answer: `answeredAt` stays
  absent.
- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.listsBefore(_:_:)` is the backend's order of a
  list: the newest request first, two of one instant by their ids.
- `lily/Features/Coaches/Models/SessionPack.swift:SessionPack.counterpart(for:)` is the person who asked for the
  coach, and the coach for anyone else.
- `lily/Features/Coaches/Models/SessionPack.swift:PackStatus` keeps a status a newer backend sends by name;
  nothing is offered for such a pack.
- `lily/Features/Coaches/Models/SessionPack+Left.swift:SessionPack.leftShare` stays between nothing and all,
  whatever the counts say.
- `lily/Features/Coaches/Models/PackRequest.swift:PackRequest.clientPackId` is chosen once and becomes the
  pack's id; `lily/Features/Coaches/Models/PackRequest.swift:PackRequest.describes(_:)` is how a replay is told
  from a reused id: the same id, coach, offer, session length and terms.

### What the screens say

- `lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing.init(_:)` lists a pack only while the person
  who asked can still take the request back or close the pack; one that ended, or stands in a way this build
  cannot name, is not listed.
- `lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing.countLine` is the pack's terms on a request,
  and what is left ("2 of 5 left", or that none is) on an approved pack;
  `lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing.leftShare` is `nil` on a request.
- `lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing.waitingLine` names the coach by the name they
  are called by.
- `lily/Features/Coaches/Models/CoachingPacks.swift:CoachingPacks.init(packs:)` takes the packs in the backend's
  order, newest first: `requests` are the ones the coach can still answer, the one that has waited longest
  first; `held` are the approved ones, those with nothing left included, because a session cancelled before its
  start goes back into its pack.
- `lily/Features/Coaches/Models/CoachingPacks.swift:CoachingPacks` names no moment: a pack request has no start
  that passes.
- `lily/Features/Coaches/Models/PackFacts.swift:Booking.packLine(for:)` is `nil` for a session asked for by
  itself; `lily/Features/Coaches/Models/PackFacts.swift:Booking.offerFact` leaves the price out for a session
  taken from a pack, the pack's line standing in its place.
- `lily/Features/Coaches/Models/PackQuestion.swift:PackQuestion` is identified by its pack's id.

### The editor's packs

- `lily/Features/Coaches/Models/OfferPackDraft.swift:OfferPackDraft` equals and hashes by its sessions and typed
  price alone; the row's `id` is no part of what the pack is, so an offer opened twice makes equal drafts.
- `lily/Features/Coaches/Models/OfferPackDraft.swift:CoachOfferDraft.canAddPack` needs an offer with a price and
  fewer than `AppConfig.Coaches.packsPerOffer` packs;
  `lily/Features/Coaches/Models/OfferPackDraft.swift:CoachOfferDraft.addPack()` gives the new row a count no
  other row has, the sizes of `AppConfig.Coaches.suggestedPackSessions` first.
- `lily/Features/Coaches/Models/OfferPackDraft.swift:CoachOfferDraft.issues(of:)` names a row's issues in the
  order the row shows its fields: the sessions (out of range, repeated by an earlier row), then the price
  (missing, unreadable, out of range, above the sessions one by one).
- `lily/Features/Coaches/Models/OfferPackDraft.swift:CoachOfferDraft.packIssues` names what is wrong with the
  list first (too many packs, packs on an offer typed as free), then each row's own, each issue once.
- `lily/Features/Coaches/Models/OfferPackDraft.swift:CoachOfferDraft.storedPacks` are the smallest first, each
  priced in the offer's currency; a row without a readable price is left out, which `packIssues` already names.
- `lily/Features/Coaches/Models/CoachOfferPackSummary.swift:CoachOfferPackSummary.init(draft:pack:)` is `nil`
  while the row's price is not an amount above nothing.
- `lily/Features/Coaches/Models/CoachOfferPackSummary.swift:CoachOfferDraft.packNote(under:)` shows the first
  rule the row breaks, else what the pack comes to.
- `lily/Features/Coaches/Models/CoachOfferPackSummary.swift:CoachOfferDraft.showsPacks` keeps rows left on an
  offer whose price is taken away on screen, to be removed.

## Side Effects

- None: no network, disk, log or navigation. The wording members read `AppBranding.Coaches.PlayerPacks`,
  `AppBranding.Coaches.CoachPacks` and `AppLocale`
  (`lily/Features/Coaches/Models/PackFacts.swift:CoachOffer.packRowLine(_:)`).

## Verification

Run `./scripts/ci.sh unit`. Suites under `lilyTests/Coaches/`: `OfferPackTests.swift`,
`OfferPackDraftTests.swift`, `CoachOfferPackSummaryTests.swift`, `PackCodingTests.swift`,
`SessionPackRulesTests.swift`, `SessionPackLineTests.swift`, `CoachingPacksTests.swift`,
`MyPacksViewModelTests.swift`, `MyPacksStaleCardTests.swift`, `PackRequestViewModelTests.swift`,
`PackRequestRepeatTests.swift`, `MockPackRulesTests.swift`, `MockPackBackendRulesTests.swift`,
`MockOfferPacksTests.swift`, `MockPackFixtureTests.swift`, `CoachProfileEditorPackTests.swift`.
