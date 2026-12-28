# Config

Source: `lily/Config/`

Every constant of the app, in four root enums and their extension files: `AppConfig` (non-visual: API paths and base
URLs, limits, launch arguments, feature flags, the Cognito pool), `AppBranding` (every string the user reads, through
`localized`), `DesignTokens` (sizes, opacities, durations, symbol names) and `AccessibilityIdentifiers` (what the UI
tests find controls by). Nothing here does anything: the directory holds values and pure builders, so no magic string
or number stands inline elsewhere. The directory's contract is in parts, one per family; this file holds the rules
they share and the index. A part says what each file holds, not every constant: the code is the list.

This directory must never hold logic that reads state (a store, the clock, the network), a `static let` over
`localized(...)`, an extension that is not `nonisolated`, or a value copied from another constant instead of derived
from it.

## The parts

| Part | Files | What it holds |
|---|---|---|
| [EGM-AppConfig.md](EGM-AppConfig.md) | 46 | `AppConfig` and its `+Area` files: what each holds, which constants mirror the backend's and must change with it, the launch arguments, the feature flags. |
| [EGM-AppBranding.md](EGM-AppBranding.md) | 62 | `AppBranding` and its `+Area` files: what each holds, and the catalog rules every string keeps. |
| [EGM-DesignTokens.md](EGM-DesignTokens.md) | 35 | `DesignTokens` and its `+Area` files: the scales every view shares and each feature's own tokens. |
| [EGM-AccessibilityIdentifiers.md](EGM-AccessibilityIdentifiers.md) | 37 | `AccessibilityIdentifiers` and its `+Area` files, and how the UI tests mirror them. |

Each part is whole by itself: Interface, Invariants, Side Effects, Verification.

## Interface

- `lily/Config/AppConfig.swift:AppConfig`: read as `AppConfig.<Area>.<constant>`.
- `lily/Config/AppBranding.swift:AppBranding`: read as `AppBranding.<Area>.<string>` or `.<string>(arguments)`.
- `lily/Config/DesignTokens.swift:DesignTokens`: read as `DesignTokens.<Scale>.<token>` (`Spacing`, `Radius`,
  `Duration`, `Layout`, `Opacity`, `Aurora`, `Typography`, `Symbols`).
- `lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers`: read as
  `AccessibilityIdentifiers.<name>` or `.<name>(id)`.

A feature adds its constants in an extension file named for it (`AppConfig+Coaches.swift`,
`AppBranding+Coaches.swift`, `DesignTokens+Coaches.swift`, `AccessibilityIdentifiers+Coaches.swift`), which may
extend any nested enum of the root (`AppConfig.API.Paths`, `AppConfig.LaunchArguments`, `DesignTokens.Layout`).

## Invariants

- **Every top-level declaration is `nonisolated`**: the four root enums and every `extension` in every file. The
  app target compiles with default `@MainActor` isolation; an extension without the word makes its members
  main-actor isolated and the build only warns (`lily/Config/AppConfig.swift:AppConfig`,
  `lily/Config/AppBranding.swift:AppBranding`, `lily/Config/DesignTokens.swift:DesignTokens`,
  `lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers`).
- **A string the user reads is a `static var` or a `static func` over `localized(...)`, never a `static let`**: a
  `let` would keep the language of the first read. `static let` in `AppBranding` is only for what is not
  translated: the name, separators, glyphs (`lily/Config/AppBranding.swift:name`).
- **The catalog key is the English text**; interpolations are `%lld` and `%@`; a key shared by two roles with
  different grammar gets a role key in parentheses with its own English value.
- **No magic value elsewhere.** A number, a path, a symbol name, an identifier or a string that a view, a view
  model or a service needs is declared here and read by name.
- **A value that follows another is written as that**, so they cannot drift: an alias (`Symbols.currency` is
  `Symbols.price`), a product (`Creation.minimumLeadTime` from `minimumLeadTimeMinutes`), a range's end.
- **A limit that mirrors the backend's names the backend's knob or request type in its comment**, and changes with
  it; [EGM-AppConfig.md](EGM-AppConfig.md) lists them.
- **Copy that names a limit reads the limit**, never a literal number (`AppBranding` functions take or read the
  `AppConfig` value).
- **Generated asset symbols are not used here**: `Color.lilyAccent` and `Image(.name)` are main-actor isolated and
  a `nonisolated` type cannot read them.
- **Debug-only switches are compiled out of Release**, not left false at run time where a Release build must not
  name them (`lily/Config/AppConfig+TestHost.swift:TestHost`); `LaunchArguments.isHonored` is the one run-time
  gate (`lily/Config/AppConfig.swift:isHonored`).

## Side Effects

- None. Reading a member allocates a value; an `AppBranding` member reads the string catalog through
  `localized(_:)` in the app's current language (`AppLocale`).
- `AppConfig.Logging.subsystem` and `AppConfig.Build.configuration` read the bundle and the build configuration.

## Verification

- `./scripts/ci.sh lint`: `scripts/l10n-check.py` (every `localized("...")` literal is a catalog key, every key is
  used, every language is present and translated, placeholders agree); SwiftLint's file-length limit, which is
  what splits a family into `+Area` files.
- `./scripts/ci.sh build`, then `grep "/lily/.*: warning:" build/results/build.log` prints nothing: the proof that
  no extension lost its `nonisolated` (a whole compile only).
- `./scripts/ci.sh unit`: the suites named in each part pin the values tests depend on.
