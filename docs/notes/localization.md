# Languages and copy

> The seven languages, the catalog rules, the Russian register pass. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

- Seven languages (since 2026-10-03): English, Russian, Spanish, French, Ukrainian, Polish and Portuguese. The app follows the device's language (English when the device speaks none of them) and a Language row on Profile fixes one, applied at once without a relaunch; the backend's reminder push and Cognito's confirmation mail follow it too. See [Languages](#languages).

### Languages

The app ships in English (the source language and the fallback), Russian, Spanish, French, Ukrainian, Polish and Portuguese (`AppLanguage`; the codes are the `.lproj` folders: `en`, `ru`, `es`, `fr`, `uk`, `pl`, `pt`, so `pt-BR` and `pt-PT` devices both get Portuguese). Which one shows is decided in this order: the Language row on Profile when the user fixed one (a menu with "System" and every language naming itself, stored in `UserDefaults` under `AppConfig.Storage.Keys.languagePreference`), else the system's pick among the app's localizations (`Bundle.main.preferredLocalizations`, which honours the per-app language in iOS Settings), else English; the stored choice goes through `UserDefaultsChoiceStore<LanguagePreference>` (`Core/Preferences`, the one store behind the language and the currency choices: nothing stored or a value this build cannot read is the system choice, logged once by key). `AppLocale` reads `Locale.autoupdatingCurrent` per call, so a Region change in Settings reaches prices, distances and the Profile currency row without a relaunch. A pick applies at once: `LanguageStore` (`Core/Localization`, on `AppDependencies.language`) persists it, sets `AppLocale` and publishes the language, and `AppRootView` rebuilds the whole tree under `.id(language)` with `.environment(\.locale, ...)`, so every screen, the tab bar and every formatted date, distance and price relabel without a relaunch (the navigation stacks kept in `AppNavigation` survive; a screen's own `@State` restarts).

- **Every line of copy is read through `localized(_:)`** (`Core/Localization/Localized.swift`): `AppBranding` and `ErrorMessageMapper` hold `static var`s and functions, never `static let` strings, so a lookup happens at read time, in the language of that moment. The key is the English text (`localized("Sign in")`), so a language without the translation falls back to English, and a `String.LocalizationValue` interpolation (`localized("\(count) spots left")`) becomes the catalog's `%lld` or `%@` placeholder and picks the plural variant for its number in the language's rules (Russian, Ukrainian and Polish have one/few/many; the catalog carries them). `localized` reads the fixed language's `.lproj` through `Bundle(path:)` (the main bundle while the system chooses, so iOS applies the user's preferred languages) and formats with `AppLocale.locale`, the chosen language in the user's region (a Russian reader in the US keeps US units and the US calendar), because `String(localized:locale:)` alone does **not** switch the language and `String(format:)` evaluates plural categories with the locale it is given, not the lproj's. Model text (`EventType.displayName`, `SkillLevel.displayName`, the day chips, `Price.text`, road distances, file sizes) goes through the same `localized` / `AppLocale.locale`, and SwiftUI's own `Text(date, format:)` follows the environment locale.
- **The catalog** is `lily/Localizable.xcstrings` (one key per line of copy, translations as Xcode's String Catalog JSON; edit it in Xcode's catalog editor or by hand) plus `lily/InfoPlist.xcstrings` for the camera and location usage descriptions (and, from 2026-11-01, the photo-library-add one). The build compiles them into `<code>.lproj/Localizable.strings` + `.stringsdict` + `InfoPlist.strings`; `knownRegions` in the project file needs no edit. `scripts/l10n-check.py` (run by `ci.sh lint`, after its own unittest suite `scripts/test_l10n_check.py`) fails when a `localized("...")` literal in the code has no key, a key is no longer used, a language lacks a translation, or a translation's placeholders differ from the key's, and checks `InfoPlist.xcstrings` against the project file: every `INFOPLIST_KEY_NS…UsageDescription` the shipping configurations set (since 2026-11-01 Release and Staging, which the check also requires to set the same ones; Release alone before) must be a key translated into every language, `CFBundleDisplayName`/`CFBundleName` stay English by design, and a usage string only the Debug configuration sets (`NSLocalNetworkUsageDescription`) must not be in the catalog, because a development-only permission string must not ship; `LocalizedCatalogTests` checks the compiled bundles the same way and that the lookups answer in the right language and plural form. Adding copy: write `localized("The English text")`, add the key with six translations to the catalog, run the check; one `localized` declaration per key across `lily/Config`, a same-meaning repeat being a `static var` alias of it; two roles that share one English text get keys naming the role ("Message (verb)", "Any (price)") with an explicit `en` value. Adding a language: a case in `AppLanguage`, the translations for every key, the three usage strings (camera, location, photo library add; two before 2026-11-01).
- **Backend and mails.** The device registration (`PUT /api/me/devices`) carries `locale`, the language the app shows, and the reminder push is composed in it by Laurel (`i18n/push_<code>.properties`, English fallback); a language change re-registers the device (`AppRootView`'s sync key includes the language, and `LastDeviceRegistration` remembers the locale it sent). Sign-up and "Resend code" pass `clientMetadata: {locale}` to Cognito (`AmplifyCognitoClient`), which rose's Custom Message Lambda reads to mail the confirmation code in that language.
- **Launch arguments.** `-app-language <code>` shows the app in a language for one run without storing the choice (screenshots of every language without a tap on Profile; an unknown code is ignored with a warning); `-reset-session` also forgets the stored language, so every UI test starts in the simulator's language. `-hold-popups` keeps every error popup up until it is dismissed instead of letting it fade after four seconds, for UI tests on a runner too slow to catch it (`LilySignInTests`, `LilyStateTests`). `-freeze-aurora` keeps the aurora on its first frame, as Reduce Motion does: its 30 fps redraw keeps the simulator's compositor at two fifths of a core on a Mac and starved the GitHub runner, which renders in software; every UI test launches with it. `LilyLanguageTests` picks Russian on Profile and checks the screen and the tab bar relabel, then goes back to English.
- **Translations** were written in one pass with the feature (2026-10-03) and should be read by native speakers before launch; the Russian catalog had that read on 2026-10-15 (a native-register pass that rewrote 117 Russian values, 108 of them strings the previous release carried, into neutral, idiomatic Russian: lowercase вы, вы-imperatives, «чат» for a direct conversation, «Мест нет» for every "full", singular bracket stages); the other six languages are still waiting for theirs. The terms are consistent per language (a "game" is игра / partido / match / гра / gra / jogo, a "spot" место / plaza / place / місце / miejsce / vaga), Russian and Ukrainian address the user as вы, French as vous, Spanish and Polish informally, Portuguese is neutral between the two varieties. A key that serves two roles with different grammar gets a role key with an explicit English value (`Message (verb)`, `Any (price)`, `Not allowed (draws)`).

## Dated notes

- **Languages (2026-10-03; en, ru, es, fr, uk, pl, pt).** `Core/Localization`: `AppLanguage` (codes = `.lproj` names; `systemChoice(preferredLocalizations:)` over `Bundle.main.preferredLocalizations`, fallback English; `init(localization:)` drops the region, so `pt-BR` is Portuguese), `LanguagePreference` (`.system` / `.fixed`, stored as `system` or the code under `AppConfig.Storage.Keys.languagePreference` through `LanguagePreferenceStore` / `UserDefaultsLanguagePreferenceStore` (removed 2026-10-14: `UserDefaultsChoiceStore<LanguagePreference>`)), `AppLocale` (a `Mutex`-guarded process-wide `Context`: the `.lproj` path copy is read from and the locale formats and plural rules follow, `Context.locale(for:)` = the language with everything else of `Locale.current` kept, so the region's units and calendar stay), `localized(_ key: String.LocalizationValue)` (**the one lookup**: `String(localized: key, bundle: context.bundle, locale: context.locale)`) and `LanguageStore` (`@Observable`; `preference`, `language`, `locale`, `select(_:)`; the `apply` closure defaults to `AppLocale.set` and the tests inject a spy, so no test mutates the global; `AppDependencies.makeLanguageStore(arguments:defaults:logger:apply:)` in `App/AppDependencies+Localization.swift` is internal for the same reason). **Every `AppBranding`/`ErrorMessageMapper` string is a `static var` or a function over `localized(...)`**, never a `static let` (a `let` would freeze the first language); keys are the English text, interpolations become `%lld` (Int) / `%@` (String) and the catalog's plural variations pick the form (`localized("\(count) spots left")`); two-argument strings avoid verb agreement in ru/uk/pl ("Участников: %lld из %lld") because a positional plural would need `substitutions`, which nothing here uses; a translation that reorders arguments writes `%1$@`/`%2$@` (ru "Новая игра от %1$@: %2$@"); `InboxItemRow` bolds the invite's names by formatting two markers (`\u{FFFC}1`, `\u{FFFC}2`) and replacing them in the `AttributedString`, so any order works. **Measured on the simulator (2026-10-03):** `String(localized:locale:)` does **not** switch the lproj (it formats only), `LocalizedStringResource(locale:)` and a `Bundle(path: <code>.lproj)` do; `String(format:)` and `String(localized:bundle:)` evaluate plural categories with the *locale argument* (`String(format:locale:)`, `String(localized:bundle:locale:)`), not the lproj's language, so a bundle without the locale gave "2 мест" (en rules) and with it "2 места"; `Bundle.main.localizations` lists every catalog language without a `knownRegions` edit. `AppRootView` puts `.id(language.language)` and `.environment(\.locale, language.locale)` on its root `Group` (copy lands in views as plain strings, so a new language needs the tree rebuilt; `AppNavigation`'s paths survive, view `@State` restarts) and the sync `SyncKey` carries the language so `PushCoordinator.sync()` re-registers the device (`DeviceRegistrationPayload.locale`, `LastDeviceRegistration.locale: String?` for stored rows without one, `languageCode` closure injected; Laurel stores it and renders the reminder per device language from `i18n/push_<code>.properties`); `CognitoClient.signUp/resendCode(..., languageCode:)` send `clientMetadata[locale]` (`AppConfig.Cognito.localeMetadataKey`) for rose's Custom Message Lambda; `AuthProvider.Kind.email`'s display name is localized, the brands are not. Formatting sites that read `Locale.current` now read `AppLocale.locale` (`ChatDayLabel`, `InboxItem+Caption` when the calendar has no locale, `Measurement+Road`, `Price.text/symbol/parseAmount` defaults, `FileCardInfo.sizeText`, `EventPreviewCard` (removed by 2026-12-04)); `EventDetailView` formats its date through `Text(date, format:)` so the environment locale applies. `LanguageRow` (`Features/Profile/Views`) is a `GlassCard` with a `Picker(. (superseded 2026-10-26: the card opens a popover of choices, `profile-and-feedback.md`)menu)` (`profile-language`; options "System" + `nativeName`s, a `Text(verbatim:)` each); the `.menu` picker is a button in XCUITest and its items are `app.buttons["Русский"]`. Launch: `-app-language <code>` (transient, never stored: `LanguageStore(launchChoice:)`; a code the app does not ship is a warning under `.localization` and the system choice), `-reset-session` also clears the stored choice (so UI tests start in the simulator's language). The catalogs are **hand-maintained JSON** (`lily/Localizable.xcstrings`, `lily/InfoPlist.xcstrings`; about 600 keys, no `extractionState`, plural keys as top-level `variations.plural`); `xcodebuild` did not rewrite them during builds, Xcode's editor may; `scripts/l10n-check.py` (in `ci.sh lint`) extracts `localized("...")` and the multi-line `localized("""..."""` form (a `\` joins lines, used where a literal would pass SwiftLint's 160 columns), matches each against exactly one key with `\(...)` as a placeholder wildcard, and requires every key used, every language present and the placeholders equal; `LocalizedCatalogTests` reads the compiled `.strings`/`.stringsdict` of every `.lproj` from `Bundle.main` (the unit tests are hosted in the app) and pins ru/pl plural forms and the English one-forms. A key may carry an explicit `en` value when two roles share one English text and need different translations (`Message (verb)`, the profile's button, beside the composer's noun `Message`; `Any (price)`, the price field's placeholder, beside the distance menu's `Any`): the key names the role, the `en` localization is what English shows, and `LocalizedCatalogTests` pins both; every other key stays the English text itself. Tests: `AppLanguageTests` (+ `LanguagePreferenceTests`, `AppLocaleContextTests` in the same file), `LanguageStoreTests`, `LocalizedCatalogTests`, `AppDependenciesLanguageTests`, the language cases in `PushCoordinatorTests`, `PushModelsTests` and `CognitoAuthServiceTests`; UI: `LilyLanguageTests`. Screenshots of landing, Explore, detail, filter panel, Profile and Home in all seven languages were judged (2026-10-03): nothing clipped; the filter panel's Level menu value wraps to two lines in ru/pl ("Любой уровень"), accepted. The translations were written by the agent in one pass and need a native read before launch. The first full `ci.sh all` after the change failed three UI tests under load (two on `Multiple matching elements` for the Chats tab button right after a sign-in, one on the sign-in popup's hittability), none of them touching the language; all three passed alone and the complete UI suite passed on a rerun (918 s against 1405 s), so treat that pattern as a load flake before suspecting the root view's `.id`.
- **Russian copy pass (2026-10-15, on the user's request: "more neutral and close to how native speakers would say it", with "Вы просматриваете как гость" -> "Вы авторизованы как гость" as the example; the user wrote "авторизированы", the catalog carries the standard spelling).** The whole Russian catalog went through a Workflow of six native-writer agents (about 100 strings each, reading the call sites under `lily/Config` for context) and six independent reviewers; 117 Russian values were rewritten (108 of them strings the previous commit already carried, the other nine among the intro keys written the same day), the rest were judged native already. The rules that came out of it, for the next string: **the Russian register is neutral formal (lowercase вы, вы-imperatives: Войдите, Нажмите, Смахните), never ты**, which the intro slides had used; a direct conversation is a «чат» (never «беседа», which Russian messengers use for a group chat) and the row caption is «Личная переписка» (agrees with «Активна сегодня»); counts under bars are «Участников: N» (the «%lld joined» plural is invariant now); «Мест нет» / «Мест в группе нет» / «Мест в команде нет» / «Мест в турнире нет» for every "full"; bracket stages are singular («Четвертьфинал», «Полуфинал», «Финал»), a bye is «Без соперника», a walkover «Техническая победа: %@», a reported result «Ожидает подтверждения», a scheduled match «Назначен»; Discover is «Поиск» / «Поиск групп» / «Все турниры»; «Назначить администратором» / «Снять права администратора» while the role badge stays «Админ». **A key shared by two roles with different grammar gets a role key**: `AppBranding.Tournaments.Create.drawsNotAllowed` is `localized("Not allowed (draws)")` (en "Not allowed", ru «Не разрешены» pairing with «Разрешены», plural adjectives in es/fr/uk/pl/pt too), because the bare "Not allowed" is the group permission error's title («Недостаточно прав») and one word fit neither place in any language; `LocalizedCatalogTests.aRoleKeyShowsItsEnglishValueAndItsOwnTranslation` pins it with the other two role keys. The reviewers flagged, unchanged: the Ban family («Заблокировать» / «Заблокированные» / «Разблокировать») reads like the personal Block (an «Исключить из группы» / «Исключённые» rename is a product call); «Round of %lld» receives the entry count and reads «Раунд с %lld участниками» (passing entries / 2 would allow the native «1/%lld финала»). UI: `LilyLanguageTests` asserts the new guest title. The other six languages were not reviewed this way yet.
- **Game to event, all languages (2026-10-18).** The 36 renamed keys (see `events.md`) carry new translations in the six languages, written in this session without a native reviewer: ru событие, uk подія, es evento, fr événement, pl wydarzenie, pt evento, with the surrounding grammar adjusted ("Nouvel événement", "l’événement", "Pas encore d’événement", "wydarzeń"). Two keys whose English never said game were retranslated (four values) because their translation did: `%@ created %@` in ru, uk and pl ("Новое событие от %1$@: %2$@"), and "You're already in" in pl ("Już jesteś na liście" for "w grze"). The location permission string moved with them in `InfoPlist.xcstrings`. A native read of the six languages is still owed, as for everything but the Russian pass.
- **A language change rebuilds the tabs' trees, not the bar (2026-10-26, on the user's "when I change the language the menu closes abruptly, like reloaded, the tab bar's red pointer slides from the left to Profile, and the tab icons turn bold until I tap the tab").** `AppRootView` put `.id(language)` on the whole tree, `MainTabView` included, so a pick recreated the `TabView`: a fresh iOS 26 bar slides its indicator in from the first tab, draws its glyphs at its own weight until a tab is tapped (the light outline comes from a `UIImage` symbol configuration the bar honours on the next selection), and the Profile menu vanished with the old tree instead of closing. Now each tab's content carries `.id(language)` inside `MainTabView` (its body reads the store, so the titles re-render in place), the landing keeps its own `.id`, and `LanguageRow` selected inside `withAnimation(.smooth(duration: normal))`, so the Profile screen crossfaded into the new language while the menu closed on its own curve (superseded later the same day, below: no animation, Profile relabels in place). Verified on an iPhone 17 Pro simulator by a recording of English → Russian → English judged frame by frame by a subagent: the menu's items and glass fade out over four frames, the bar's selection pill stays at its place (its edge eases 3 pt for the wider «Профиль»), the glyph strokes measure the same 1.33 pt in every screenshot, and both languages are superimposed for about 330 ms of crossfade; the screenshot after the way back is byte-identical to the one before. One trace was left: for about five frames the Language card was blank, since the menu's source view stayed hidden until the dismissal ended and the new tree's card was still fading in; and the crossfade itself dimmed the whole screen by about a quarter for a dozen frames with a one-frame step back (the user: "the button jumps and blinks a bit"). So Profile, where the language is picked, is no longer rebuilt: `MainTabView` hands it the language as a plain input (`ProfileView.language`), a changed input re-runs its body in place, and every row reads its copy afresh from there (`LanguageRow` observes the store, `CurrencyRow` reads `\.locale` to name the currencies, the guest prompt's message changes with the body; `FeedbackRow`, whose only input is a closure, which SwiftUI does not count as a change, kept the old language on the recording and takes the language as its `.id`). `LilyLanguageTests` also checks the Currency and Contact cards' titles in Russian, the rows that go stale if a Profile row neither reads its copy in body nor takes the language as its identity. The cards' own control moved from a `Menu` to a popover the same day (`profile-and-feedback.md`); see the same date in `shell-and-navigation.md` for the bar.
- **Polish name strings (2026-11-01, pre-commit review).** "Your name" and "Keep your name under %lld characters" used *imię* (a first name) while the rest of the Profile sheet says *nazwa*; now "Twoja nazwa" and "Nazwa może mieć najwyżej %lld znak / znaki / znaków" (the plural categories' grammar kept). Edited through the `json` round trip; the catalog stays byte-stable.
- **Three configurations in the InfoPlist check (2026-11-01, deep-review finding L109; integration review 2026-11-02: `parity_problems` reads the pair from `SHIPPING_CONFIGURATIONS` instead of naming Release and Staging itself).** `scripts/l10n-check.py`'s pbxproj regex closed a block only on `name = (Debug|Release)`, so every Staging block (added 2026-10-24) was swallowed into the next Debug one and the last was never read: Staging's usage descriptions counted as Debug's. Now every block closes at its own name (`name = (\w+);`), `usage_keys` answers `{configuration: keys}`, Release and Staging are the shipping configurations whose usage descriptions must be in the catalog, Debug alone is development, and Staging must set exactly Release's usage descriptions (it is Release's build for the phone; a key in one and not the other fails lint, `parity_problems`). The catalog gained `NSPhotoLibraryAddUsageDescription` in the seven languages (the translations await a native read like the catalog's others). Fixtures in `test_l10n_check.py` (`UsageKeysTests`, `InfoPlistProblemsTests`, 33 tests).
- **Plural forms for the constant-count hints (2026-11-01, deep-review findings L558 and L559).** "Give the team a name of at least %lld characters", "Give the tournament a name of at least %lld characters", "Keep the team name under %lld characters" and "You can run at most %lld open tournaments. Finish or cancel one first." carry one/few/many/other in ru, uk and pl like their siblings (the two Ukrainian at-least values were wrong on the device: 2 and 3 take "символи", the flat value said "символів"; the Polish "o długości co najmniej N znaków" is genitive and was right; the other two were right for today's 40 and 10 and are now safe against a changed constant). Four multi-argument keys stay flat on purpose, because a positional plural needs `substitutions`, which nothing in the catalog uses and `scripts/l10n-check.py` does not walk: "Between %lld and %lld entries" (64 and 12, `AppConfig.Tournaments.entriesRange` and `maxEntriesRoundRobin`), "Between %lld and %lld players" (200, `AppConfig.Events.Creation.capacityRange`), "Between %lld and %lld players per team" (11, `teamSizeRange`) and "Pictures can be up to %lld MB, videos up to %lld MB and %lld minutes, files up to %lld MB." (3 minutes, `AppConfig.Chat.Attachments.videoMaxDurationSeconds / 60`); they read right because "от/від/od … до/do" and "до N минут/хвилин/minut" put the noun after the last number in the genitive, which holds for every value except 1 and, in ru/uk, 21/31/… (n % 10 == 1 && n % 100 != 11). `LocalizedCatalogTests.theRangeHintsKeepTheGenitiveForTheConstantsTheyShow` fails before such a limit ships; `theNameAndTournamentLimitHintsAgreeWithTheirCounts` pins the uk, pl and ru forms. The catalog was edited with the json round trip (indent 2, `ensure_ascii=False`, no sorting, trailing newline), replacing each flat `stringUnit` in place so the key order and the byte-stable round trip hold.
- **es, fr and pt one/other for the four re-pluralised keys, and four new error strings (2026-11-02, wave 3 of the 2026-10-31 review).** "Give the team a name of at least %lld characters", "Give the tournament a name of at least %lld characters", "Keep the team name under %lld characters" and "You can run at most %lld open tournaments. Finish or cancel one first." had one/few/many/other in ru, uk and pl since 2026-11-01 and a flat unit in es, fr and pt while their siblings carried one/other there; they carry one/other now (es "carácter" / "caracteres", "torneo abierto" / "torneos abiertos" with "Termina o cancela uno primero" in both; fr "caractère" / "caractères", "tournoi ouvert. Terminez-le ou annulez-le d'abord." / "tournois ouverts. Terminez-en ou annulez-en un d'abord."; pt "caractere" / "caracteres", "torneio aberto. Conclua-o ou cancele-o primeiro." / "torneios abertos. Conclua ou cancele um primeiro."), each string keeping its own apostrophe form (the team and tournament keys use the straight apostrophe the 2026-11-01 pass wrote, the group key the typographic one). New keys in all six languages for the two errors of `auth-and-backend.md` 2026-11-02: "Couldn't send that" / "It's larger than the server accepts." (a 413) and "Can't invite more people" / "This tournament has invited as many people as it can." (`INVITE_LIMIT`). The catalog is byte-stable under the Python round trip and `l10n-check.py` passes.
- **2026-11-02 (wave 4 of the 2026-10-31 review).** Four keys left the catalog with the copy nobody showed: "Report", "Questions? Write to %@", "Sign-in cancelled", "No worries. You can try again whenever you like.". The form hints shared by the event, group and tournament forms and the feedback sheet are declared once in `AppBranding.Forms` (`nameTooLong`, `descriptionTooLong`, `placeNameMissing`, `placeNameTooLong`, `startTooSoon`, `tooLong`) and `Feedback.kindContact` aliases `Chat.Polls.question`, so the one-declaration-per-key rule holds inside the `message(for:)` switches too (`GroupsConfigTests.formHintsAreDeclaredOnce`).
- **The l10n check scans `Localized.swift` too (2026-11-02, wave 4 of the 2026-10-31 review).** `scripts/l10n-check.py` scans every Swift file under `lily/`, `Localized.swift` included; the skip it carried since 2026-10-03 matched nothing (the file declares `localized(_:)` and never calls it with a literal).
- **The in-app privacy policy's 33 keys (2026-11-08, owner correction).** `AppBranding.Privacy` renders Settings →
  Privacy policy from the catalog: seven section titles, eight bold leads, sixteen paragraph bodies, the date line and
  the "This policy is also available at %@." footer, mirroring Laurel's `/privacy` page. The long paragraphs use the
  multi-line `localized("""...""")` form with `\` joins; the keys were appended through the byte-stable json round
  trip, and the ru, es, fr, uk, pl and pt values were written in this session against the catalog's existing
  terminology (аккаунт/акаунт, the tombstone «Удалённый пользователь» and its siblings quoted exactly, gender-neutral
  Polish phrasing) — the native read joins the recorded debt. `PrivacyConfigTests.everyKeyResolvesInEveryLanguage`
  fails on a key any language lacks.
- **The in-app terms' 11 keys, and two privacy keys deleted (2026-11-08, owner decision).** `AppBranding.Terms`
  renders Settings → Terms of use from the catalog: five section titles and six paragraph bodies (the "Changes"
  heading is shared with the policy through `AppBranding.Legal.changesTitle`, one declaration), mirroring Laurel's
  `/terms` page minus its version stamp. The privacy date line ("Last updated 8 November 2026.") and footer ("This
  policy is also available at %@.") left the catalog with the screen's date line and footer (owner decision). The
  ru, es, fr, uk, pl and pt values were written in this session against the catalog's existing terminology (the
  deletion and tombstone sentences carried over from the privacy keys; «Настройки» → «Удалить аккаунт» and its
  siblings quoted exactly); the native read joins the recorded debt.
  `TermsConfigTests.everyKeyResolvesInEveryLanguage` fails on a key any language lacks; the catalog stays
  byte-stable under the json round trip.
- **Terms-gate removal keys (2026-11-08).** Removed with the sheet: "Before you join in", the zero-tolerance sheet
  message, "I agree" and "Support", and the `TERMS_REQUIRED` popup's two lines ("Please accept the updated terms" /
  "Accept the terms of use to continue."). The refusal, which laurel retired, stays decoded with transitional copy —
  new key "The terms of use changed" over the existing retry body — because every error owes copy of its own
  (`everyErrorHasCopy`); the new title's six translations join the native-read debt. Reworded: the privacy "Changes" paragraph (old key deleted; the agreement-by-use
  sentence added in the seven languages, mirrored on laurel's page). New: the sign-up footnote "By creating an account
  you agree to the %@ and %@." (`AppBranding.signUpAgreement`, the two document names interpolated so each language
  orders the sentence its own way). The six translations are machine-written like the other recent keys — the native
  read stays owed — and ru/uk/pl take the interpolated document names in their catalog (nominative) form mid-sentence,
  flagged for that read.

- 2026-11-09: `SWIFT_EMIT_LOC_STRINGS` turned off on the app target's three configurations (it was YES; the test targets already had NO). With it on, building from the Xcode GUI re-extracts strings and rewrites `Localizable.xcstrings` - harmless on this Mac (command-line builds never write back) but it dirtied the catalog on the other Mac after every Staging build, so every later `git pull` refused to merge. The catalogs are hand-maintained and read through `localized()`, which the extractor cannot see, so extraction only ever produced noise. Evidence: the other Mac's recurring "local changes to lily/Localizable.xcstrings would be overwritten by merge".

- 2026-11-10: the "Step %lld of %lld" plural variations (the creation wizard's step counter) were flattened to plain
  string units in all six localizations. The values were identical across every plural category by design — "Step N
  of M" inflects in none of the seven languages — and xcstringstool cannot infer the pivot argument with `%lld` in
  two positions, so every build warned "Cannot reliably infer argument number for plural variation" once per
  language, breaking the zero-`/lily/`-warnings gate. Plain units say the same thing with no warning; the byte-stable
  JSON round trip was proven before the edit and `scripts/l10n-check.py` stayed green.

- 2026-11-11: the creation wizard's third design round. Removed: "What are you creating?" (the kind page left) and
  the six semicolon captions the round rewrote. Added, in all seven languages: 14 event-type names (Squash …
  Hockey), 13 caption sentences (every step title now carries one; plain sentences, no jargon, no semicolons), the
  finish-time copy ("Finish time", "Add a finish time", "Remove the finish time", "Set the finish time after the
  start", "Until %@") and "Search types". Net +27 keys (751 → 778), appended with the byte-stable round trip proven
  before and after the edit; the translations are machine-written like the other recent keys — the native read
  stays owed.

- **"Optional" marker key (2026-11-11).** One new key, "Optional", behind `AppBranding.Forms.optional` for the
  optional-field marker (`OptionalMarker`): ru «Необязательно», es «Opcional», fr «Facultatif», uk «Необов’язково»,
  pl «Opcjonalnie», pt «Opcional». Appended with the byte-stable json round trip proven before and after the edit
  (778 → 779 keys); `l10n-check.py` green.
- **Round-5 place keys (2026-11-12).** Removed "A place name or a spot on the map is enough." (the rule it stated
  is gone); added, in all seven languages: "Pick a suggested place or set the spot on the map" (the `placeNotChosen`
  refusal), the same sentence with a period (the reworded `whereHint` footer and wizard place caption), "Or set the
  spot on the map" (the map row's label before anything is chosen) and "Apartment, floor or entrance" (the optional
  detail line under the address). Net +3 keys (779 → 782), with the byte-stable json round trip proven after the
  edit; machine-written like the other recent keys — the native read stays owed.
- **Segmented Home copy (2026-11-14).** The Home tab's segmented redesign re-keys its copy: +10 keys (7 flat + 3
  plural), −6, 782 → 786. New flat keys, in all seven languages: "Section" (the picker's VoiceOver label), "Create an
  event" / "Create a tournament" / "Create a group" — the offer buttons get their own keys because the English
  texts differ from the wizard submit keys ("Create event" / "Create tournament" / "Create group", and keys are
  the English text); in French the tournament and group submits say "Créer le ..." where the offers take the
  indefinite article (Créer un tournoi / un groupe), while "Create event" is already "Créer un événement",
  identical to the new offer key's value —
  "No groups yet" (modelled on "No events yet"), "Tournaments you enter or organise will appear here." (the style
  sibling of "Events you join or host will appear here.") and "Find a group on Explore, or create your own." (its
  translations start from the removed combined key's). New plural keys "%lld events", "%lld tournaments" and
  "%lld groups" in the "%lld members" shape (en/es/fr/pt one+other, ru/uk/pl one/few/many/other), replacing
  hand-rolled `count == 1` branches in `AppBranding+HomeSegments.swift` that were wrong for ru/uk 21/31/41. Removed
  with their orphaned members (`AppBranding.Home.groupsSection`, `gamesSection`, `noGroups`, `emptyMessage`,
  `exploreAction`, `loadFailedTitle`; `AppBranding.Tournaments.mineSection`): "Your groups", "Your events",
  "No groups yet. Find one on Explore, or create your own.", "Events you join or host and groups you belong to
  appear here.", "Couldn't load your groups and events", "Your tournaments". "Nothing here yet" stays with its one
  literal moved to `AppBranding.Inbox.emptyTitle` (`Home.emptyTitle` deleted). The segments reuse the existing keys
  "Events", "Tournaments" and "Groups" and the empty titles "No events yet" / "No tournaments yet" — the same
  grammatical role (nominative-plural nouns, empty-state titles) in all seven languages, so no role keys. Appended
  with the byte-stable json round trip proven before and after the edit; the new translations are machine-written
  like the other recent keys — the native read stays owed.
- 2026-11-15 — The event-chats slice adds 7 keys (786 → 793): the event loader's "This event is no longer available"
  and "Couldn't load event", and the event-invite refusals — "This event has already started" with "Invites can only
  be sent before the start.", "They're already in this event", "Join the event first, or ask the host to send the
  invite.", "This event has invited as many people as it can." (the titles "No invite needed.", "Only players can
  invite" and "Can't invite more people" are reused). All seven languages, translations matched to their tournament
  and group siblings; appended at the catalog's tail (the file is not key-sorted), with the byte-stable json round
  trip proven before and after. Machine-written like the recent keys — the native read stays owed. The action row,
  the invite sheet, the room caption and the invite card reuse existing keys.
- 2026-11-17 — The missing-room remap adds 2 body keys (793 → 795): "The chat isn't available for this event."
  and "The chat isn't available for this tournament." (the title reuses "Chat unavailable"). Worded without a promise
  of arrival — the group 404 also covers a private room the caller is not in, so no "yet" in any language; the first
  wording's "yet" keys were replaced the same day, before the commit. All seven languages, registers matched to the
  chat and loader siblings (fr "discussion", pt "conversa"); appended at the catalog's tail with the byte-stable json
  round trip proven before and after. Machine-written — the native read stays owed.

- 2026-11-23: `STRING_CATALOG_GENERATE_SYMBOLS` is off in the app target's three configurations (it was on;
  the test targets already said no). With it on, an Xcode-GUI build session rewrote the hand-maintained
  `lily/Localizable.xcstrings` wholesale — a 50,609-line reformat plus auto-added bare `%@` keys that fail
  `l10n-check.py` — even though `SWIFT_EMIT_LOC_STRINGS` has been off everywhere since the 7c8bbc0 fix; command-line
  builds never wrote back (probed). Nothing uses the generated symbols: every string is read through `localized(...)`,
  so the setting only ever produced the regeneration. If a GUI build still dirties the catalog after this, discard
  that diff (a backup of the 2026-11-22 regeneration sits in the badge evidence folder as
  `fix13-revert/xcode-regenerated-catalog.patch`) and investigate the editor's own catalog-sync behaviour next.
- 2026-11-27 — Six new keys for the detail redesign (People, About, Hosting, Going, Organised by, Nobody has joined yet), machine-translated into all six languages; a native read is owed. "Hosted by %@", "Run by %@" and "Organised by %@" left the catalog with their last users.
- 2026-11-28 — Three more keys for the one-row People card ("Hosted by %@" and "Organised by %@" back with their pre-redesign translations, "%lld going" new with plural variations in all six languages); the native read owed since 2026-11-27 covers these too.
- 2026-12-03 — Two new keys for the eye in the sign-in form's password field, "Show password" and "Hide password" (`AppBranding.showPasswordAction` / `hidePasswordAction`, what VoiceOver reads in place of the glyph), in all six languages (ru "Показать пароль" / "Скрыть пароль", es "Mostrar contraseña" / "Ocultar contraseña", fr "Afficher le mot de passe" / "Masquer le mot de passe", uk "Показати пароль" / "Приховати пароль", pl "Pokaż hasło" / "Ukryj hasło", pt "Mostrar senha" / "Ocultar senha"); no key left the catalog; the native read owed since 2026-11-27 covers these too.
- 2026-12-07 — **The coaches feature's 219 keys (891 → 1,110).** Counted, not copied: the catalog on `staging`
  holds 891 keys and the tree's 1,110; 219 are new, no key left and no earlier key's translations changed.
  `lily/InfoPlist.xcstrings` is untouched (the feature asks for no new permission). By slice, as each recorded
  its own in `coaches.md`: 45 (the data layer: errors, a booking's status, a review's tags), 37 (the tab, Find,
  the filter, a coach's page), 30 (booking and My sessions), 74 (the coach's side), 30 (reviews and booking
  notices) and 3 from the review fixes ("Called off (sessions)", "No coach here lists prices in %@", "Show %@").
  All 219 stand at the catalog's tail and every one carries a value in ru, es, fr, uk, pl and pt, checked key by
  key over the catalog's JSON; English is the key itself for 196 of them. Five are plural keys with variations
  in all seven languages (one/other in en, es, fr and pt; one/few/many/other in ru, uk and pl): "Show %lld
  coaches", "%lld reviews", "See all %lld reviews", "%lld sessions this week" and "%lld stars"; the first of them
  says the same in every Slavic category on purpose, the count after a colon ("Показать тренеров: %lld", "Pokaż
  trenerów: %lld"). The file is still reproduced byte for byte by the json round trip.
  **Role keys with an explicit `en` value, eighteen.** A booking's standing, where a session takes another
  gender than an invite or a tournament: `Declined (booking)`, `Cancelled (booking)`, `Expired (booking)`,
  `Finished (booking)`. Find and its filter: `New (coach)`, and three "Any" that each agree with their noun
  (ru «Любое», «Любая», «Любой»): `Any (distance)`, `Any (price)`, `Any (rating)`; `Any (price)`, which this
  file's Reference names as an example, was not in the catalog on `staging` and is back with Find's price cap.
  The booking grid and My sessions: `Free (time)` (the grid's legend, not the price's "Free"), `Waiting for approval
  (section)` (plural over several requests in the Slavic languages while the status keeps the singular),
  `Upcoming (sessions)`, `Past (sessions)`, `Called off (sessions)`. The coach's side: `From (time)` and
  `To (time)` (the events filter's "From" and "Until" speak of dates), `Open (hours)`, `Closed (hours)`,
  `Later (sessions)`. The reasons are in the slices' "Copy" bullets in `coaches.md`.
  **The terms the slices agreed on** (slice Y1's choice, kept by the later ones): a coach is тренер /
  entrenador / coach / тренер / trener / treinador; a session занятие / sesión / séance / заняття / trening /
  sessão; a request заявка / solicitud / demande / заявка / prośba / pedido (ru, es, fr, uk, pl, pt). The pane
  "My sessions" is «Мои занятия» / Mis sesiones / Mes séances / «Мої заняття» / Moje treningi / Minhas sessões,
  the words one error body sends the user to, so the segment's title and that body must stay the same words.
  **Owed.** A native read of all 219 keys in the six languages. Russian was read once, on the simulator, for the
  review sheet's and the booking notices' sentences only (slice Y5, which reworded the request's sentence, the
  reminder's and one tag after it); every other Russian value and the other five languages have had no read at
  all. First among them the review fixes' "Called off" (ru «Не состоятся», es «No se realizarán», fr «N’auront
  pas lieu», uk «Не відбудуться», pl «Nie odbędą się», pt «Não se vão realizar»), which is a section title. Left
  for the owner to word, since it is new copy in seven languages: the day's cap on requests (a `429` with a long
  wait) still shows under the rate limit's title, "Slow down a moment", over "Too many requests. Try again
  later.".
- 2026-12-08 — **A coach's name: three new keys, one reworded (1,110 → 1,113).** The become-a-coach flow's
  about page asks for the name a coach is listed under. New, in all seven languages: "Enter your name" (the
  page's hint while the field is empty: ru «Введите ваше имя», es «Escribe tu nombre», fr «Saisissez votre nom»,
  uk «Введіть ваше ім’я», pl «Wpisz swoją nazwę», pt «Introduza o seu nome»), and the popup for a save the backend
  refuses with `DISPLAY_NAME_REQUIRED`: "Your name is missing" over "Coaches are listed under their name. Add yours
  and save again." Reworded: the page's caption, whose key now begins "Your name, a headline for your card, …"
  (the old key is gone; its six translations were extended, not rewritten). Reused from the profile, so the field
  speaks as its own page does: "Your name" (the placeholder), "Shown on the events you host, in groups and in
  chats." (the line under the field), "Keep your name under %lld characters", and "Choose a name other players
  will see" for the name every account starts with, typed. Polish keeps «nazwa» for the display name, as the
  profile does. `scripts/l10n-check.py` passes and the json round trip still reproduces the file byte for byte.
  **Owed.** A native read of the three new keys and the reworded caption in the six languages, with the 219.
- 2026-12-10 — **Six new keys for the spinner's stand-in and the filter lines (1,113 → 1,119).** Counted over
  the catalog's JSON against `HEAD`: six keys added, all at the tail, none removed and no earlier key's
  translations changed; `lily/InfoPlist.xcstrings` is untouched. English is the key itself for all six, and
  each carries a value in ru, es, fr, uk, pl and pt.
  "Loading" (`AppBranding.loading`, `Config/AppBranding+Loading.swift`) is what VoiceOver reads where content
  is still on its way (`LoadingSpace`); nothing on screen says it: ru «Загрузка», es «Cargando», fr
  «Chargement», uk «Завантаження», pl «Ładowanie», pt «A carregar».
  Explore's filter line (`AppBranding.Events.Filter`, `Config/AppBranding+FilterLine.swift`): "Anywhere" for no
  radius at all (ru «Где угодно», es «En cualquier lugar», fr «Partout», uk «Будь-де», pl «Gdziekolwiek», pt
  «Em qualquer lugar»); "%lld+ going", the attendee floor in words, where the sheet's chip says the number
  alone (ru «от %lld участников», es «%lld+ apuntados», fr «%lld+ inscrits», uk «від %lld учасників», pl «od
  %lld osób», pt «%lld+ inscritos»); "Filtered by", read by VoiceOver before the criteria (ru «Фильтр», es
  «Filtrado por», fr «Filtré par», uk «Фільтр», pl «Filtr», pt «Filtrado por»).
  Find's filter line (`AppBranding.Coaches.Filter`, `Config/AppBranding+CoachScreens.swift`): "up to %@", a
  price cap (ru «до %@», es «hasta %@», fr «jusqu’à %@», uk «до %@», pl «do %@», pt «até %@»), and "%@+
  rating", a rating floor (ru «рейтинг от %@», es «valoración %@+», fr «note %@+», uk «рейтинг від %@», pl
  «ocena od %@», pt «avaliação %@+»).
  "%lld+ going" has one form per language and no plural variations: the floors are 2, 5, 10 and 20
  (`AppConfig.Events.filterAttendeeChoices`), and the Slavic values put the count after «от» / «від» / «od»,
  where the noun stands in the genitive plural for each of them. A floor of 1, if one is ever offered, needs
  variations. Where the lines stand is in `events.md`, same date. `scripts/l10n-check.py` passes and the json
  round trip still reproduces the file byte for byte.
  **Owed.** A native read of the six keys in the six languages, with the 219 of 2026-12-07 and the three of
  2026-12-08; all six are machine-written, and the round's captures are in English. For that read: pt «A
  carregar» is the European form, like «Introduza» of 2026-12-08, while «senha» of 2026-12-03 is the Brazilian
  word, so the catalog's Portuguese is not yet of one country.
- 2026-12-11 — **The coaches round's first phase: 48 keys added, 10 removed (1,119 → 1,157).** Counted over the
  catalog's JSON against `HEAD` (`git show HEAD:lily/Localizable.xcstrings`): 48 keys added, all at the tail, 10
  removed, and no key that stayed changed a translation; `lily/InfoPlist.xcstrings` is untouched. English is the
  key itself for 45 of the 48; the other three are named below. Every new key carries a value in ru, es, fr, uk,
  pl and pt. What the strings are for is in `coaches.md`, same date.
  **Added, a session's own page** (`AppBranding.Coaches.SessionPage`, `Config/AppBranding+Session.swift`; 16):
  "Session", "Open session" (what the inbox card and the chat's request card read to VoiceOver), "Directions",
  "Add to calendar", "Where it stands", "Note for the coach", "Requested (session)", "Waiting for %@'s answer",
  "Waiting for your answer", "Confirmed by %@", "Confirmed by you", "Reminder an hour before", "Rate your
  session", "Cancelled by the coach", "Cancelled by the client", "Cancelled by you". (The two "Confirmed by"
  keys: superseded 2026-12-18, removed, see the entry of that date.)
  **Added, the next session's card** (`AppBranding.Coaches.NextSession`, the same file; 1): "Your next session".
  **Added, the ways into coaching** (`AppBranding.Coaches.Door`, `Config/AppBranding+CoachDoors.swift`; 4): "Set
  your sports, prices and hours. You approve every booking.", "Start in 2 minutes", "My coaching", "Requests,
  sessions and your hours".
  **Added, the flow's intro, last look and end** (`AppBranding.Coaches.Become`, the same file; 20): "How
  coaching works", "You say what you offer", "Sports, sessions with a length and a price, where you coach.",
  "You set your hours", "Players only see the starts you are free for.", "You approve each request", "Nothing is
  booked until you say yes. Paid on the spot.", "You talk in the app", "Every booking has its chat with the
  player.", "This is what players see", "Edit profile", "Edit offers", "Edit hours", "You are a coach on iskra",
  "Players near you can find you and ask for a session. You will get a notification for each request.", "Block
  single days", "Holidays and days off", "Turn notifications on", "So a request never waits", "Open my
  coaching".
  **Added, the Coaching pane** (`AppBranding.Coaches.Dashboard`, `Config/AppBranding+CoachingToday.swift`; 7):
  "To answer", "Nothing to answer", "No sessions today", "Your week", "%lld sessions", "%lld new clients", "Times
  are in your coach profile's time zone: %@".
  **Reused, not added:** the door's title and the row's are the existing "Coach on iskra", its "Not now" the
  review sheet's, "Today" the chat's, the chips "Hours", "Offers" and "Profile" the existing words, the last
  look's hours heading the event form's "When", a session card's "Message" the profile's, and the pane's count
  in a segment's title ("Coaching · 2") is put together from the segment's name and the caption's dot, no key.
  **Removed (10).** Eight from the Coaching pane as it was (`AppBranding.Coaches.Dashboard`): "Requests",
  "Requests (%lld)", "No requests right now", "When someone asks for a session, it shows up here.", "%lld
  sessions this week", "General hours and single days", "What people can book", "Sports, about you, place,
  visibility". Two from the booking notices (`AppBranding.Coaches.Notice`): "Open Coaching", "Open My sessions".
  **Role key and plurals.** `Requested (session)` has an explicit `en` value, "Requested": the first line of
  "Where it stands" is a sentence about the request in four of the languages (ru «Заявка отправлена», uk «Заявку
  надіслано», pl «Prośba wysłana», pt «Pedido feito»), where the schedule legend's existing "Requested" is a half
  hour's label (ru «Заявка»). "%lld sessions" and "%lld new clients" carry plural variations in all seven
  languages: one and other in en, es, fr and pt, one, few, many and other in ru, uk and pl ("%lld занятие /
  занятия / занятий", "%lld trening / treningi / treningów"). The removed "%lld sessions this week" was the only
  counted phrase the pane had.
  **How it was written.** Each of the round's agents wrote its strings as a JSON file of its own and one merge
  step put them into the catalog (`build-test-and-simulator.md`, same date), so the catalog was edited by one
  hand. All 48 are machine-written. Register as the catalog has it: ru, uk, fr and pt address the user formally
  (ru «Вы тренер в iskra», fr « Votre prochaine séance », pt «A sua próxima sessão»), es and pl informally (es
  «Tu próxima sesión», pl «Twój następny trening»). The terms of 2026-12-07 are kept: a session is занятие /
  sesión / séance / заняття / trening / sessão, a coach тренер / entrenador / coach / тренер / trener /
  treinador. `scripts/l10n-check.py` passes on this tree (run 2026-12-11) and the json round trip still
  reproduces the file byte for byte.
  **Owed.** A native read of the 48 in the six languages, with the 219 of 2026-12-07, the three of 2026-12-08
  and the six of 2026-12-10. For that read, seen while listing them: "Where it stands" is a noun in every
  translation (ru and uk «Статус», es and pt «Estado», fr «Suivi», pl «Status»); "My coaching" is not literal
  anywhere but in French (ru «Я тренирую», es «Como entrenador», pl «Jako trener», pt «Como treinador»), and
  "Open my coaching" names the pane, in quotation marks in ru and uk («Открыть «Тренирую»», «Відкрити «Треную»»),
  which must stay the segment's own word ("Coaching": «Тренирую», «Треную»), and as "my coach's panel" in es,
  pl and pt, which is not the segment's word there («Entrenador», «Trener», «Treinador»); the steps that name
  the coach put "тренера" / "trenera" before the name in ru, uk and pl ("Ждём ответа тренера %@"), so the name
  stays in the nominative; Polish capitalises the pronoun in two values («Tak widzą Cię gracze», «Twojego
  profilu trenera») and not in two others («twoją odpowiedź», «przez ciebie»); the Portuguese is European
  throughout («A aguardar», «por si»). The round's captures are in English.
- 2026-12-11 — **The coaches round's second phase: 26 keys added, none removed (1,157 → 1,183).** Counted over
  the catalog's JSON against the first phase's tree (the snapshot under
  `~/.claude/projects/<project>/reviews/2026-12-11-coaches/phase1-snapshot/`, since neither phase is
  committed): 26 keys added, all at the tail, none removed, and no key that stayed changed a translation;
  `lily/InfoPlist.xcstrings` is untouched. English is the key itself for all 26, none has plural variations, and
  every one carries a value in ru, es, fr, uk, pl and pt. What the strings are for is in `coaches.md`, same
  date, "Phase 2".
  **Added, "Request sent" and "Say hello"** (`AppBranding.Coaches.RequestSent`,
  `Config/AppBranding+RequestSent.swift`; 7): "Request sent", "Say hello", "It's my first session", "What should
  I bring?", "Where exactly do we meet?", "Write to %@…", "Sent" (what VoiceOver says of a ready line that went).
  **Added, the approval's invitation** (`AppBranding.Coaches.ApproveInvite`,
  `Config/AppBranding+ApproveInvite.swift`; 8): "Approve and invite", "Your invitation to %@", "Hi %@, see you on
  %@ at %@ at %@.", "The confirmation in your chat carries the place, directions and the calendar.", "Save as my
  usual text", "Remove my usual text", "Approve and send", "Approve without a message".
  **Added, the chat cards of a session** (`AppBranding.Coaches.BookingUpdate`,
  `Config/AppBranding+BookingUpdates.swift`; 3): "Session updated", "You cancelled %@", "Calendar".
  **Added, the meeting point** (`AppBranding.Coaches.MeetingPoint`, `Config/AppBranding+CoachContact.swift`; 4):
  "Meeting point", "Clubhouse door, court 3" (the field's placeholder), "It shows on your coach page and on
  every confirmed session.", "Meeting point: %@" (what VoiceOver reads for the line under a place).
  **Added, a coach's page passed on** (`AppBranding.Coaches.Share`, the same file; 4): "Share your coach page",
  "A link for your club, your clients, your bio", "Scan the code to open your page in iskra.", "QR code of your
  coach page".
  **Reused, not added:** the cards' captions and the other side's cancellation sentence are the booking
  notices' (`AppBranding.Coaches.Notice`), "Directions" and what the card's Calendar reads aloud ("Add to
  calendar") the session page's, the line under "Request sent" the request sheet's ("%@ approves each request
  before it is booked."), Share the chat attachments' word, Copy and "Copied" the invite link's, Done the
  app's and Cancel the forms', and the two length hints the forms' "too long" with the limit.
  **Words that are sent to another person.** Two of the phase's strings do not stay on the screen that shows
  them. A ready line of "Say hello" is sent to the coach as it stands, in the sender's app language
  (`HelloLine.text`), and the invitation's first line is worded in the coach's app language and sent to the
  person who booked. Whoever receives them reads the sender's language, as with any typed message.
  **How it was written.** As in the first phase: a JSON file per agent, one merge step
  (`build-test-and-simulator.md`, same date). All 26 are machine-written. Register as the catalog has it: ru,
  uk, fr and pt address the user formally (ru «Поздоровайтесь», uk «Привітайтеся», fr « Dites bonjour », pt
  «Diga olá»), es and pl informally (es «Saluda», pl «Przywitaj się»). The terms are kept: a session is занятие /
  sesión / séance / заняття / trening / sessão. `scripts/l10n-check.py` passes on this tree (run 2026-12-11,
  inside `./scripts/ci.sh lint`) and the json round trip still reproduces the file byte for byte.
  **Owed.** A native read of the 26 in the six languages, with the 48 of the first phase and what was owed
  before them. For that read, seen while listing them: the greeting takes four arguments by position
  (`%1$@` to `%4$@`: the first name, the day, the time, the place) and keeps the English prepositions only in
  es and fr; ru, uk, pl and pt set the day, the time and the place after a colon, divided by commas (ru
  «Здравствуйте, %1$@! Жду вас: %2$@, %3$@, %4$@.»), so no case has to agree with a place's name, and it greets
  the person formally in ru and uk and with «Cześć» in pl. "Write to %@…" puts "тренеру" / "trenera" before the
  name in ru, uk and pl, as the first phase's steps do, so the name stays in the nominative. "You cancelled %@"
  names the session and sets the offer in quotation marks in ru, uk and pl (ru «Вы отменили занятие «%@»»), and
  the Polish value is in the present tense («Odwołujesz trening „%@”») where the others are in the past.
- 2026-12-12 — **The coaches round's third phase: 51 keys added, 3 removed (1,183 → 1,231).** Counted over the
  catalog's JSON against the second phase's tree (the snapshot under
  `~/.claude/projects/<project>/reviews/2026-12-11-coaches/phase2-snapshot/`, since no phase is
  committed): 51 keys added, three removed, and no key that stayed changed a translation;
  `lily/InfoPlist.xcstrings` is untouched. None has plural variations, and every one carries a value in ru, es,
  fr, uk, pl and pt. English is the key itself for 48; three are role keys with an English value of their own
  (below). What the strings are for is in `coaches.md`, same date, "Phase 3".
  **Added, a session's new time** (`AppBranding.Coaches.NewTime`, `Config/AppBranding+NewTime.swift`; 13): "New
  time", "Now: %@", "Propose this time", "You proposed a new time", "A new time is proposed", "Waiting for %@",
  "Withdraw", "Decline the new time?", "The coach is told, and the session keeps its time.", "The person is
  told, and the session keeps its time.", "Withdraw the new time?", "The session keeps its time.", "The new
  time was accepted before you withdrew it, so the session has moved."
  **Added, a new time in the lists** (`AppBranding.Coaches.SessionProposals`,
  `Config/AppBranding+SessionProposals.swift`; 5): "%@ proposes a new time", "Instead of %@", "New time
  proposed: %@", and the two role keys "You proposed %@, waiting for %@ (the coach)" and "... (the client)",
  each with the English value "You proposed %1$@, waiting for %2$@".
  **Added, the notes** (`AppBranding.Coaches.Notes`, `Config/AppBranding+SessionNotes.swift`; 11): "Session
  notes", "Homework", "Notes" (a card's mark), "Write down what you worked on and what to practise. Your client
  reads it here.", "Write notes", the role key "edited (notes)" with the English value "edited", "What you
  worked on", "Homework, optional", "Remove notes", "Remove these notes?", "Your client will no longer see
  them."
  **Added, the chat cards and the inbox's notices** (`AppBranding.Coaches.BookingUpdate`,
  `Config/AppBranding+BookingUpdates.swift`; 11): "New time proposed", "New time confirmed", "New time
  declined", "New time withdrawn", "%@ proposes a new time for %@", "You proposed a new time for %@", "%@
  accepts the new time for %@", "%@ keeps its time", "%@ with %@ keeps its time", "%@ leaves notes on %@", "You
  left notes on %@". The notes' caption there is the key "Session notes" again.
  **Added, the Coaching pane and the coach's grid** (`Config/AppBranding+CoachingRecent.swift`; 2): "Recent
  sessions", "Proposed time".
  **Added, the refusals** (`ErrorMessageMapper+Coaches`; 8): "A new time is already waiting" over "It has to be
  answered or withdrawn before another time is proposed.", "No new time to answer" over "The proposed time was
  withdrawn or has passed.", "Not over yet" over "Notes can be written once the session has ended.", and "No
  longer active" over "Nothing more can be changed about this booking.", which took the place of two that
  left.
  **Added, the switch's caption** (`AppBranding.Notifications.caption(for:)`; 1): "Session requests and answers,
  cancellations, new times and notes".
  **Removed (3):** "Nothing to cancel" and "This booking was declined or has expired." (`.bookingNotActive`
  now answers more than a cancel) and "When a session is requested, confirmed, declined or cancelled" (the
  caption above replaced it).
  **Reused, not added:** Accept and Decline on the proposal's card are the inbox's, the way out of the two
  questions the review's "Not now", Edit and Save on the notes the event editor's, "Show more" and "Show less"
  under "Recent sessions" the Activity screen's and the groups list's, "Finished" on Today's line the
  sessions' own, and the cancel of the removal's question the forms'.
  **Why three role keys.** The card's line to the side that proposed names the other person after a verb. In
  ru, uk and pl a name is not declined in the catalog, so the sentence says whose answer is awaited before the
  name, "тренера" or "клиента", and that needs one key per role; es, fr and pt carry the same value under both.
  The third, "edited (notes)", names in its key what was edited; no other key of the catalog says "edited".
  **How it was written.** As in the first two phases: a JSON file per agent (`l10n/p3-*.json` in the reviews
  folder, the fixes' among them), one merge step (`build-test-and-simulator.md`, 2026-12-11). All 51 are
  machine-written. Register as the catalog has it: ru, uk, fr and pt address the user formally, es and pl
  informally. The terms are kept: a session is занятие / sesión / séance / заняття / trening / sessão, and a
  new time is новое время / nueva hora / nouvel horaire / новий час / nowy termin / novo horário throughout.
  **Owed.** A native read of the 51 in the six languages, with the 74 of the first two phases and what was
  owed before them. For that read, seen while listing them: ru, uk and pl name the session and set the offer
  in quotation marks wherever a sentence takes an offer (ru «%1$@ предлагает новое время для занятия «%2$@»»),
  as "You cancelled %@" does since phase 2, and turn "%@ keeps its time" round so that nothing agrees with the
  offer (ru «Время занятия «%@» не меняется»). "Waiting for %@" sets the name after a colon in ru, uk and pl
  (ru «Ждём ответа: %@»), so it stays in the nominative. The Polish "You proposed a new time" is a noun phrase
  («Nowy termin zaproponowany przez ciebie»), which avoids a gendered past tense. "No longer active" is
  feminine in pl, es and pt («Już nieaktywna», «Ya no está activa», «Não está mais ativa»), agreeing with the
  booking, which the title does not name. In pt that title uses "não … mais" where the same phase's other
  strings are European in form («A aguardar a resposta de %@», «deixará de as ver»): one of the two is out of
  register. "What you worked on" addresses the coach in ru, uk and fr, speaks of the two together in pl and pt
  («Nad czym pracowaliście», «O que trabalharam») and is impersonal in es («Lo que se trabajó»). "edited"
  after the notes' moment is masculine singular in es and fr («editado», «modifié») beside notes that are
  feminine plural in both; ru, uk and pl are impersonal («изменено», «змінено», «edytowano»).
  `scripts/l10n-check.py` and the JSON round trip were not run for this entry: `./scripts/ci.sh
  lint` runs both, and its result is in the phase's verification (`coaches.md`, same date).
- 2026-12-12 — **The coaches round's fourth phase (session packs): 68 keys added, 1 removed (1,231 → 1,298).**
  Counted over the catalog's JSON against the third phase's tree (the snapshot under
  `~/.claude/projects/<project>/reviews/2026-12-11-coaches/phase3-snapshot/`, since no phase is
  committed): 68 keys added, one removed, and no key that stayed changed a translation;
  `lily/InfoPlist.xcstrings` is untouched. Every one carries a value in ru, es, fr, uk, pl and pt, English is
  the key itself for all 68 (no role key), and seven have plural variations (below). What the strings are for
  is in `coaches.md`, same date, "Phase 4".
  **Added, the coach's side** (`AppBranding.Coaches.CoachPacks`, `Config/AppBranding+CoachPacks.swift`; 16):
  "Packs", "Several sessions at one price. People ask for a pack, and you approve each request.", "Add pack",
  "Remove pack", "Price for the pack", "That is as many packs as an offer can list.", "saves %@" (removed
  2026-12-13, see below), "Asks for a
  pack", "Decline this pack request?", "The person is told, and no session is booked from the pack.", "No
  further session can be booked from it. The sessions already booked stay as they are.", and the five lines
  under a pack's fields: "Only an offer with a price has packs. Set a price, or remove the packs.", "A pack
  holds between %lld and %lld sessions", "Another pack of this offer holds as many sessions", "Enter the pack's
  price", "A pack costs no more than its sessions one by one".
  **Added, the player's side** (`AppBranding.Coaches.PlayerPacks`, `Config/AppBranding+PlayerPacks.swift`; 21):
  "Get a pack", "Pack of %lld", "save %@", "%lld sessions for %@", "%@ less than booking them one by one", "%@
  approves each pack.", "You pay the coach directly. The app takes no payment.", "A session cancelled before
  its start goes back into the pack.", "Ask for this pack", "My packs", "%lld of %@ left", "Close this pack?",
  "No more sessions can be booked from it. The sessions you have booked stay, and the coach is told.", "Close
  pack", "Keep pack", "Withdraw this request?", "The coach has not answered it yet. You can ask for a pack
  again, within the day's limit of requests.", "From your pack · %lld left", "Pay for this one instead", "From
  your pack of %lld", "From a pack of %lld". The same file reads "No sessions left", counted with the refusals.
  **Added, the chat cards and the inbox's notices** (`AppBranding.Coaches.PackUpdate`,
  `Config/AppBranding+PackUpdates.swift`; 17): the captions "Pack requested", "Pack confirmed", "Pack declined",
  "Request withdrawn", "Pack closed" and "Pack updated" (an event this build cannot name), each event's line
  as the other side reads it and as whoever acted does ("%@ asks for a pack of %@" and "You asked for a pack of
  %@", "%@ confirms the pack of %@" and "You confirmed the pack of %@", "%@ declines the pack of %@" and "You
  declined the pack of %@", "%@ withdraws the request for a pack of %@" and "You withdrew the request for a
  pack of %@", "%@ closes the pack of %@" and "You closed the pack of %@") (all ten removed 2026-12-13, when
  four sentences of the notice's own came, see below), and "Open my sessions", what
  VoiceOver says a tap opens.
  **Added, the refusals** (`ErrorMessageMapper+Coaches`; 13): "This offer has packs" over "Someone asked for a
  pack of this offer, or holds one whose sessions have not all taken place. Answer or close it before you
  remove the offer or change its length.", "Pack not found" over "This pack is no longer available.", "Pack
  not active" over "This pack is not approved yet, or it has ended.", "No sessions left" over "Every session
  of this pack is taken. Ask for a new pack, or book this session by itself.", "Your earlier request for this
  pack went through. You'll find it under My sessions.", "You can have at most %lld pack requests waiting.
  Withdraw one, or wait for a coach to answer.", "Couldn't update the pack", and "Not yours to do" over "Only
  the coach can answer a pack request, and only the person who asked can withdraw it."
  **Added, the switch's caption** (`AppBranding.Notifications.caption(for:)`; 1): "Session and pack requests
  and their answers, cancellations, new times and notes".
  **Removed (1):** "Session requests and answers, cancellations, new times and notes" (the caption above
  replaced it).
  **Reused, not added:** the titles "Already answered" (over "This request was already answered or
  withdrawn."), "Request already sent" and "Too many requests waiting" and the body "Please try again in a
  moment." of the pack refusals are the bookings'; "Open my coaching", what VoiceOver says of a card that
  leads to the Coaching pane, is the door's; the count in "5 sessions · €210" on a card is the Coaching
  pane's ("%lld sessions") (since 2026-12-13 a card says "5 sessions for €210", the player's "%lld sessions
  for %@", and "%lld sessions" only where a row or a notice names no price, see below).
  **The seven with plural variations:** "Pack of %lld", "%lld sessions for %@", "%lld of %@ left", "From your
  pack · %lld left", "From your pack of %lld", "From a pack of %lld" and "You can have at most %lld pack
  requests waiting. …". English differs between one and other in two of them ("%lld session for %@", "… pack
  request waiting"); ru, uk and pl carry one, few, many and other throughout. The catalog test of the phase is
  `PackPluralCatalogTests` (`lilyTests/Localization/`). "A pack holds between %lld and %lld sessions" takes two
  numbers and has no variations: its numbers are the limits (2 and 20), so one form serves.
  **How it was written.** As in the first three phases: a JSON file per agent (`l10n/p4-*.json` in the reviews
  folder, the fixes' among them), one merge step (`build-test-and-simulator.md`, 2026-12-11). All 68 are
  machine-written. Register as the catalog has it: ru, uk, fr and pt address the user formally, es and pl
  informally. The terms are kept: a session is занятие / sesión / séance / заняття / trening / sessão, and a
  pack is пакет / paquete / forfait / пакет / pakiet / pacote throughout.
  **Owed.** A native read of the 68 in the six languages, with the 125 of the first three phases and what was
  owed before them. For that read, seen while listing them: **the six translated titles of the switch still
  speak of sessions only** (ru «Изменения занятий», es «Novedades de sesiones», fr «Actualités des séances», uk
  «Зміни занять», pl «Zmiany treningów», pt «Novidades das sessões») over a caption that now names packs; the
  English title, "Coaching updates", names neither, and no title was changed by this phase. ru, uk and pl name
  the pack as one "of sessions" and set the offer in quotation marks wherever a sentence takes an offer (ru
  «%1$@ просит пакет занятий «%2$@»», pl «%1$@ prosi o pakiet treningów „%2$@”»), as the sessions' sentences
  do since phase 2; es, fr and pt take the offer after "de" with no marks («un paquete de %2$@»), which reads
  as a pack of the offer's name (superseded 2026-12-13, see below: those sentences are gone, and the four in
  their place set the offer straight after the noun). The Polish "You closed the pack of %@" is in the present
  tense («Zamykasz pakiet treningów „%@”»), as the Polish "You cancelled %@" is, where the others are in the
  past (removed 2026-12-13 with its key). "save %@"
  (a coach's page) and "saves %@" (the coach's editor) carry the same noun phrase in all six («экономия %@»,
  «ahorro de %@», «économie de %@», «економія %@», «oszczędność %@», «poupança de %@»), so the two keys differ
  in English alone (one key since 2026-12-13: "saves %@" is removed, see below). "Pay for this one instead" names the session in ru and uk («Оплатить это занятие
  отдельно») and stands on a pronoun in es, fr, pl and pt whose gender is the session's («Pagar esta por
  separado», «Payer celle-ci à part», «Zapłać za ten osobno», «Pagar esta à parte»). "Not yours to do" is
  reworded in ru and uk as "the other side does this" («Это делает другая сторона»). "My packs" follows "My
  sessions" in every language (pt «Meus pacotes» beside «Minhas sessões»). "%lld of %@ left" agrees its verb
  with the number in pl («Został», «Zostały», «Zostało») and keeps one form in ru and uk («Осталось %lld из
  %@»). `PackPluralCatalogTests` reads the Polish and the Spanish forms of two of the seven ("%lld sessions for
  %@", "%lld of %@ left") and that the keys are the ones the app builds; the other five and the other four
  languages are read by no test.
  `scripts/l10n-check.py` and the JSON round trip were not run for this entry: `./scripts/ci.sh lint` runs
  both, and what is recorded of the tree after the phase's review fixes is in `coaches.md`, same date
  ("Verification").
- 2026-12-13 — **Packs after the screenshots: 4 keys added, 11 removed (1,298 → 1,291).** The polish pass
  that gave packs one look (`coaches.md`, same date, "Phase 4, the look after the screenshots") took the
  sentence off the conversation's card and one of two wordings off the saving. Counted over the catalog's
  JSON: it holds 1,291 keys; the four below are in it and the eleven are not; `lily/InfoPlist.xcstrings` is
  untouched.
  **Added (4), the notice's sentences** (`AppBranding.Coaches.PackUpdate`,
  `Config/AppBranding+PackUpdates.swift`): "%@ asks for the %@ pack", "%@ confirms the %@ pack", "%@ declines
  the %@ pack", "%@ closes the %@ pack". The first `%@` is whoever acted, the second the offer's name, which
  stands before the word "pack" as a session's notice names its offer ("Piotr asks for the Lesson pack").
  English is the key itself, none is a plural, and each carries a value in ru, es, fr, uk, pl and pt with
  positional arguments: ru «%1$@ просит пакет занятий «%2$@»», «… подтверждает …», «… отклоняет …», «…
  закрывает …»; uk «%1$@ просить пакет занять «%2$@»», «… підтверджує …», «… відхиляє …», «… закриває …»; pl
  «%1$@ prosi o pakiet treningów „%2$@”», «… potwierdza …», «… odrzuca …», «… zamyka …»; es «%1$@ solicita el
  paquete %2$@», «… confirma …», «… rechaza …», «… cierra …»; fr «%1$@ demande le forfait %2$@», «… confirme
  …», «… refuse …», «… clôture …»; pt «%1$@ pede o pacote %2$@», «… confirma …», «… recusa …», «… fecha …».
  **Removed (11).** The ten sentences of the conversation's card, each event as the other side read it and
  as whoever acted did: "%@ asks for a pack of %@" and "You asked for a pack of %@", "%@ confirms the pack of
  %@" and "You confirmed the pack of %@", "%@ declines the pack of %@" and "You declined the pack of %@", "%@
  withdraws the request for a pack of %@" and "You withdrew the request for a pack of %@", "%@ closes the
  pack of %@" and "You closed the pack of %@": the card says the caption over the offer's name and no
  sentence, and a request taken back has no notice, so a withdrawal has no sentence at all any more. And
  "saves %@", the coach's own wording of what a pack saves: both sides read "save %@" now
  (`CoachOffer.savingNote(percent:)`), whose six translations are the noun phrase the removed key had too
  («экономия %@», «ahorro de %@», «économie de %@», «економія %@», «oszczędność %@», «poupança de %@»), so no
  translated screen changed by it.
  **Reused, not added.** A pack's terms on every screen are the player's "%lld sessions for %@" (one of the
  seven with plural variations, unchanged), now read on the coach's request card, in the coach's own lines of
  an offer's packs, on the conversation's card and on the notice; a row or a notice that names a size and no
  price says the Coaching pane's "%lld sessions".
  **How it was written.** As before: one JSON file for the pass (`l10n/p4-fix-v.json` in the reviews folder)
  and the one merge step. All four are machine-written, in the register and with the terms the catalog has
  (a pack is пакет / paquete / forfait / пакет / pakiet / pacote).
  **Owed.** A native read of the four, with what the four phases owe. For that read: ru, uk and pl keep the
  pack as one "of sessions" with the offer in quotation marks, word for word what their removed sentences
  had; es, fr and pt set the offer straight after the noun with no marks («el paquete %2$@», «le forfait
  %2$@», «o pacote %2$@»), where the removed ones had "de"; fr "closes" is «clôture». The six titles of the
  switch in Settings still speak of sessions only (the entry above).
  `scripts/l10n-check.py` and the JSON round trip were not run for this entry: `./scripts/ci.sh lint` runs
  both.
- 2026-12-13 — **Corrections after the coaches round on a phone: 26 keys added, 1 removed (1,291 → 1,316).**
  (Superseded 2026-12-14: 27 added, 1 removed, 1,291 → 1,317; see the entry of that date.)
  Counted by diffing `lily/Localizable.xcstrings` against `git show HEAD:lily/Localizable.xcstrings` (HEAD
  `6674ffa`) with Python's `json`; no key changed its translations, and `InfoPlist.xcstrings` is untouched.
  Every added key carries the six translations (ru, es, fr, uk, pl, pt). Nothing is committed by this entry.
  Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  **Added (26), by where they are read.**
  A folding section's heading, for assistive technology (`AppBranding.Fold`): "Expanded", "Collapsed".
  The filter's section (`AppBranding.Events.Filter.opensFilters`): "Opens the filters".
  Activity (`AppBranding.Activity`): "Past games, tournaments and sessions", "Past sessions", "Your coach",
  "Your client".
  Where a coach works (`AppBranding.Coaches.Place` and the flow's caption): "People nearby find you by your
  area. A venue can be agreed with each client.", "City, district or place", "Venue", "Club, hall or court",
  "Directions lead to the venue's spot on the map.", "Set the venue's spot on the map", "Place agreed with the
  coach", "Place to be agreed", "Around %@".
  The invitation of a session without a venue (`AppBranding.Coaches.ApproveInvite`): "Hi %@, see you on %@ at
  %@.", "The confirmation in your chat carries the day and the time. Say here where you meet.".
  Withdrawing a request (`AppBranding.Coaches.Sessions.cancelRequestTitle`): "Cancel this request?".
  A request that lapsed or was taken back, on the conversation's card and the notice
  (`AppBranding.Coaches.BookingUpdate`, `PackUpdate`): "Request expired", "Your request for %@ was not answered
  in time", "Your request to %@ for %@ was not answered in time", "%@'s request for %@ was not answered in
  time", "You withdrew your request for %@", "%@ withdraws the request for %@", "%@ withdraws the request for
  the %@ pack".
  **Removed (1).** "The court, hall or park people come to.", the coach flow's caption over the place step,
  replaced by the area's sentence above.
  **Reused, not added.** The section's heading is "Filtered by", which was VoiceOver's lead-in before
  (`sectionHeading`, was `lineLabel`); a withdrawn request's caption is the pack's `withdrawnTitle`; the
  question's "keep" answer is the Coaching pane's `keepRequest`; the folded pickers' "See all" and "Show less"
  and the section's Reset are the keys they were.
  **How it was written.** As before: JSON files for the round (`l10n/*.json` in the round's folder under
  `reviews/2026-12-13-corrections/`) and the one merge step. All machine-written, in the register the catalog
  has (ru, uk, fr, pt formal; es and pl informal).
  **Owed.** A native read of the 26, with what the four phases of the coaches round and the packs pass owe.
  For that read: "Around %@" is a label and a colon in every language, not a preposition («Район: %@»,
  «Okolica: %@», «Zona: %@», «Secteur : %@»), so no town's name is declined; "Your coach" and "Your client"
  are masculine nouns where the language has gender («Ваш тренер», «Tu entrenador», «O seu treinador», «Ваш
  клиент») whoever the person is; the invitation without a venue lists the day and the time after a colon in
  ru, uk, pl and pt («Жду вас: %2$@, %3$@.») and as a sentence in es and fr; "Venue" is "the place of
  training" («Место занятий», «Miejsce treningów», «Lieu d’entraînement»); the lapse sentences say "was left
  without an answer" in ru, uk and pl and "did not receive an answer in time" in es, fr and pt.
  `scripts/l10n-check.py` and the JSON round trip were not run for this entry: `./scripts/ci.sh lint` runs
  both.
- 2026-12-14 — **The same round after the judges' fix waves: 27 keys added, 1 removed against HEAD (1,291 →
  1,317).** Counted again the same way (`git show HEAD:lily/Localizable.xcstrings`, HEAD `6674ffa`, against the
  tree, with Python's `json`); no key changed its translations. This replaces the count of the entry above:
  since it was written two keys came and one went. Nothing is committed by this entry.
  Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  **Added since (2).** "Area" (`AppBranding.Coaches.Place.areaTitle`, the heading over the area on the coach
  profile page: «Район», «Район», «Okolica», «Zona», «Secteur», «Zona») and "Spot set on the map"
  (`AppBranding.Events.Create.spotSetOnMap`, the title of a pick-on-map row that names its spot, once the spot
  was set on the map: «Место указано на карте», «Місце вказано на карті», «Miejsce wskazane na mapie», «Lugar
  marcado en el mapa», «Lieu placé sur la carte», «Local marcado no mapa»). Each carries the six translations.
  **Gone since (1).** "Place agreed with the coach", which the entry above lists as added: there is one wording
  for "no venue yet" on every screen now, "Place to be agreed" (`AppBranding.Coaches.Place.toBeAgreed`), so the
  key never reaches a commit.
  **The 27 against HEAD** are therefore the 26 of the entry above less that one, plus these two; the one
  removed key is still "The court, hall or park people come to.".
  **Owed.** A native read of the 27. For that read: "Area" is the noun the label "Around %@" already uses in
  each language («Район: %@», «Okolica: %@», «Zona: %@», «Secteur : %@»).
  `scripts/l10n-check.py` and the JSON round trip were not run for this entry: `./scripts/ci.sh lint` runs
  both.
- 2026-12-18 — **The fix wave before `staging` was merged into `main`: 3 keys added, 2 removed (1,317 →
  1,318).** Counted by diffing `lily/Localizable.xcstrings` against `git show 5db53a9:lily/Localizable.xcstrings`
  with Python's `json`: 3 added, 2 removed, none changed; `InfoPlist.xcstrings` is untouched. Nothing is
  committed by this entry.
  Verification: the merge gate of 2026-12-18.
  **A role key for the client's answer.** "Waiting for %@'s answer" was written for the person who booked,
  who reads the coach's name, and its Russian, Ukrainian and Polish values name the part: «Ждём ответа
  тренера %@», «Чекаємо на відповідь тренера %@», «Czekamy na odpowiedź trenera %@». The wave gave the
  session's timeline a line for the coach's side of a time they proposed and passed that key the client's
  name, so a coach read that they waited for "coach <client>". The rule above applies (a key shared by two
  roles with different grammar gets a role key with an explicit `en` value): the new key is "Waiting for
  %@'s answer (client)" (`AppBranding.Coaches.Session.awaitingClient(_:)`), `en` "Waiting for %@'s answer",
  ru «Ждём ответа клиента %@», uk «Чекаємо на відповідь клієнта %@», pl «Czekamy na odpowiedź klienta %@»;
  es, fr and pt name no part and read as the shared key does. `SessionAwaitedCatalogTests.theCoachReadsOfTheClientsAnswerNeverOfACoachs`
  reads both lines in the three languages: the booker's carries the word for a coach, the coach's does not.
  **Two more added.** "You already have this pack" (`AppBranding.Coaches.PlayerPacks.alreadyYours`: what the
  pack sheet says in "Request sent"'s place when the pack asked for turns out to be the caller's already)
  and "Your request is still being sent" (`AppBranding.Coaches.Schedule.requestOut`: under the chosen session
  while a request made on the page is still out and Continue is off). Each carries the six translations,
  machine-written in the catalog's registers (ru, uk, fr, pt formal; es and pl informal).
  **Removed (2).** "Confirmed by %@" and "Confirmed by you": a confirmed step of the timeline names nobody
  now, and `ci.sh lint` refuses a key no code reads.
  **A language for one test's task.** `AppLocale.scoped` is a `@TaskLocal` context that `AppLocale.current`
  reads before the process's (`AppLocale.$scoped.withValue(context) { … }`). A test can so read the app's own
  copy functions in a language while every other test, running in the same process, reads on in the
  process's; nothing in the app sets it. `PackPluralCatalogTests` used to spell the catalog's keys itself
  and look them up in a bundle of its own, which proved the catalog's forms and not that the app builds
  those keys: a key the app spelled otherwise read as its English self in every language and passed. It now
  calls `AppBranding.Coaches.PlayerPacks.sessionsFor(_:price:)` and `left(_:of:)` under a scoped Polish and
  Spanish and checks the count's form and both arguments' places.
  **Owed.** A native read of the three new keys, with the rest of the round's.
- **Premium and the rework after it (2026-12-19 and 2026-12-20).** The catalog went from 1,318 to 1,369 keys with
  the subscription: the offer's plans, what Premium adds, the welcome, the cards on Profile and Home, the sheet
  behind a subscriber's chip, the delete page's note, the Premium errors, and the coach card's new words ("Are you
  a coach?", its two sentences, "Become a coach"). Two older keys left ("Start in 2 minutes", "No group chats yet.
  Join a group to start one."). "iskra" and "Premium" are brand words and stay as they are in every language; the
  chip's "Premium" is not a key. `%lld days free` carries plural forms; the percent in "Save %@" is worded by the
  locale outside the key. All of it was written by me in the registers the catalog already keeps (ru, uk, fr
  formal; es, pl informal; pt European formal) and is **owed a native read** in six languages.

- **The password reset's copy (2026-12-23; the why in `auth-and-backend.md`, same date).** The catalog went from
  1,408 to 1,424 keys: seventeen added at the tail and one removed, by a script that reads and writes the catalog
  in its round-trip shape (kept with the step's proofs,
  `~/.claude/projects/<project>/reviews/2026-12-22-deep-review/fix/y2-proofs/add-catalog-keys.py`);
  no key that stayed changed a translation and `InfoPlist.xcstrings` is untouched.
  **Added (17).** The errors' ten (`ErrorMessageMapper+Recovery.swift` and the taken address's new body): "That
  code has expired", "Ask for a new code and enter that one.", "Email already confirmed", "Sign in with your
  password, or reset it if you've forgotten it.", "Choose another password", "That password can't be used. Try a
  different one.", "Enter your email first", "Type the email of your account, then ask for the reset again.",
  "Couldn't reset your password" and "There's already an account with this email. Sign in, or reset your
  password."; the form's seven (`AppBranding.PasswordReset`): "Forgot password?", "Reset your password", "Set new
  password", "New password" and the three subtitles, each with one `%@` for the address ("If %@ has an account, we
  sent it a code. Enter it and choose a new password.", "Your email is confirmed. We sent %@ one more code: enter
  it and choose your password.", "%@ was signed up but never confirmed. Enter the code we just sent to confirm it's
  yours."). None has plural variations.
  **Removed (1).** "There's already an account with this email. Sign in instead.": the popup now names the reset
  as well, and `ci.sh lint` refuses a key no code reads.
  **Registers.** Written by me in the ones the catalog keeps (ru, uk, fr formal; es, pl informal; pt European
  formal, "senha" for the password as the existing keys have it), and **owed a native read** in six languages. The
  form's seven are read by the view model and drawn by no screen yet; the screens' step may reword them once they
  are seen on a phone. (The screens' step reworded the three subtitles the same day, before any phone
  saw them; the entry below.)

- **The reset's screens: three subtitles reworded, one footnote added (2026-12-23; the why in
  `auth-and-backend.md`, same date).** The catalog went from 1,424 to 1,425 keys, by a script of the same shape
  as the one above (`~/.claude/projects/<project>/reviews/2026-12-22-deep-review/fix/y3-proofs/
  reword-catalog-keys.py`); no key that stayed changed a translation and `InfoPlist.xcstrings` is untouched.
  **Out (3), in (3).** Each step's subtitle is one line on what was mailed now, and the fields say what to do
  with it: "If %@ has an account, we sent it a code." (was "... Enter it and choose a new password."), "Email
  confirmed. We sent %@ one more code to set your password." (was "Your email is confirmed. We sent %@ one more
  code: enter it and choose your password.") and "%@ was signed up before but never confirmed. We sent it a new
  code." (was "%@ was signed up but never confirmed. Enter the code we just sent to confirm it's yours."). The
  first keeps the first sentence of the translations it had; the other two are new in every language.
  **Added (1).** The reset step's footnote (`AppBranding.PasswordReset.missingCodeHelp`): "No code? Check the
  address. If you never finished signing up with it, sign up again."
  **Registers.** As the catalog keeps them (ru, uk, fr formal; es, pl informal; pt European formal). The Polish
  footnote avoids a gendered past tense ("Jeśli rejestracja z nim nie została dokończona"; "z tym adresem" since
  the same day, the next entry); the Portuguese one
  says "crie a conta novamente", the catalog's word for Sign up being "Criar conta"; the French one sets a
  no-break space before its question mark, as "Vous avez déjà un compte ?" does. All four are machine-written
  and **owed a native read** in six languages, with the seventeen of the entry above.
- **The cap on upcoming events, and three phrases a judge stumbled on (2026-12-23; the why in `events.md` and
  `auth-and-backend.md`, same date).** The catalog went from 1,425 to 1,427 keys, the two appended. "Too many
  upcoming events" and "You can host at most %lld upcoming events. A place frees up once one has started or is
  cancelled." (reworded the same day, the entry below) are the popup of `EVENT_LIMIT`; the body's number is `AppConfig.Events.maxHostedUpcoming` (30)
  and each language carries its plural forms as the tournaments' cap does (Russian "не более 30 предстоящих
  событий", Polish "najwyżej 30 nadchodzących wydarzeń", both pinned by
  `LocalizedCatalogTests.theEventLimitAgreesWithItsCount`); the wording follows that sibling's in each language
  ("Одновременно можно организовать не более…", "Puedes organizar como máximo…", "Vous pouvez organiser au
  plus…", "Можна організувати не більше…", "Możesz organizować najwyżej…", "Você pode organizar no máximo…").
  Three values of the password reset's copy were reworded where the judge of its screens read "with it" as
  awkward (`fix/y3-shots/JUDGE.md`, N7, under the review's folder): the footnote's "с ним" is "с этим адресом",
  its Ukrainian "з нею" is "з цією адресою" and its Polish "z nim" is "z tym adresem" (still no gendered past
  tense: "Jeśli rejestracja z tym adresem nie została dokończona"); and the Polish line of an address signed up
  before reads "został już zarejestrowany, ale nigdy nie został potwierdzony" where it read "był już
  zarejestrowany, ale nigdy niepotwierdzony". The keys are unchanged. Not changed, for the native read: the
  Russian catalog's mix of "email" and "почта" across the steps, the short last lines, and the English wording
  the judge listed (N4, N6). Machine-written, **owed a native read** with the rest of the reset's copy.
- **The `EVENT_LIMIT` sentence made true, two hints for dates, and the copy of a bubble whose uploads or files
  are gone (2026-12-23; the why in `events.md`, `tournaments.md` and `chat.md`, same date).** The catalog went
  from 1,427 to 1,431 keys: two out, six in, all by one script kept with the review
  (`fix/y3g-proofs/catalog-y3g.py` under the review's folder; it asserts the round-trip shape and a second run
  changes nothing). Out: "You can host at most %lld upcoming events. A place frees up once one has started or
  is cancelled." and "The upload didn't finish. Remove it and add it again.". In: "You can host at most %lld
  upcoming events. A place frees up once one of them has started." (each language's first sentence and its
  plural forms kept as they were, the second sentence cut to the start alone: "…когда одно из них начнётся.",
  "…cuando uno de ellos ha comenzado.", "…quand l’un d’eux a commencé.", "…коли одна з них розпочнеться.",
  "…gdy jedno z nich się rozpocznie.", "…quando um deles começa."); "Pick a time within the next %lld years"
  (`AppBranding.Forms.tooFarAhead(years:)`, the number `AppConfig.TimeWindow.futureYears`, 2; plural forms in
  every language, the Slavic ones as the too-soon hint is built: "не позже чем через 2 года", "не пізніше ніж
  через 2 роки", "nie później niż za 2 lata"); "Registration can't close that far back"; "The upload is no
  longer there. Tap the message to upload it again."; "Not sent. The attachment is no longer on this device."
  (the Portuguese "Não enviada", as "Not sent. Tap to retry." has it); "It is no longer on this device. Delete
  the message and send it again." (under the existing title "Attachment missing"; the French "Elle" stands for
  "la pièce jointe"). The words for an attachment and an upload are the catalog's own in each language.
  `LocalizedCatalogTests.theEventLimitPromisesNoPlaceForCancelling` holds the seven sentences to naming no
  cancelling. Machine-written, **owed a native read** with the day's other copy.
- **The reviews of the password reset: two keys gone with the claim path, six added, five values reworded
  (2026-12-24; the why in `auth-and-backend.md`, same date).** The catalog is 1,433 keys. Removed: "%@ was
  signed up before but never confirmed. We sent it a new code." and "Email confirmed. We sent %@ one more code
  to set your password." (the claim path's two subtitles), "No code? Check the address. If you never finished
  signing up with it, sign up again." (reworded, below) and "Please wait a moment before trying again." (the
  body of "Too many attempts" is the existing "Please try again later." now: the pool's limits last from
  seconds to a day). Added, in the seven languages: "If its sign-up was never finished, the email frees up
  within a day and you can sign up again." (the second sentence of "Email already in use", joined to the first
  by a space in code; each sentence stands alone in every language); "No code? Check the address. If you never
  finished signing up with it, it frees up within a day: sign up again then." (a multi-line literal in
  `AppBranding+PasswordReset.swift`, which `l10n-check.py` reads as one key); "That took too long" (the title
  of a step given up at its deadline, over the existing "Check your connection and try again."); "Resend code in
  %llds" (the unit abbreviated and not inflected, as in "Slow down a moment. Try again in %llds."); "No spaces
  at the start or end" and "At most %lld characters" (plural forms as "At least %lld characters" has them).
  Reworded as review C listed: French "Mot de passe oublié ?" takes a no-break space before the question mark,
  like the step's other French lines, so the mark cannot stand alone on a second line; "with it" for a mailbox
  is "avec cette adresse", "con esa dirección", "com esse endereço" in the new help line; the reset's subtitle
  says "мы отправили на него код", "ми надіслали на неї код", "wysłaliśmy na niego kod" where it said "there";
  Portuguese "Esqueceu a senha?" for "Esqueceu-se da senha?", four characters shorter, which keeps the action
  on the rule's line at the largest size short of the accessibility ones. The Spanish action is left as it is
  (accepted by the review). French "sous 24 heures" stands for "within a day". Machine-written, **owed a
  native read** with the rest of the reset's copy.
- **The reviews of the date limits and the chat bubble: one key gone, thirteen added (2026-12-24; the why in
  `chat.md`, `events.md`, `tournaments.md` and `auth-and-backend.md`, same date).** The catalog is 1,445 keys
  (`fix/y4f2-proofs/catalog-y4f2.py` under the review folder; a second run changes nothing). Removed: "Too many
  requests. Try again later.", replaced by a named wait. Added, in the seven languages: "A new time can't lie
  that far back" (the match schedule's hint; replaced later on 2026-12-24); "Still sending" (replaced later on 2026-12-24) and "An
  earlier try is still going through."
  (the popup of a send an earlier request still holds); "That's the limit for now" and "You've done this as
  often as you can for now." (a 429 whose wait is minutes or hours; the Russian, Ukrainian and Polish say it
  without a subject, "this cannot be done more often for now", so no gender is guessed); the waits, each a
  whole sentence joined to the one before it by a space in code: "Try again in about a minute.", "Try again in
  about %lld minutes." and "Try again in about %lld hours." (plural forms as the other counted sentences have
  them; the app names two at the least, so English needs no singular), "Try again in about an hour.", "Try
  again tomorrow."; the existing "Try again in a moment." is the shortest wait's; "Not sent. You could no
  longer write in this chat." and "Not sent. This message can't be sent as it is." (the hints of a bubble no
  repeat can send); "Stop uploading" (the menu of a bubble whose files go up again). Machine-written, **owed
  a native read**.
- **The third look at the sign-in round: one key gone, three added, two reworded (2026-12-24, the evening; the
  why in `auth-and-backend.md`, same date).** The catalog is 1,447 keys. Removed: "That took too long" (a step
  past its deadline is not over: its request may still be on its way). Added, in the seven languages: "Taking
  longer than usual" (the popup's title), "There's no answer yet. Wait a moment and try again, or go back."
  (its body, which promises no time and no cause) and "If it went through, sign in with your new password."
  (joined to that body by a space in code on the reset step alone, where the pool may have taken the password
  before its answer was lost). Reworded: "within a day" is "in about a day" in both sentences that name the
  pool's clean-up, since rose frees an address 24 to 25 hours after its sign-up: "примерно через сутки", "en
  aproximadamente un día", "au bout d’un jour environ" (it read "sous 24 heures"), "приблизно за добу",
  "mniej więcej po dobie", "ao fim de cerca de um dia". In the popup's sentence the Polish "rejestracja z nim",
  which could read as "with the password" after the sentence before it, is "rejestracja z tym e-mailem"; the
  Portuguese "com ele" is "com este e-mail", and "pode registar-se de novo" is "pode criar a conta de novo", as
  the action "Criar conta" says it. Register as the rest of each language: Spanish and Polish informal, French,
  Portuguese, Russian and Ukrainian formal. Machine-written, **owed a native read** with the rest of the
  reset's copy. Measured in `PasswordRuleRowInkTests`: in Spanish, whose "¿Olvidaste tu contraseña?" is the
  longest action, the rule's line about spaces has no room beside it on phones up to 402 pt wide at the default
  size (`design-and-ui.md`, same date); a shorter Spanish line would end that and is the owner's to choose.
- **The last polish of the date limits and the bubble: three keys gone, two added, five Ukrainian values reworded
  (2026-12-24, the evening; the why in `chat.md` and `tournaments.md`, same date).** The catalog is 1,446 keys
  (`fix/y4f3b-proofs/catalog-y4f3b.py` under the review folder; a second run changes nothing). Removed: "A new
  time can't lie that far back", "Still sending", "Not sent. You could no longer write in this chat." Added:
  "Pick a time no more than %lld hours back" (the match form's hint, plural forms as the far side's "Pick a time
  within the next %lld years" has them; the app names 23, the form for a few in Russian, Ukrainian and Polish)
  and "Not sent yet" (the title of a held send's popup). Reworded: the Ukrainian of the five sentences that say
  "in a moment" read "за хвилину", in a minute, which now stood beside the rounded wait "приблизно за
  хвилину"; they read "за мить" (the review named "Try again in a moment."; the other four carried the same
  words). (Eight values carried the words, not five: the three that open their sentence with a capital, "За
  хвилину потягніть…", were missed and were reworded 2026-12-25, below.) Machine-written, **owed a native
  read** with the rest.
- **The final look: one French hint, three Ukrainian sentences and one Spanish one reworded (2026-12-25; no key
  added or removed, 1,446).** French "Pick a time no more than %lld hours back" read "Choisissez une heure
  remontant à %lld heures au plus", and with the one number the app names, "à 23 heures" is how French writes
  eleven at night; it reads "Choisissez une heure d’il y a %lld heure(s) au plus", an age, as the Spanish "de
  hace" and the Portuguese "de há" say it (the review's "dans la dernière heure" for the singular carries no
  `%lld`, which `l10n-check.py` requires of every form). `MatchScheduleDraftTests` pins "il y a 23 heures".
  Ukrainian: "Pull down to try again in a moment." and the events' and the groups' "Pull to refresh in a
  moment." began "За хвилину потягніть…", in a minute; they begin "Трохи пізніше потягніть…", as their three
  siblings (tournaments, coaches, sessions) say "трохи пізніше". The one Ukrainian "за хвилину" left is "Try
  again in about a minute.", which is a minute. Spanish "If it went through, sign in with your new password."
  read "Si se completó, …", with nothing named that was completed; it reads "Si el cambio se ha guardado,
  inicia sesión con tu nueva contraseña.", which echoes the button "Guardar la nueva contraseña" and the
  perfect the catalog uses for what has just happened (the judge of the popup's pictures, `fix/y4-popups/
  JUDGE.md` in the review folder, remark 3). Machine-written, **owed a native read** with the rest.

## 2026-12-25: one new key, "Keep looking" (review finding XA-02)

- Discover's offer to read on where the pages read last showed nothing new (`AppBranding.Groups.discoverLookFurther`,
  the empty state's button and the text button under the cards; `groups.md`, same date). ru "Искать дальше", es
  "Seguir buscando", fr "Chercher encore", uk "Шукати далі", pl "Szukaj dalej", pt "Continuar a procurar". The
  key stands after "Try another name or event type." in the catalog, not at its end. Machine-written, **owed a
  native read** with the rest. The catalog holds 1,447 keys.

## 2026-12-25 (the second fix track's second step): four new keys

- "%lld coaching sessions and requests will be cancelled" (plural in every language, after "%lld tournaments you
  organize will be cancelled"); "If you have a Premium subscription, Apple bills it. Deleting your account does
  not cancel it: cancel it in your Apple account first." (after the sentence it is the conditional of); "No access
  to the camera" and "The camera is turned off for iskra in the system settings." (after "Take a photo", worded
  after the notifications' "turned off in the system settings"). Each stands beside its relatives in the
  catalog, not at its end. Machine-written, **owed a native read** with the rest. The catalog holds 1,451 keys.

## 2026-12-26: the keys of step Y8 (the app's half of the backend's changes)

New, each beside its relatives in the catalog: "You can't reach this person" and "You no longer share a group, a
tournament, a chat or an event with them, or their account is gone."; "The score changed" and "A different score
was reported meanwhile. Check it before you confirm."; "The winner can't change" and "The next match was already
played on this result."; "Its start can't change any more."; "Correct result" and "You can correct this result.
The tournament's chat will show the change."; "The event has started, so its start can't change."
Replaced in place: the leave sentence ("You'll leave its events and tournaments, and the ones you host or run in
it will be cancelled."), "You can't start more conversations" (was "You have too many conversations") and
"You've started %lld conversations, the most an account can start." (plural in every language, was "You can have
at most %lld conversations."). French says "discussion" and Portuguese "conversa" for the tournament's chat, as
the catalog does elsewhere. Machine-written, **owed a native read** with the rest.

- **Seven keys for step Y7 (2026-12-26).** "The app's own messages" (the seal's spoken label, after "Invites and
  event reminders"); "Report person" (after "Report message", a key removed 2026-12-27 with the report of a message); "You can't enter this tournament", "The
  organiser removed you from this tournament.", "You can't join this team", "Its captain or the organiser
  removed you.", "They were removed from this tournament or banned from its group." (after "Enter the
  tournament first, or ask the organiser to send the invite."), worded after the group's and the game's
  removal sentences in each language. Machine-written, **owed a native read** with the rest. The catalog
  holds 1,471 keys.

- **Fourteen pairs of constants over one key (2026-12-26, LH-09, part 11).** Where two `AppBranding` constants
  read the same catalog key, the second now returns the first (`Photos.tryAgain` is `Groups.tryAgain`,
  `DeleteAccount.acknowledgeAction` is `AppBranding.done`, the wizard's `Create.eventName` is the form's
  `Events.Create.titlePlaceholder`, Home's segment names are the areas' titles, and nine more). No key and no
  translation changed; a pair that one day needs two wordings gets a role key, as the rule says.

- **The chat of a started tournament (2026-12-26, part 11).** Thirteen new keys: "Rejoin chat", "Remove from
  chat", "Leave this tournament's chat?", "You stay in the tournament and keep your matches. You can rejoin the
  chat later.", "They stay in the tournament and keep their matches, but can't come back to the chat.", and the
  five refusals' titles and bodies ("You can't rejoin this chat", "The organiser removed you from this
  tournament's chat.", "Not in this chat", "You're not in this tournament's chat.", "This person is not in the
  tournament's chat.", "Registration is still open", "Until the tournament starts, its chat comes and goes with
  your entry.", "The organiser can't leave their own tournament's chat."). "Leave chat", "Remove %@ from the
  chat?" and "You organise this tournament" are read in a second place in the same role. "Not in this chat" is
  one title for the caller and for somebody else, so each language words it without a person. The words follow
  the catalog's own for a chat, a tournament, an organiser and a removal in each language. Machine-written,
  **owed a native read** with the rest. The catalog holds 1,497 keys.

- **Eleven keys for the owner's answers (2026-12-26).** New: the refused sign-in of a switched-off account ("This
  account can't sign in", "It was suspended or is being deleted. To appeal a suspension, write to %@."), the line
  under the bio field of a suspended account ("While your account is suspended, other players don't see this
  text. You can remove it, but not change it."), and five of the privacy policy ("Coaching.", "Premium.", their
  two paragraphs, a fourth paragraph of "Deleting your account"). Replaced in place, same position in the
  catalog: the policy's sharing, devices and technical-logs paragraphs (the old keys are gone; each translation
  is the old one with the new clauses set in). The words follow the catalog's own in each language: a suspension
  is «заблокирован» / «заблоковано» as in "Account suspended", a session «занятие» / «заняття» / "trening" /
  "séance", a pack «пакет» / "forfait", a plan "formule" in French. "Premium." is the same in every language and
  "Coaching." in French. Polish avoids a gendered past tense ("wyłączonych przez Ciebie", "wyciszono").
  Machine-written, **owed a native read** with the rest; the privacy paragraphs also wait for Laurel's page to
  have the same sentences (`auth-and-backend.md`, this date). The catalog holds 1,505 keys.

- **The organiser's undo of a removal from a tournament's chat (2026-12-26, the night).** Eleven new keys:
  "Removed from chat" (the menu item and its page's title), "Nobody is removed", "People you remove from this
  tournament's chat show up here, and you can let them back.", "Couldn't load the list", "Removed %@" (a row's
  caption, with a date), "Let back into chat" (the long press), "Let back" (the row's button and the alert's),
  "Let %@ back into the chat?", "They can rejoin the chat themselves. The app doesn't tell them, so let them
  know.", "You can't let them back", "Only a removal you made yourself can be taken back." Two replaced in
  place, same position: the removal's message now ends "until you let them." and the refused return reads "You
  were removed from this tournament's chat." (it named the organiser, untrue of an operator's removal; each
  translation is the old one made impersonal). "To let back" is «разрешить вернуться» / «дозволити
  повернутися», "permitir volver", "laisser revenir", "pozwól wrócić", "permitir voltar"; the person let back is
  "this person" where the language would otherwise need a gender. Machine-written, **owed a native read** with
  the rest. The catalog holds 1,516 keys.

- **Two more keys replaced in place (2026-12-26, the night).** The privacy policy's "Technical logs."
  paragraph takes the served page's clause ("and your device's push token when the app unregisters it"; in each
  language "push token" as the "Your devices." paragraph has it). The second sentence of "Can't invite more
  people" for a game now reads "This event has invited as many people as it can, or isn't taking new people at
  the moment." (a game withheld while its host is suspended answers under the same code; `events.md`, this
  date). Each translation is the old one with the clause set in. Machine-written, **owed a native read**. The
  catalog holds 1,516 keys.

- **Two legal paragraphs replaced in place (2026-12-29, a moderator's read of a chat; `profile-and-feedback.md`,
  this date).** The privacy policy's "Moderation." paragraph and the terms' "Reporting and moderation"
  paragraph take the served pages' new sentences; the old keys are gone, the new ones stand at the same
  positions (729 and 66), and each translation is the old one with the new clauses set in, by one
  read-modify-write over the catalog's JSON (byte-stable before and after; no other key or value moved). The
  words follow each paragraph's own and the catalog's: a chat is «чат» / «чат» / "chat" / "czat", "discussion" in
  French and "conversa" in Portuguese, as these two paragraphs already had it; files are «файлы» / «файли» /
  "archivos" / "fichiers" / "pliki" / "ficheiros"; the audit log «журнал аудита» / «журнал аудиту» / "registro de
  auditoría" / "journal d’audit" / "dziennik audytu" / "registo de auditoria"; "to keep the service safe" as
  the paragraph's last clause has it. "A problem you ask us about" is «с проблемой, с которой вы к нам
  обратились», "un problema que nos plantees", "un problème que vous nous soumettez" (not "signalez", which
  is the word for a report there), "problem, z którym się do nas zwracasz", "um problema que nos apresente";
  "a legal duty" is «требований закона» / «вимог закону» in the two languages that would not say "legal duty"
  that way, "obligación legal", "obligation légale", "obowiązek prawny", "dever legal"; "for safety, support
  or legal reasons" names the support as help to users in ru, uk and pl («для помощи пользователям», «для
  допомоги користувачам», "w ramach pomocy użytkownikom") and as "asistencia", "assistance", "apoio".
  Machine-written, **owed a native read**, Russian included (its native pass of 2026-10-15 predates these
  sentences; the register was matched to the paragraph's own). The catalog holds 1,518 keys, before and after.

## 2026-12-29, after the review: the reset's question (review finding RA-04)

One key replaced, the count unchanged (1,518): "The current link stops working, also for people who were
removed from the chat." is gone and "Every link to this chat stops working, also for people who were removed
from it." stands in its place, since a reset ends every link of a chat. Each translation is the old one with
its subject made "every link to this chat": «Все ссылки на этот чат перестанут работать, в том числе для тех,
кого из него удалили.», "Todos los enlaces a este chat dejarán de funcionar, también para quienes fueron
expulsados.", "Tous les liens vers cette discussion ne fonctionneront plus, y compris pour les personnes qui
en ont été retirées.", «Усі посилання на цей чат перестануть працювати, зокрема й для тих, кого з нього
видалили.», "Wszystkie linki do tego czatu przestaną działać, także dla osób z niego usuniętych.", "Todos os
links para esta conversa deixam de funcionar, também para quem foi removido dela." Machine-written, **owed a
native read**, Russian included. (Superseded 2026-12-30, below: the sentence is short.)

## 2026-12-30: the reset's question made short, five of its titles shortened (the largest type size)

Why, and the pictures: `design-and-ui.md`, this date. The catalog holds 1,518 keys, before and after; one
read-modify-write over its JSON (byte-stable before and after; no other key or value moved);
`scripts/l10n-check.py` passes.

- **One key replaced.** "Every link to this chat stops working, also for people who were removed from it." is
  gone and "Every link to this chat stops working." stands at its position, with the owner's sentences: «Все
  ссылки на этот чат перестанут работать.», "Todos los enlaces a este chat dejarán de funcionar.", "Tous les
  liens vers cette discussion cesseront de fonctionner.", «Усі посилання на цей чат перестануть працювати.»,
  "Wszystkie linki do tego czatu przestaną działać.", "Todos os links para esta conversa deixam de
  funcionar." The system's alert scrolls the words it has no room for and shows no sign of it: at the largest
  type size the long sentence showed five of its six lines in English, cut where it read as finished, and two
  of eight in Russian.
- **Five translations of "Reset the invite link?" shortened** (the key and its English stay; the alert is its
  one user, `AppBranding.GroupChats.InviteLink.resetConfirmation`): «Сбросить ссылку?» (was «Сбросить
  ссылку-приглашение?», which broke as «приглашен / ие?»), «Скинути посилання?» (was «Скинути
  посилання-запрошення?»), "Zresetować link?" (was "Zresetować link z zaproszeniem?"), "¿Restablecer el
  enlace?" (was "¿Restablecer el enlace de invitación?"), "Réinitialiser le lien ?" (was "Réinitialiser le lien
  d’invitation ?", whole on three lines; on two it leaves the sentence a line more). Each now asks in the words
  of the button under it (the key "Reset link"), and the sheet's own title says that the link is an invite.
  "Repor o link de convite?" stays: two lines, whole.
- **What still breaks.** Spanish: "¿Restablecer" is wider than the alert's column at the largest size (311 pt
  for 306), so the system sets the title on three lines with a hyphen of its own, "¿Restable- / cer el /
  enlace?". "Restablecer" is the catalog's verb for a reset, on the button under the title too, and the
  catalog's Spanish questions keep their article; left as it is.
- Machine-written apart from the six sentences, which are the owner's; **owed a native read**, Russian
  included.
