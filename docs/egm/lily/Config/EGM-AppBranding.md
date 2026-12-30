# Config: `AppBranding`

Source: `lily/Config/AppBranding.swift` and `lily/Config/AppBranding+*.swift` (62 files). Part of the directory's
contract; the index and the rules all parts share are in [EGM.md](EGM.md).

Every string the user reads: the product's name, each screen's titles, buttons, hints, empty states and
confirmations, and the sentences built from a count, a name or a date. Each is read through `localized(_:)`
(`lily/Core/Localization/Localized.swift`), so it comes back in the app's language; the English text is the catalog
key. Error copy is the one exception: it lives in `ErrorMessageMapper` (`lily/Core/Errors`), under the same rules.

`AppBranding` must never hold a `static let` over `localized(...)`, a literal that is not a key of
`lily/Localizable.xcstrings`, a number or a limit written into a sentence, or a string assembled from translated
fragments whose order a language may change.

## Interface

### The root file (`lily/Config/AppBranding.swift:AppBranding`)

- `name` (the product's name, not translated) and the one-word actions features alias (`done`, `remove`).
- `Events` (with `Filter` and `Create`): the copy shared by every event surface, the filter sheet and the event
  form.
- `Home`: the Home tab's guest, empty and failure copy.
- The landing's and the sign-in sheet's copy, the tab titles, the profile's titles and the shared states
  (`signInButtonTitle(for:)`, `signUpAgreement(terms:privacy:)`, `passwordHint(minimumLength:)`,
  `guestProfileTitle`, `signInAction`, `homeTitle`, `profileTitle`).

### The `+Area` files

Each extends `AppBranding` or one of its nested enums with one feature's copy.

| File | Holds |
|---|---|
| `AppBranding+Forms.swift`, `AppBranding+Fold.swift`, `AppBranding+Loading.swift`, `AppBranding+LineHolder.swift`, `AppBranding+Waits.swift` | What every screen shares: `Forms` (Close, Back, Cancel, Optional), `Fold` (a folding section's state for VoiceOver), `loading`, the line holder, and `Waits.tryAgain(after:)` (when to come back, with the wait rounded). |
| `AppBranding+Create.swift` | `Create`: the creation wizard's chrome: step titles and captions, the progress counter, Next, the discard confirmation, the type search. |
| `AppBranding+Capacity.swift`, `AppBranding+EventEditing.swift`, `AppBranding+EventRooms.swift`, `AppBranding+EventsMap.swift`, `AppBranding+FilterLine.swift`, `AppBranding+PlaceRow.swift` | More of `Events`: the player limit, the edit sheet, an event's chat room, the map's panel, the words of the section that says a filter is on, the place row. |
| `AppBranding+HomeSegments.swift` | `Home`: the segments, the create button per segment, the count line, the empty hints. |
| `AppBranding+Intro.swift` | `Intro`: the landing's headline pairs, the chat miniature's lines, the swipe hint. |
| `AppBranding+PasswordReset.swift` | `PasswordReset`: the way back into an account on the email form. |
| `AppBranding+Groups.swift`, `AppBranding+PendingInvites.swift` | `Groups` (with `Create` and `Invite`): the groups screens, the detail, the form, the invite sheet; the page of a group's unanswered invites. |
| `AppBranding+Chat.swift`, `AppBranding+Attachments.swift`, `AppBranding+ChatPins.swift`, `AppBranding+ChatPolls.swift`, `AppBranding+ChatTournaments.swift` | `Chat`: the composer, bubbles, system rows and menu; attachments and the viewer; pins; polls; the system rows of a tournament's room. |
| `AppBranding+GroupChats.swift` | `GroupChats` and `InviteLink`: the compose sheet, the people picker, the info screen, the invite link's sheets. |
| `AppBranding+Inbox.swift` | `Chats` and `Inbox`: the Chats tab and the inbox conversation. |
| `AppBranding+People.swift` | `People`: a person's profile and the rows that name people. |
| `AppBranding+Moderation.swift` | `Moderation`: reporting and blocking, and the two legal documents' names. |
| `AppBranding+Tournaments.swift`, `AppBranding+TournamentInvites.swift`, `AppBranding+TournamentResults.swift`, `AppBranding+TournamentRooms.swift` | `Tournaments`: lists, the detail, entries and the form; invites, the schedule and the outcome lines; the bracket, standings, matches and the match sheet; the chat of a started tournament: leaving it, coming back, the organiser's removal, the list of the people they removed and letting one back. |
| `AppBranding+Coaches.swift`, `AppBranding+CoachScreens.swift` | `Coaches`: what the data layer's types read (a booking's status, a review's tags); `Rating`; the root's segments, Find and its filter, a coach's page. |
| `AppBranding+CoachBooking.swift`, `AppBranding+RequestSent.swift`, `AppBranding+Session.swift`, `AppBranding+SessionCards.swift`, `AppBranding+SessionNotes.swift`, `AppBranding+SessionProposals.swift`, `AppBranding+NewTime.swift`, `AppBranding+BookingUpdates.swift` | Booking and sessions: the schedule page, the request sheet and what it turns into, My sessions, a session's page and the next session's card, the folded sections, notes, a new time, the chat rows that say what became of a session. |
| `AppBranding+Coaching.swift`, `AppBranding+CoachingToday.swift`, `AppBranding+CoachingRecent.swift`, `AppBranding+ApproveInvite.swift`, `AppBranding+CoachDoors.swift`, `AppBranding+CoachContact.swift`, `AppBranding+CoachReviews.swift` | The coach's own side: becoming a coach, offers, hours, the dashboard and the schedule editor; the invitation that goes with an approval; the ways into coaching; the area, venue, meeting point and share link; reviews and the notices about a booking. |
| `AppBranding+CoachPacks.swift`, `AppBranding+PlayerPacks.swift`, `AppBranding+PackUpdates.swift` | Session packs on the coach's side, on the booker's side, and in a conversation and the inbox. |
| `AppBranding+Profile.swift`, `AppBranding+Settings.swift`, `AppBranding+Notifications.swift`, `AppBranding+Interests.swift`, `AppBranding+Feedback.swift`, `AppBranding+Photos.swift` | The profile: the deleted account's tombstone, the delete flow, the display name, the bio (with the line a suspended account's editor shows, `About.suspendedFooter`), Activity; Settings; the Notifications screen; the interests; the contact form; a profile photo's and a coach's photos' pages. |
| `AppBranding+Premium.swift` | `Premium`: the offer, the plans, the welcome, the cards and the subscriber's mark. |
| `AppBranding+Legal.swift`, `AppBranding+Privacy.swift`, `AppBranding+PrivacyDetails.swift`, `AppBranding+Terms.swift` | `Legal` (the shape of a legal reading screen: `Section`, `Paragraph`), the privacy policy and the terms of use, one catalog key per heading and paragraph. |

## Invariants

- Every file's extensions are `nonisolated`, so copy is read from any isolation
  (`lily/Config/AppBranding.swift:AppBranding`).
- A translated string is a computed `static var` or a `static func`, evaluated at each read, so a change of
  language shows at the next render; `static let` holds only what is the same in every language (`name`,
  separators, glyphs, the line holder) (`lily/Config/AppBranding.swift:name`).
- The key is the English text. A sentence with a value is one key with `%lld` or `%@` in it, written as an
  interpolation inside `localized("...")`; a count has plural variations in the catalog
  (`lily/Config/AppBranding.swift:spotsLeft(_:)`).
- The same English word in another grammatical role gets a role key in parentheses with an explicit `en` value
  (`lily/Config/AppBranding.swift:anyAttendees`).
- A feature that shows a shared word aliases the shared member instead of declaring the key again, so each text
  is one key (`lily/Config/AppBranding.swift:done`).
- Copy that names a limit takes it as an argument or reads `AppConfig`; validation messages are built per issue
  (`lily/Config/AppBranding.swift:passwordHint(minimumLength:)`).
- A wait the backend names is said through `Waits.tryAgain(after:)`, rounded up to what a person plans by
  (`lily/Config/AppBranding+Waits.swift:tryAgain(after:)`).
- The legal texts are data: one catalog key per heading and paragraph; the terms and the privacy policy mirror the
  pages Laurel serves (`lily/Config/AppBranding+Legal.swift:Section`).
- The privacy policy is 7 sections, 20 paragraphs and 11 leads, and its English is the English of Laurel's
  `/privacy` page, sentence for sentence. "What we store" has eleven paragraphs, each with a lead (the account,
  what the user creates, coaching, Premium, photos, devices, statistics, feedback, moderation, position,
  technical logs); "Deleting your account" has four, the fourth saying what a deletion does to coaching and to
  a Premium subscription (`lily/Config/AppBranding+PrivacyDetails.swift:storage`,
  `lily/Config/AppBranding+PrivacyDetails.swift:deletion`).
- Both documents say who reads a chat, in the served pages' words: a moderator can, to keep the service safe, to
  help with a problem the person asks about or to meet a legal duty; each such read is on the audit log with the
  moderator and the reason; a chat message cannot be reported and no moderator removes one
  (`lily/Config/AppBranding+PrivacyDetails.swift:storage`, `lily/Config/AppBranding+Terms.swift:moderation`).
- The languages are en, ru, es, fr, uk, pl and pt; every key has a value in each.

## Side Effects

None beyond `localized(_:)` reading the string catalog in the app's current language.

## Verification

- `./scripts/ci.sh lint`: `scripts/l10n-check.py` requires every `localized("...")` literal to be a key of
  `lily/Localizable.xcstrings`, every key to be used, every language to hold a translated value, and a value's
  placeholders to agree with its key; `scripts/test_l10n_check.py` is its unittest.
- `./scripts/ci.sh unit`: `lilyTests/Config/AppBrandingTests.swift` (the sign-in title embeds the provider),
  `lilyTests/Config/GroupsConfigTests.swift` (form hints declared once, the group, chat and invite copy),
  `lilyTests/Localization/LocalizedCatalogTests.swift`, `lilyTests/Localization/PackPluralCatalogTests.swift` and
  `lilyTests/Localization/SessionAwaitedCatalogTests.swift` (catalog values and plurals in every language),
  `lilyTests/Profile/PrivacyConfigTests.swift`, `lilyTests/Profile/TermsConfigTests.swift` and
  `lilyTests/Profile/SettingsConfigTests.swift` (the legal texts' and Settings' keys resolve; the two documents'
  sentences on a moderator's read of a chat are pinned whole),
  `lilyTests/Errors/ErrorPopupDelayTests.swift` (every message in every language).
- `./scripts/ci.sh ui`: `lilyUITests/LilyLanguageTests.swift` (a language picked on Profile relabels the app at
  once). A native read of a new string in each language is a person's.
