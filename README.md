# iskra

A meetup-style iOS app for sport events: find an event near you, join it in a tap, run a group with its own chat, enter
or set up a tournament, book a session with a coach. iOS 26+, SwiftUI, Liquid Glass, dark. The code name is **lily**:
the Xcode project, scheme, module and bundle id (`iris.lily`) keep it; the home screen says iskra.

## What it does

- **Explore**: upcoming events near you, as a list or a map, filtered by sport, distance, level, date, time of day,
  how many are already in and open spots, with the public groups to discover above them.
- **Events**: create one from the "+" on Explore or the create button on Home (sport, time, place on a map, how many
  players, optional price and level), join or leave, edit your own. Signed-in users see who is in; every event has
  its own chat on the Chats tab, and its players can invite people until the start.
- **Groups and chat**: public or invite-only groups for a sport or a place, each with a chat room
  (replies, pictures, videos and files, polls, pinned messages), a roster with roles, direct invites, and events hosted
  inside the group.
- **Tournaments**: single elimination or round robin, players or teams, self-reported results that the
  other side confirms, schedules and reminders, and a chat of its own that a player may leave and rejoin once
  the tournament runs without giving up their place.
- **Coaches**: find a coach by sport, distance, price, rating and weekday, pick one of their offers and a free start
  in their week, and ask for the session; the coach approves or declines each request. Anyone becomes a coach
  (sports, offers with a length and a price paid on the spot, weekly hours, single days opened or closed on a
  grid, up to ten photos, the first as the page's cover). After a session the person who booked rates it; both
  sides are told in the inbox, by push and, for a request and what becomes of it, in their direct conversation.
- **People**: profiles with a display name you choose on Profile (a new account starts as "Player"), a photo
  (framed in a circle, made small on the device, shown in chats, rosters and lists), a few words about yourself and the
  sports you are into (asked once when you register; matching events, groups and tournaments come
  first), showing another player what you share with them (groups, games, tournaments); direct conversations,
  group chats of 3 to 50 people started from the Chats tab and joined by an invite link, an inbox for invites,
  reminders and account notices, push notifications once the Apple Developer account exists.
- **Premium**: a subscription through Apple In-App Purchase (monthly or yearly), with a mark on the subscriber's
  profile. Nothing is locked behind it yet, and it is switched off in Release builds until the App Store has the
  products.
- **Seven languages** (en, ru, es, fr, uk, pl, pt), prices in your currency, iPhone and iPad layouts.

Every configuration ships the full set but Premium: groups, chat (with conversations and the inbox) and tournaments
are on in Release too, now that live delivery has a client. CI builds the Release configuration for the simulator on every run,
so the release paths stay compiling.

## How it fits together

```
 ┌───────────────────────────┐          ┌────────────────────────────┐
 │  iskra  (this repository) │  tokens  │  Amazon Cognito            │
 │  SwiftUI, iOS 26          │◀────────▶│  user pool "lily-users"    │
 │  Home · Explore · Coaches │          │  email + password          │
 │  · Chats · profile corner │          └────────────────────────────┘
 └─────────────┬─────────────┘
               │  HTTPS, Bearer access token
               ▼
 ┌───────────────────────────┐     ┌──────────┐     ┌─────────────────┐
 │  Laurel  (iris-dc/laurel) │────▶│ DynamoDB │     │ S3 attachments  │◀─ ─ the app uploads and
 │  Spring Boot on Fargate   │     └──────────┘     └─────────────────┘     downloads straight to S3
 │  https://api.iskra.red    │────▶ presigned S3 URLs · AppSync Events (live updates; awaiting deploy) · APNs · SNS
 └───────────────────────────┘
       infrastructure as CDK:  rose  (iris-dc/rose, eu-central-1)
```

The app keeps no credentials of its own: Cognito signs people in, the backend validates the token and reads the user
id from it. Guests can browse events, public groups, tournaments and coaches without signing in. The app keeps what it has
loaded in memory and asks the backend again only when it is stale or something changed, because the backend runs on a
tight budget; the tabs' lists also keep their last answer on disk, so a launch shows them at once and refreshes
behind; pictures and files are cached on disk. What the app sends to each backend route and reads back (the request
shapes) is described in `docs/notes/auth-and-backend.md`.

## Status

Early days. Sign-in, events, groups, chat, tournaments, the inbox, languages and the iPad layouts work end to end
against the live backend. Live message delivery over AppSync Events is built on every side (the app's transport, the
backend's publisher, the CDK stack) but the realtime stack is not deployed yet, so until then the app catches up over
REST when a room opens or comes back to the foreground — and keeps doing so whenever the socket is unavailable. Push
reminders are built on every side but cannot deliver until the Apple Developer Program account exists (the steps are
in `docs/notes/inbox-people-and-push.md`). Coaches are built on every side too, and their routes (Laurel) and their two
tables (rose) are deployed; the app itself has run them on fixtures and against a backend on a Mac, not yet against the
live one (`docs/notes/coaches.md`).

## Run it

Requirements: Xcode 26.5 or newer with an iOS 26.5 simulator (and an iPad simulator for the iPad tests). No AWS
credentials are needed to run or test; signing in for real needs a network.

Open `lily.xcodeproj`, pick an iPhone simulator and run the `lily` scheme. From the terminal:

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer   # only if xcode-select points at the Command Line Tools
xcodebuild -scheme lily -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -skipPackagePluginValidation build
```

Out of the box a simulator run looks for the backend at `http://localhost:8080` and shows "You're offline" without
one. Either start Laurel on your Mac with its `local` profile (how: `docs/notes/auth-and-backend.md`, Backend; the
same note covers a physical iPhone), or add `-mock-events -mock-auth` under Product > Scheme > Edit Scheme > Run >
Arguments to run on fixtures. The shared scheme is gitignored, so your own copy may already carry `-api-base-url`.

A build for a device is `./scripts/ci.sh release-archive <build-number>` (a Release archive numbered by the caller;
every build from Xcode reports `1.0 (1)`); a release bumps the marketing version with
`xcrun agvtool new-marketing-version <x.y>`.

Useful launch arguments (debug builds only): `-mock-events` and `-mock-auth` run the app on in-memory fixtures with
no backend (`-mock-coach` beside them makes the mock user a coach); `-start-as-guest` skips the landing;
`-app-language ru` shows a language; `-api-base-url
http://<mac-name>.local:8080` points a phone at a Laurel running on your Mac; `-open-url
https://iskra.red/join#MockMorningRunnersLink` opens the app with a group chat's invite link (that one is the
mock's; a link on `api.iskra.red` is opened too). A debug build on the simulator talks to
`http://localhost:8080`; a debug build on a phone and every release build talk to `https://api.iskra.red`.

## Test it

```sh
./scripts/ci.sh unit      # unit tests, seconds
./scripts/ci.sh ui        # UI tests on an iPhone simulator, about an hour and a half
./scripts/ci.sh ui-ipad   # the iPad layout tests
./scripts/ci.sh all       # everything CI runs: lint, build, unit, release-build, ui, ui-ipad
```

Lint is SwiftLint in strict mode (`brew install swiftlint`) plus a check that every line of copy has a translation.
GitHub Actions runs the same script on every push and pull request to `main`. Logs and `.xcresult` bundles land in
`build/results/`. A second workflow fails once a month when a Swift package the app is built from has a newer release
(`scripts/package-updates.py`; what to do then is in `docs/notes/build-test-and-simulator.md`).

## Layout

```
lily/           the app: App (entry, composition root), Config (constants, copy, tokens), Core (networking,
                auth, realtime, localisation, UI components), Features (Landing, SignIn, Shell, Events, Create,
                Groups, GroupChats, Chat, Inbox, People, Tournaments, Coaches, Profile, Interests, Feedback, Premium)
lilyTests/      unit tests (Swift Testing) with fakes for every interface
lilyUITests/    end-to-end tests against the real app in a simulator
scripts/        ci.sh (lint, build, tests), the localisation check, the app-icon renderer
docs/notes/     engineering notes by area, dated
```

`AGENTS.md` holds the engineering rules (for people and coding agents); `docs/notes/` the detailed, dated notes per
area; `docs/notes/folder-layout.md` the full tree.

## Deployment

The backend and its AWS resources are deployed from the `iris-dc/rose` CDK repository; the app is built and signed
from Xcode. Details, including the Cognito pool and the first-time setup, are in `docs/notes/auth-and-backend.md`.
