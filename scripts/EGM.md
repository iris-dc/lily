# scripts

Source: `scripts/`

## Overview

Four standalone scripts and the unittests of two of them, with no package manifest. `ci.sh` (bash) is the one entry point for local runs and GitHub
Actions: lint, build, unit, UI and iPad UI stages over the `lily` scheme, with the UI test classes split into ten
shards that CI runs from archived build-for-testing products, an unsigned Release build for the simulator platform
(`release-build`, inside `all` and a CI job of its own, so a `#if DEBUG`-only symbol used from release code fails the gate
instead of an archive) and the Release archive for a device
(`release-archive`). Every xcodebuild run logs under `build/results/`, and a test stage fails unless the log proves a
test ran. `l10n-check.py` (Python, read-only) validates the two string
catalogs against every `localized("...")` call site under `lily/` and the project's usage-description settings.
`make-app-icon.swift` renders the 1024 px app icon in three appearances plus Icon Composer layers and a preview strip;
`ci.sh` does not invoke it. `test_l10n_check.py` is the unittest for `l10n-check.py` and runs inside `lint`.
`package-updates.py` (Python, read-only) names every Swift package of `Package.resolved` that has a newer release;
the monthly workflow `.github/workflows/package-updates.yml` runs it, `ci.sh` does not. `test_package_updates.py`
is its unittest, over fixtures with no network, and runs inside `lint` and in that workflow.

## Interface

### `ci.sh`

- Usage `./scripts/ci.sh [STAGE] [SHARD]`: `STAGE="${1:-all}"`, `SHARD="${2:-}"` (`scripts/ci.sh:STAGE`). Stages
  (`scripts/ci.sh:case "$STAGE"`):

| Stage | Runs |
|---|---|
| `lint` | `run_lint` |
| `build` | `run_xcodebuild build build` |
| `unit` | `run_unit_tests test` |
| `ui` | `run_ui_tests test` |
| `ui-ipad` | `run_ipad_ui_tests test` |
| `build-and-unit` | `run_lint`, `run_xcodebuild build build-for-testing`, `run_unit_tests test-without-building` |
| `archive-products` | `tar -czf "$PRODUCTS_ARCHIVE"` of `$PRODUCTS_DIR/Debug-iphonesimulator` and `*.xctestrun` (`COPYFILE_DISABLE=1`) |
| `restore-products` | `mkdir -p "$PRODUCTS_DIR"`, `tar -xzf "$PRODUCTS_ARCHIVE" -C "$PRODUCTS_DIR"` |
| `ui-shard <1..10 or ipad>` | `use_software_keyboard`, then `run_prebuilt_tests` on the shard's classes, or on `LilyIPadTests` for `ipad` |
| `release-build` | `run_release_build`: `build -configuration Release -destination 'generic/platform=iOS Simulator'` through `run_logged` (unsigned; no simulator runtime needed) |
| `release-archive <build-number>` | `run_release_archive`: refuses a missing or non-integer argument (usage line, `exit 2`); `xcodebuild archive -scheme lily -configuration Release -destination 'generic/platform=iOS' -archivePath "$ARCHIVE_PATH" -derivedDataPath "$DERIVED_DATA" -allowProvisioningUpdates CURRENT_PROJECT_VERSION=<n>` through `xcodebuild_logged` (no `CODE_SIGNING_ALLOWED=NO`); fails unless the archive's `CFBundleVersion` equals `<n>` |
| `all` | `run_lint`, build-for-testing, then unit as `test-without-building`, `run_release_build`, then ui and ui-ipad as `test-without-building` |
| other | usage line to stderr, `exit 2` |

- Environment variables (`scripts/ci.sh:RESULTS_DIR`): `RESULTS_DIR` (default `build/results`), `DERIVED_DATA`
  (`build/DerivedData`; `PRODUCTS_DIR="$DERIVED_DATA/Build/Products"`), `PRODUCTS_ARCHIVE` (`build/products.tgz`),
  `ARCHIVE_PATH` (`build/lily.xcarchive`, what `release-archive` writes),
  `XCODEBUILD_DESTINATION` (replaces the resolved iPhone destination in `run_xcodebuild`), `DESTINATION` and
  `IPAD_DESTINATION` (a pre-resolved `platform=iOS Simulator,id=<udid>`), `SWIFTLINT_VERSION` (pin checked by
  `require_swiftlint`). No `TEST_RUNNER_*` variable is read.
- Constants: `SCHEME="lily"`, `UNIT_TARGET="lilyTests"`, `UI_TARGET="lilyUITests"`, `IPAD_UI_TEST_CLASS="LilyIPadTests"`,
  `UI_BASE_CLASS="LilyUITestCase"`, `APP_BUNDLE_ID="iris.lily"`, `WARM_UP_SECONDS=8`, `CI_TEST_ITERATIONS=2`,
  `WARM_UP_TEST_IPHONE="lilyUITests/LilySmokeTests/testPrimaryActionReachesExploreFeed"`,
  `WARM_UP_TEST_IPAD="lilyUITests/LilyIPadTests/testLandingPlacesTheMiniatureBesideTheCopyOnIPad"`,
  `WARM_UP_TEST_SECONDS=300`, `APP_FOLDER="lily"`, `PRIVACY_MANIFEST="lily/PrivacyInfo.xcprivacy"`, `CONSOLE_FILTER`
  (the `grep -E` shown on the console:
  `error:|/lily/.*: warning:|Test Suite .* (passed|failed)|Test Case .* (passed|failed)|Executed|Test case .* (passed|failed)|\*\* .* (SUCCEEDED|FAILED) \*\*`).
- `UI_SHARDS` (`scripts/ci.sh:UI_SHARDS`), ten entries since 2026-12-24 (the nine of 2026-12-18 had grown:
  `LilySignInTests` to 11.5 Mac minutes, `LilyCoachSetupTests` to 17 walks, and `LilyPremiumTests` had joined
  its shard untimed; a tenth shard and a regrouping keep each under the limit with room to grow):
  1 `LilyChatTests LilyStateTests`; 2 `LilyTournamentTests LilyGroupChatTests`; 3 `LilySignInTests
  LilyPremiumTests`; 4 `LilySmokeTests LilyPeopleTests`; 5 `LilyEventEditTests LilyProfileTests`;
  6 `LilyCoachSetupTests`; 7 `LilyCoachingTests LilyDiscoverTests LilyLanguageTests`; 8 `LilyCoachSessionsTests
  LilyRosterTests LilyCoachReviewTests`; 9 `LilyCoachBookingTests LilySettingsTests`; 10 `LilyCoachesTests
  LilyGroupsTests`. The minutes behind the grouping, and which of them were measured when, are in
  `docs/notes/build-test-and-simulator.md` (2026-12-24, the third look)
  (the placement is by measured running time, at most
  about 18 minutes of tests a shard on a Mac; the array is the truth, and `check_ui_shards` holds every class to
  exactly one entry). The six classes of the coaches feature:
  `LilyCoachesTests` (since 2026-12-06, the Coaches tab's class), `LilyCoachBookingTests` (since 2026-12-07,
  booking a session: the schedule, the request, its withdrawal, the packs a player asks for),
  `LilyCoachSessionsTests` (since 2026-12-16, split from it: My sessions, a session's own page and the cards a
  session leaves), `LilyCoachingTests` (since 2026-12-07, the coach's side on the Coaching pane: requests, the
  sessions and their pages), `LilyCoachSetupTests` (since 2026-12-16, split from it: becoming a coach, the
  coach's hours, offers and packs, profile and share) and `LilyCoachReviewTests` (since 2026-12-07, slice Y5 of
  the coaches plan: the review prompt and a posted review, "Write a review" and a review's report, and a
  request's notice opening Coaching and the conversation that shows the request). A shard is whole classes, so
  a class that outgrows about 16 Mac minutes is split in two, as these two were.
- Functions: `pick_device <family> <preferred>` (last available device matching `preferred`, else the family's last),
  `device_name <udid>`, `destination_udid <destination>`, `show_xcode_version`, `resolve_iphone_destination`
  (prefers `iPhone 17 Pro (`), `resolve_ipad_destination` (prefers `iPad Pro 13-inch`), `warm_up_simulator <udid>`,
  `xcodebuild_logged <label> [xcodebuild args]` (one invocation: log, console filter, tail on failure),
  `run_logged <label> <action> [args]`, `run_release_archive <build-number>`, `run_release_build`, `check_app_folder`,
  `report_retried_tests <label> <log>`, `run_xcodebuild <label> <action> [args]`,
  `require_executed_tests <label> <log>`, `check_executed_tests_gate`,
  `run_prebuilt_tests <label> <destination> <warm_up_test> [args]`, `warm_up_test_session`, `check_warm_up_tests`,
  `ui_test_classes [dir]`, `check_ui_test_classes_grep`, `check_ui_shards`, `ui_shard_only_testing <index>`,
  `require_swiftlint`, `run_lint`, `use_software_keyboard`, `run_unit_tests <action>`, `run_ui_tests <action>`,
  `run_ipad_ui_tests <action>`.
- `run_lint` (`scripts/ci.sh:run_lint`), in order: `require_swiftlint`; `swiftlint --strict --quiet --reporter emoji`;
  `python3 -I scripts/test_l10n_check.py`; `python3 -I scripts/l10n-check.py`;
  `python3 -I scripts/test_package_updates.py`; `check_app_folder` (the find under `lily/` with the manifest
  exception and hidden files skipped, then `plutil -lint` of the manifest); `check_export_compliance`;
  `check_no_home_paths`; `check_mock_world_is_debug_only`; `check_ui_test_classes_grep`; `check_ui_shards`;
  `check_warm_up_tests`; `check_executed_tests_gate`.
- xcodebuild flags (`scripts/ci.sh:xcodebuild_logged`, `scripts/ci.sh:run_logged`): every run passes
  `-skipPackagePluginValidation`, and every run but `release-archive` `CODE_SIGNING_ALLOWED=NO`;
  test actions add `-parallel-testing-enabled NO -resultBundlePath "$RESULTS_DIR/<label>.xcresult"`; `run_xcodebuild`
  adds `-scheme lily -destination <...> -derivedDataPath "$DERIVED_DATA"`; `run_prebuilt_tests` adds
  `-xctestrun <file> -retry-tests-on-failure -test-iterations 2`; `run_unit_tests` passes `-only-testing:lilyTests`,
  `run_ui_tests` `-only-testing:lilyUITests`, `run_ipad_ui_tests` `-only-testing:lilyUITests/LilyIPadTests`.

### `l10n-check.py`

- Invocation `python3 -I scripts/l10n-check.py`, no arguments; `main()` prints one line per problem and returns 1 if
  any, else 0 (`scripts/l10n-check.py:main`). Inputs: `lily/Localizable.xcstrings`, `lily/InfoPlist.xcstrings`,
  `lily.xcodeproj/project.pbxproj`, every `lily/**/*.swift`.
- `LANGUAGES = ["ru", "es", "fr", "uk", "pl", "pt"]`; `BRAND_KEYS = {"CFBundleDisplayName", "CFBundleName"}`
  (`scripts/l10n-check.py:LANGUAGES`).
- Functions: `literals()` (literal to the set of files using it), `joined(block)` (a multi-line literal as Swift
  reads it), `pattern(literal)` (an anchored regex over keys where each `\(...)` stands for one placeholder),
  `placeholders(text)`, `values(localization)` (the value and its plural variants), `literal_problems(strings, literals)`,
  `translation_problems(strings, languages, source_only, catalog)`, `usage_keys(pbxproj_text) -> {configuration: set}`
  (the `NS...UsageDescription` names each configuration sets, the project's and the targets' blocks of one name
  merged), `infoplist_problems(strings, keys_by_configuration)`, `parity_problems(keys_by_configuration)`.
- Constants: `SHIPPING_CONFIGURATIONS = {"Release", "Staging"}`, `DEVELOPMENT_CONFIGURATION = "Debug"`
  (`scripts/l10n-check.py:SHIPPING_CONFIGURATIONS`).
- Regexes: `LITERAL`, `MULTILINE`, `INTERPOLATION`, `PLACEHOLDER = %(?:\d+\$)?(?:lld|ld|d|@|lf|f|s)`,
  `USAGE_KEY = INFOPLIST_KEY_(NS\w+UsageDescription)`,
  `BUILD_CONFIGURATION = buildSettings = \{(.*?)\};\s*name = \"?([^\";]+)\"?;` (a block closes at its own name,
  quoted or not, whatever the name) (`scripts/l10n-check.py:LITERAL`).

### `package-updates.py`

- Invocation `python3 -I scripts/package-updates.py`, no arguments; `main()` prints one line per finding and
  returns 1 when a package is behind or could not be judged, else 0 (`scripts/package-updates.py:main`). Input:
  `lily.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` (`scripts/package-updates.py:RESOLVED`).
- Functions, all over data but one: `pins(resolved_text)` (identity, location, version), `release(name)` and
  `releases(listing_text)` (the tags that are plain semantic versions), `judgement(identity, pinned, found, held)`,
  `held_problems(held, identities)`, `report(resolved_text, held, list_tags)`, and `listing(location)`, the one
  that touches the network (`git ls-remote --tags`).
- Constants: `HELD` (the packages another package pins to one exact version, by identity, with the holder),
  `SCHEME = "https://"`, `LISTING_SECONDS = 60`, `GIT_ENVIRONMENT` (no prompt, no system or user git
  configuration) (`scripts/package-updates.py:HELD`).

### `make-app-icon.swift`

- `swift scripts/make-app-icon.swift [output directory]`; `outDir` defaults to `/tmp/icon/out`
  (`scripts/make-app-icon.swift:outDir`); `size = 1024`; `enum Appearance: String { any, dark, tinted }`; `enum Letter`
  and `enum Glow` hold the geometry; functions `rgb`, `makeContext`, `write`, `gradient`, `roundedSystemFont`,
  `glyphPath`, `blurred`, `drawBackground`, `drawSeams`, `drawLetter`, `drawIcon`. Outputs: `final-any.png`,
  `final-dark.png`, `final-tinted.png`, `final-layer-background.png`, `final-layer-letter.png`, `preview-strip.png`
  (780 x 420).

## Invariants

- Every UI test class found by `ui_test_classes` except `LilyIPadTests` must be in exactly one `UI_SHARDS` entry
  (`lilyUITests/<class> is in <n> UI shards; it must be in exactly one UI_SHARDS entry of scripts/ci.sh`); every name
  in `UI_SHARDS` must be declared under `lilyUITests/`; `LilyIPadTests` must be declared and in no shard;
  `.github/workflows/ci.yml` must contain `shard: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, ipad]` (`scripts/ci.sh:check_ui_shards`).
- A test action passes only if its log matches `Test [Cc]ase '.*' passed|Test run with [1-9][0-9]* tests? in .* passed`;
  otherwise `exit 1` with `every test was skipped` or `no tests were executed` (`scripts/ci.sh:require_executed_tests`).
  `check_executed_tests_gate` self-tests the gate and `report_retried_tests` on six fixture logs, and
  `check_ui_test_classes_grep` self-tests `ui_test_classes` on five fixture files; lint fails on any mismatch.
- Both warm-up test methods must exist (`grep -q "func <name>()" lilyUITests/*.swift`); the warm-up run's own verdict
  is ignored (`scripts/ci.sh:check_warm_up_tests`, `scripts/ci.sh:warm_up_test_session`).
- `swiftlint` must be installed and, when `SWIFTLINT_VERSION` is set, `swiftlint version` must equal it; the script
  runs under `set -euo pipefail`, so one violation of `swiftlint --strict` fails `lint` (`scripts/ci.sh:require_swiftlint`).
- A `ui-shard` run needs a `*.xctestrun` directly under `$PRODUCTS_DIR` (`scripts/ci.sh:run_prebuilt_tests`); `SHARD`
  must be `ipad` or an integer in `1..10`, else `exit 2` (`scripts/ci.sh:ui_shard_only_testing`). A non-zero xcodebuild
  exit aborts the script with that code after printing the log's last 40 lines (`scripts/ci.sh:xcodebuild_logged`).
- `release-archive` needs an integer build number, else `exit 2` with its usage line; it fails (`exit 1`) when the
  archive's `CFBundleVersion` differs from the number (`scripts/ci.sh:run_release_archive`).
- Every file under `lily/` must be a `*.swift`, a `*.xcstrings`, `PrivacyInfo.xcprivacy` or inside `Assets.xcassets`
  (hidden files excepted), named one per line as `lily/ ships every file it holds; <path> is not a source, a catalog or
  the privacy manifest`, and the manifest must pass `plutil -lint`. A `*.dataset` at any depth of the asset
  catalog must be named in `ALLOWED_DATASETS` (`scripts/ci.sh:check_app_folder`).
- Every build configuration that carries the app's bundle id must set
  `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO;`, so no upload is held for the export-compliance answer;
  lint fails with `<project file>: <n> of the app's <m> configurations set ...`, also when it finds no
  configuration of the app at all (`scripts/ci.sh:check_export_compliance`).
- No tracked text file, and no new file not yet committed, holds a path that names a login: a folder under
  `/Users`, or the folder Claude Code names after a checkout's path (the path with dashes). Documents write the
  home folder as `~`, the sibling checkouts as `../laurel` and `../rose`, and that folder as `<project>`.
  Nothing is allowed to stay. A failure prints the place of each such line (`file:line`, the first twenty) and
  their count, never the line itself; the pattern is first held to three lines the check builds. A tree with
  no `.git` at its root is said to have nothing tracked to read and passes; one that has a `.git` git cannot
  read fails (`git cannot read this work tree: ...`), and so does a `git grep` that ends with anything but 0
  (a match) or 1 (none): `git grep failed (exit <n>): ...` (`scripts/ci.sh:check_no_home_paths`).
- `package-updates.py`: a release is a tag that is exactly three numbers with an optional `v`; a pre-release,
  build metadata and any other name are none. A package is behind, and the run fails, when a newer release of
  the major version it is pinned at exists; a pin that is no release, a listing that failed and a `HELD` entry
  that names no package of the resolved file fail too. A newer major version and a `HELD` package are printed
  as `note:` lines and do not fail. Only an `https://` location is handed to git, with the caller's git
  configuration kept out, and what a host answers is printed without its control characters
  (`scripts/package-updates.py:judgement`, `scripts/package-updates.py:listing`).
- `l10n-check.py`: every `localized("...")` literal must match exactly one catalog key, and every key must be matched
  unless its `extractionState` is `manual` (`scripts/l10n-check.py:literal_problems`); every `Localizable.xcstrings`
  key, and every `InfoPlist.xcstrings` key outside `BRAND_KEYS`, must have all six languages, and each value's
  placeholders (plural variants included, positional prefixes ignored) must equal the key's
  (`scripts/l10n-check.py:translation_problems`); every `INFOPLIST_KEY_NS...UsageDescription` set in a shipping
  configuration (Release, Staging) must be an `InfoPlist.xcstrings` key, one set only in Debug must not be, and once
  the project has every shipping configuration (the pair is read from `SHIPPING_CONFIGURATIONS`, never named in the
  check), they must set the same usage descriptions, and a configuration named neither in `SHIPPING_CONFIGURATIONS`
  nor as `DEVELOPMENT_CONFIGURATION` is a problem in itself, never silently skipped
  (`scripts/l10n-check.py:infoplist_problems`, `scripts/l10n-check.py:parity_problems`). The script only `json.loads`
  the catalogs; it has no round-trip or formatting check.
- `make-app-icon.swift` enforces nothing beyond `try!` and force unwraps: PNG encoding, the font glyph lookup and the
  CoreImage output must succeed or the script traps (`scripts/make-app-icon.swift:write`).

## Side Effects

- `cd "$(dirname "$0")/.."` then `mkdir -p "$RESULTS_DIR"` for every stage, `lint` included (`scripts/ci.sh:cd`).
- Writes `$RESULTS_DIR/<label>.log` for labels `build`, `unit-tests`, `release-build`, `ui-tests`, `ui-ipad-tests`, `ui-shard-<N>`;
  for test actions `rm -rf` then writes `$RESULTS_DIR/<label>.xcresult`; `warm_up_test_session` writes
  `$RESULTS_DIR/<label>-warm-up.log`; derived data goes under `$DERIVED_DATA`; `archive-products` writes
  `$PRODUCTS_ARCHIVE` (`scripts/ci.sh:run_logged`, `scripts/ci.sh:archive-products`); `release-archive` removes and
  writes `$ARCHIVE_PATH` and logs to `$RESULTS_DIR/release-archive.log`; it is the one run that signs
  (`-allowProvisioningUpdates` may ask for keychain access) (`scripts/ci.sh:run_release_archive`).
- Simulator (`scripts/ci.sh:warm_up_simulator`, all `|| true`): `xcrun simctl bootstatus "$udid" -b`,
  `xcrun simctl install` of `lily.app`,
  `xcrun simctl launch "$udid" iris.lily -reset-session -mock-location -mock-auth -mock-events -freeze-aurora -app-language en`,
  `sleep 8`, `xcrun simctl terminate`;
  `warm_up_test_session` also terminates `iris.lily`. `xcrun simctl list devices available` is read-only. The script
  never calls `simctl boot`, `simctl shutdown`, `open -a Simulator` or `killall`.
- `defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false` changes the host's Simulator.app
  preference in `run_ui_tests`, `run_ipad_ui_tests` and `ui-shard` (`scripts/ci.sh:use_software_keyboard`).
- Lint spawns `swiftlint` twice (`version`, then `--strict --quiet --reporter emoji`), `python3 -I` three times,
  `find` and `plutil -lint` once each (`check_app_folder`), `git rev-parse` and `git grep` once each
  (`check_no_home_paths`), never `xcodebuild`; `check_ui_shards` reads `.github/workflows/ci.yml`; the two
  self-checks write fixtures into `mktemp -d` directories and remove them
  (`scripts/ci.sh:check_executed_tests_gate`, `scripts/ci.sh:check_ui_test_classes_grep`). No network access.
- `package-updates.py` reads `Package.resolved`, runs `git ls-remote --tags` once per package against the
  package's own host over https (no token, no API), prints to stdout and writes nothing
  (`scripts/package-updates.py:listing`). `test_package_updates.py` touches neither the network nor the disk
  beyond reading the script it tests.
- `l10n-check.py` reads the catalogs, the pbxproj and the Swift sources, prints to stdout and writes nothing
  (`scripts/l10n-check.py:main`).
- `make-app-icon.swift` creates `outDir` (`FileManager.default.createDirectory`), writes the six PNGs and prints
  `wrote <name>.png` for each; it reads SF Pro Rounded through `NSFont.systemFont(ofSize:weight:)`
  (`scripts/make-app-icon.swift:outDir`, `scripts/make-app-icon.swift:write`).

## Verification

- Run: `./scripts/ci.sh lint` (SwiftLint, then `python3 -I scripts/test_l10n_check.py`, `python3 -I scripts/l10n-check.py`,
  `python3 -I scripts/test_package_updates.py`, `check_app_folder`, `check_export_compliance`,
  `check_no_home_paths`, `check_mock_world_is_debug_only` and the four `ci.sh` self-checks).
- Run: `python3 -I scripts/test_package_updates.py` (the watcher's unittest on its own) and, with a network,
  `python3 -I scripts/package-updates.py` (the list as it stands; exit 1 while a package is behind).
- The export-compliance key as the build has it: `lilyTests/App/ExportComplianceTests.swift` reads the unit-test
  host's `Info.plist`.
- Run: `./scripts/ci.sh release-archive` and `./scripts/ci.sh release-archive abc` (both exit 2 with the usage line);
  `xcodebuild -showBuildSettings -project lily.xcodeproj -target lily -configuration Release CURRENT_PROJECT_VERSION=42 | grep CURRENT_PROJECT_VERSION`
  (42, what the archive stage passes).
- Run: `python3 -I scripts/test_l10n_check.py` (the unittest for `l10n-check.py` on its own).

- **2026-12-26 (review findings LT1-01, LT2-06, LT2-10, LT2-11, LT2-15, LT2-17, LT2-18).** `ci.sh`:
  `UNIT_TEST_LANGUAGE` ("en") is passed to the unit stage as `-testLanguage`; `ui_test_classes` lists the classes
  of `lilyUITests/` and its subfolders that derive from `LilyUITestCase` or `XCTestCase` directly or through
  another listed class, and `check_warm_up_tests` reads subfolders too; `check_app_folder` fails on a
  `*.dataset` in the asset catalog that `ALLOWED_DATASETS` does not name; `run_prebuilt_tests` takes the newest
  `.xctestrun` under the products folder; `report_retried_tests`, when `GITHUB_ACTIONS` is set, also prints a
  `::warning` annotation and appends a line to `$GITHUB_STEP_SUMMARY` when that is set (side effect: one line
  in that file). `l10n-check.py`: `translation_problems` also reports a value that is blank, a shipped language's
  value whose `state` is not `translated` (the source language's state is not asked) and a language with no
  string unit and no plural form; `usage_texts(pbxproj_text)` and `usage_text_problems(strings, texts)` report a
  shipping configuration whose usage text differs from the catalog's English value. Verification:
  `./scripts/ci.sh lint` (the self-checks hold fixtures for a class in a subfolder, two derived classes, the
  annotation and the summary line; `test_l10n_check.py` holds ten new fixtures, 45 in all), run on this date,
  also with `GITHUB_ACTIONS=true`.

### The follow-up after the merge, 2026-12-26 (part 11)

- `check_mock_world_is_debug_only` (in `lint`, after `check_app_folder`): fails on a `lily/**/Mock*.swift` file
  that does not stand whole inside one `#if DEBUG` (`is_fenced_whole`: its first line that is no blank, comment
  or import is `#if DEBUG`, the `#endif` that closes it is the file's last line, and it has no `#else` of its
  own), with `<path>: a mock file stands whole inside one #if DEBUG, from its first line of code to its last`.
  Two lists excuse the landing's fixtures and nothing else: `MOCK_FILES_IN_EVERY_BUILD` (the one file every
  build holds whole) and `MOCK_FILES_PARTLY_FENCED` (six files that fence everything but the pieces the
  landing draws from; each must still hold an `#if DEBUG` line). A name on either list that no file under
  `lily/` carries fails too (`the mock check excuses <name>, which is no file under lily/; remove the entry`).
  It also fails on a `#Preview` that opens outside an `#if DEBUG` region. No side effect
  (`scripts/ci.sh:check_mock_world_is_debug_only`, `scripts/ci.sh:is_fenced_whole`).
