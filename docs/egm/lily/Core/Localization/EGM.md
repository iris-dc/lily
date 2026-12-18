# Localization

Source: `lily/Core/Localization/`

## Overview

How copy is read in the app's language and how numbers, dates and plural rules follow its locale, for the whole process.
`AppLocale` holds the one process-wide `Context` behind a `Mutex`, because copy is read from `nonisolated` types
(`AppBranding`, `ErrorMessageMapper`, the models) that have no way to an instance; `LanguageStore` loads the user's
choice, applies it to `AppLocale` and publishes it to the views, which re-render without a relaunch; `localized(_:)` is
the one function every string goes through. The language and preference types are in `Models/`.

## Interface

- `localized(_ key: String.LocalizationValue) -> String` (`lily/Core/Localization/Localized.swift:localized`): `nonisolated`
  global function; `String(localized:bundle:locale:)` with `AppLocale.current`'s bundle and locale.
- `String.matchesSearch(_ query: String) -> Bool` (`lily/Core/Localization/String+SearchMatching.swift`): `nonisolated
  extension String`; a blank or empty query matches everything, else case- and diacritic-insensitive containment
  folded by `AppLocale.locale`, not the system's — the type pickers' one match rule (extracted from
  `WizardTypePicker`, 2026-11-15; pinned by `lilyTests/Events/EventTypeChipSubsetTests.swift`).
- `RatingNumber.text(_ rating: Double, locale: Locale) -> String` (`lily/Core/Localization/RatingNumber.swift:RatingNumber`,
  2026-12-10): `nonisolated enum`; a rating as its number to one decimal in the locale the caller names ("4.9", or
  "4,9" where the language writes it so). It stands here and not with the stars so that a model can say a rating
  without reaching into a view: `CoachFilterLine` (`lily/Features/Coaches/Models`) calls it, and the stars'
  `RatingStars.text(_:locale:)` (`lily/Core/UI/Components`) hands it the number.
- `AppLocale` (`lily/Core/Localization/AppLocale.swift:AppLocale`): `nonisolated enum`; `static var current: Context`,
  `static var locale: Locale`, `static func set(_ context: Context)` (the bundle is read through `current.bundle`). Nested
  `Context: Sendable`: `init(language: AppLanguage?, mainBundle: Bundle = .main, current: @escaping @Sendable () -> Locale = { .autoupdatingCurrent })`;
  `language: AppLanguage?`, `bundle: Bundle`, `locale: Locale`; `static locale(for: AppLanguage, current: Locale) -> Locale`.
- `LanguageStore` (`lily/Core/Localization/LanguageStore.swift:LanguageStore`): `@Observable final class` (main-actor);
  `init(store: any ChoiceStore<LanguagePreference>, launchChoice: AppLanguage? = nil, systemChoice: @escaping () -> AppLanguage = { AppLanguage.systemChoice() }, apply: @escaping (AppLocale.Context) -> Void = AppLocale.set, logger: any Logging)`;
  `private(set) var preference: LanguagePreference`, `language: AppLanguage`, `context: AppLocale.Context`;
  `locale: Locale`; `select(_ preference: LanguagePreference)`.
- Children: [Models](./Models/EGM.md).
- `AppLocale.scoped` (`lily/Core/Localization/AppLocale.swift:AppLocale.scoped`, 2026-12-18, the fixes before the
  merge): `@TaskLocal static var scoped: Context?`, a context for the current task alone, read before the process's.
  It is how a test reads the app's own copy in one language while every other test reads on in the process's:
  `AppLocale.$scoped.withValue(context) { ... }`. Nothing in the app target sets it.

## Invariants

- `AppLocale.state` is a `Mutex<Context>` (`Synchronization`) starting at `Context(language: nil)`; `current` and `set`
  take the lock, so any isolation may read copy (`AppLocale.swift:state`, `current`, `set`). (Since 2026-12-18, the
  fixes before the merge, `current` answers the task's own `scoped` context first, where a test set one, without the
  lock; the entry of that date.)
- `Context.bundle` is the fixed language's `.lproj` bundle when the build carries it, else `.main` (also for the system
  choice, so iOS applies the user's preferred languages and its English fallback). `Context.locale` is derived on every
  read: the live `.autoupdatingCurrent` while the system chooses, or the fixed language's code set over the current
  locale's components with the script cleared (region, calendar, hour cycle and units kept), so a Region change reaches
  prices and distances without a relaunch (`AppLocale.swift:Context.bundle`, `Context.locale`, `locale(for:current:)`).
- `localized` keys are the English text, so a language without the translation falls back to English; a
  `String.LocalizationValue` interpolation becomes the catalog's `%lld` or `%@` placeholder with the language's plural
  rules (`Localized.swift:localized`).
- `LanguageStore.init`: `launchChoice` (the `-app-language` argument) is used as `.fixed` for this run and never stored,
  else `store.load()`; `context` is built from `preference.fixedLanguage`, applied, and `language` resolved against the
  system choice. `select` is a no-op for an equal preference; otherwise it saves, rebuilds and applies the context, then
  updates `language`, so the store and `AppLocale` never disagree (`LanguageStore.swift:init`, `select`).
- `AppLocale.current` (2026-12-18, the fixes before the merge) is `scoped ?? state.withLock { $0 }`: a task-local
  context, where one was set, stands before the process-wide one for that task and the tasks it starts, and for
  nothing else; `set(_:)` and `LanguageStore` do not touch it, and with none set `current` reads as it did. `locale`
  and `localized(_:)` go through `current`, so both follow a scoped context. Why it exists: Swift Testing runs its
  suites concurrently in one process, so a test reads the app's own copy in a language of its own this way, while
  every other test reads on in the process's. It is a seam in shipped code that only tests set
  (`AppLocale.swift:scoped`, `current`).

## Side Effects

- Process-wide state: `AppLocale.set` replaces the shared `Context` (called by `LanguageStore` at init and on select).
- Persistence through `store.save(_:)` on select (a `ChoiceStore<LanguagePreference>`, keyed by
  `LanguagePreference.storageKey`); `store.load()` at init (`LanguageStore.swift`).
- Logging under `.localization` at info: `"Language <code> (system|chosen)"` at init and `"Language changed to <code> (...)"`
  on select (`LanguageStore.swift`).
- Reads `Bundle.main.path(forResource:ofType: "lproj")` when a fixed language is chosen (`AppLocale.swift:Context.init`).
- `AppLocale.scoped` (2026-12-18, the fixes before the merge): none in the app. A test's `withValue` binds it for the
  length of its closure and leaves the process-wide context as it is (`AppLocale.swift:scoped`).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Localization`).
- `RatingNumber` has no suite of its own: `lilyTests/Coaches/CoachFilterLineTests.swift`
  (`everyCriterionIsOnePartInTheSheetsOrder`: "4.5+ rating" in `en_IE`) reads it through the filter's line, and
  `lilyTests/UI/RatingStarFillTests.swift` (`aRatingLineIsReadAloudWithItsNumberOnce`) through `RatingStars.text(_:)`.
- `AppLocale.scoped` (2026-12-18, the fixes before the merge) is pinned by the two catalog suites that use it, under
  `./scripts/ci.sh unit`: `lilyTests/Localization/PackPluralCatalogTests.swift` (the pack copy read through
  `AppBranding` in Polish and in Spanish inside `AppLocale.$scoped.withValue`; `englishKeepsItsFormForOne` reads
  English inside it and again outside, where `AppLocale.scoped` is `nil`) and
  `lilyTests/Localization/SessionAwaitedCatalogTests.swift` (`theCoachReadsOfTheClientsAnswerNeverOfACoachs`). The
  gate: the merge gate of 2026-12-18.
