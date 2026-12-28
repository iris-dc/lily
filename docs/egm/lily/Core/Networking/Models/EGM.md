# Networking Models

Source: `lily/Core/Networking/Models/`

## Overview

The value types a backend call is made of: the request description, the error shapes, the version header value, the
empty-body and paged response wrappers, the tolerant string-kind protocol, the query items a position becomes, and,
since 2026-12-22, the target of a presigned PUT, and since 2026-12-23 the row-by-row reading of a list
(`LossyRows`), which `Page` reads its items through.
Every type is `nonisolated` and `Sendable` (the `EmptyDecodable` protocol carries no isolation attribute). Nothing here
performs network I/O.

## Interface

- `nonisolated enum HTTPMethod: String, Sendable`: `.get` (`GET`), `.post` (`POST`), `.put` (`PUT`), `.delete`
  (`DELETE`) [`lily/Core/Networking/Models/APIRequest.swift:HTTPMethod`].
- `nonisolated struct APIRequest<Response: Decodable>: Sendable`: `let method: HTTPMethod`, `let path: String`
  (absolute path under `AppConfig.API.baseURL`), `var queryItems: [URLQueryItem] = []`,
  `var body: (any Encodable & Sendable)?`, `var logPath: String?` (the path as the log shows it); factories
  `static func get(_ path:, query: = [])`, `post(_ path:, body: = nil)`, `put(_ path:, body: = nil)`,
  `delete(_ path:, logPath: = nil)` [`lily/Core/Networking/Models/APIRequest.swift:APIRequest`].
- `nonisolated struct APIErrorBody: Decodable, Equatable, Sendable`: `let code: String`, `let message: String`
  [`lily/Core/Networking/Models/APIError.swift:APIErrorBody`].
- `nonisolated enum APIError: Error, Equatable, Sendable`: `.http(status: Int, body: APIErrorBody?, retryAfter: TimeInterval? = nil)`,
  `.notHTTPResponse`, `.decodingFailed` [`lily/Core/Networking/Models/APIError.swift:APIError`].
- `nonisolated struct AppVersion: Equatable, Sendable`: `let marketing: String`, `let build: String`;
  `init(marketing:build:)`, `init(infoDictionary: [String: Any])`, `var headerValue: String`,
  `static func current(bundle: Bundle = .main) -> AppVersion` [`lily/Core/Networking/Models/AppVersion.swift:AppVersion`].
- `nonisolated extension Coordinate { var queryItems: [URLQueryItem] }`
  [`lily/Core/Networking/Models/Coordinate+QueryItems.swift:Coordinate.queryItems`].
- `protocol EmptyDecodable: Decodable { static var empty: Self { get } }`;
  `nonisolated struct NoContent: EmptyDecodable, Equatable, Sendable`;
  `nonisolated struct OptionalBody<Wrapped: Decodable & Sendable>: EmptyDecodable, Sendable { let value: Wrapped? }`
  [`lily/Core/Networking/Models/EmptyBody.swift:EmptyDecodable`, `NoContent`, `OptionalBody`].
- `nonisolated struct Page<Item: Codable & Hashable & Sendable>: Codable, Hashable, Sendable`: `let items: [Item]`,
  `let nextCursor: String?`; `init(items:nextCursor: = nil)`; since 2026-12-23 a hand-written `init(from:)` over
  private `CodingKeys` (`items`, `nextCursor`), the encoding still synthesized
  [`lily/Core/Networking/Models/Page.swift:Page`].
- `nonisolated struct LossyRows<Row: Decodable>: Decodable`: `let rows: [Row]`, `init(from:)` (2026-12-23)
  [`lily/Core/Networking/Models/LossyRows.swift:LossyRows`].
- `nonisolated struct DroppedRow: Equatable, Sendable`: `let index: Int`, `let kind: String`, `let id: String?`
  [`lily/Core/Networking/Models/LossyRows.swift:DroppedRow`].
- `nonisolated final class DroppedRows: Sendable`: `static let userInfoKey: CodingUserInfoKey` (named by
  `AppConfig.API.droppedRowsKey`), `var rows: [DroppedRow]`, `func note(_ row: DroppedRow)`
  [`lily/Core/Networking/Models/LossyRows.swift:DroppedRows`].
- `nonisolated protocol BareRowList { static func decodeRows(from data: Data, with decoder: JSONDecoder) throws -> Self }`,
  which `Array` conforms to `where Element: Decodable`
  [`lily/Core/Networking/Models/LossyRows.swift:BareRowList`].
- `nonisolated extension KeyedDecodingContainer { func decodeRows<Row: Decodable>(_ type: Row.Type, forKey key: Key) throws -> [Row] }`
  [`lily/Core/Networking/Models/LossyRows.swift:KeyedDecodingContainer.decodeRows(_:forKey:)`].
- `nonisolated protocol WireNamedKind: Hashable, Codable, Sendable { static var known: [Self]; static func unknown(_
  name: String) -> Self; init(wireName: String); var wireName: String }` with default `init(wireName:)`, `isUnknown`,
  `init(from:)` and `encode(to:)` [`lily/Core/Networking/Models/WireNamedKind.swift:WireNamedKind`].
- `nonisolated struct UploadTarget: Hashable, Codable, Sendable`: `let url: URL`, `let headers: [String: String]`
  (2026-12-22: moved from `lily/Features/Chat/Models/UploadTicket.swift`, since a chat attachment's ticket and a
  photo's both name one) [`lily/Core/Networking/Models/UploadTarget.swift:UploadTarget`].

- **2026-12-24.** `nonisolated struct UnreadableList: Error, Equatable, Sendable` (`kind`, `count`)
  [`lily/Core/Networking/Models/LossyRows.swift:UnreadableList`].

- **2026-12-24, the last polish.** `APIError.retryAfterSeconds(_:)`: the `Retry-After` header as whole seconds, at most
  `AppConfig.Waits.longest`; anything else `nil` [`lily/Core/Networking/Models/APIError.swift:APIError.retryAfterSeconds`].
- **2026-12-25 (part 2).** `APIError.isUnauthorized: Bool`: true for `.http` with
  `AppConfig.API.unauthorizedStatus`, whatever its body; what the client reads to renew a refused token
  [`lily/Core/Networking/Models/APIError.swift:APIError.isUnauthorized`].
- **2026-12-26.** `[lily/Core/Networking/Models/Page.swift:PageOrList]`: `nonisolated struct PageOrList<Item: Codable
  & Hashable & Sendable>: Decodable, Sendable` with `let page: Page<Item>`, `init(page:)` and `init(from:)`.

## Invariants

- `AppVersion.init(infoDictionary:)` reads `AppConfig.Version.marketingKey` and `AppConfig.Version.buildKey`; a missing
  component becomes `AppConfig.Version.unknownComponent`. `headerValue` is `"<marketing> (<build>)"`
  [`AppVersion.swift:AppVersion.init(infoDictionary:)`, `AppVersion.swift:AppVersion.headerValue`].
- `Coordinate.queryItems` uses the `coarse` position, prints each component with
  `String(format: "%.<AppConfig.Events.positionPrecision>f")` (so the separator is always `.`), under the names
  `AppConfig.API.Query.latitude` and `AppConfig.API.Query.longitude`
  [`Coordinate+QueryItems.swift:Coordinate.queryItems`].
- `NoContent.init(from:)` ignores whatever is in the body; `OptionalBody.init(from:)` decodes `Wrapped` from the same
  decoder (not nested under a key); both answer `empty` for an empty body through the client
  [`EmptyBody.swift:NoContent.init(from:)`, `EmptyBody.swift:OptionalBody.init(from:)`].
- `Page.nextCursor` is optional: absent on the last page, and a plain `{items}` decodes
  [`Page.swift:Page`].
- A list is read row by row (2026-12-23). `LossyRows.init(from:)` decodes the JSON array element by element: an
  element that decodes as `Row` is kept, in order; one that does not (an instant the app cannot parse, a strict
  kind it does not know, a `null`) is left out, and when the decoder's `userInfo` holds a `DroppedRows` under
  `DroppedRows.userInfoKey` it is noted there as a `DroppedRow`: its index in the array as answered, `kind` =
  `String(describing: Row.self)`, and `id` = the element's own `id` when it is an object with a string `id`, else
  `nil`. Nothing else of the element is kept. A decoder without the note drops the row all the same. A value that
  is no array throws, as does a missing key through `decodeRows(_:forKey:)`: only rows are lossy, never the list
  [`LossyRows.swift:LossyRows.init(from:)`, `LossyRows.swift:KeyedDecodingContainer.decodeRows(_:forKey:)`].
- `Page.init(from:)` reads `items` through `decodeRows` and `nextCursor` with `decodeIfPresent`; a page whose every
  row is unreadable is an empty page with its cursor [`Page.swift:Page.init(from:)`].
- `Array.decodeRows(from:with:)` decodes the whole body as `LossyRows<Element>` and answers its rows
  [`LossyRows.swift:Array.decodeRows(from:with:)`].
- `DroppedRows` keeps its notes behind a `Mutex`, so it is `Sendable` as `JSONDecoder.userInfo` asks
  [`LossyRows.swift:DroppedRows`].
- `WireNamedKind` requires `static var known: [Self]`, `static func unknown(_ name: String) -> Self` (a `case
  unknown(String)` satisfies it) and `wireName`; the extension's default `init(wireName:)` answers the first of
  `known` with that name, else `unknown(name)`, and `isUnknown` is `self == Self.unknown(wireName)`, so a kept name
  never passes for the case it spells. It encodes and decodes as one string through a single-value container, so a
  conformer's `unknown` case keeps any name this build does not know instead of failing the payload
  [`WireNamedKind.swift:WireNamedKind.init(wireName:)`, `WireNamedKind.swift:WireNamedKind.isUnknown`,
  `WireNamedKind.swift:WireNamedKind.init(from:)`, `WireNamedKind.swift:WireNamedKind.encode(to:)`].
- `APIError.http.retryAfter` is the `Retry-After` header in seconds when the response carried one
  [`APIError.swift:APIError.http`].
- `UploadTarget` is one presigned PUT: the URL and exactly the headers the signature covers (`Content-Type`,
  `Content-Length`, `x-amz-meta-uploader`), which the uploader sends as they are, adding none and dropping none
  (`lily/Core/Networking/PresignedPut.swift`) [`UploadTarget.swift:UploadTarget`].

- **2026-12-24, a list that keeps none of its rows fails.** `LossyRows.init(from:)` throws
  `UnreadableList(kind:count:)` when the list had one row or more and none decodes, and notes nothing then; a
  list that loses some rows keeps the rest and notes each dropped one; an empty list is empty
  [`lily/Core/Networking/Models/LossyRows.swift:LossyRows.init`]. So `Page`, `InboxPage.items` and a bare list
  fail whole in that case, on the wire and from a snapshot on disk alike.
- **2026-12-26.** `PageOrList.init(from:)` reads an unkeyed container as a bare list (`LossyRows`, the one page, no
  cursor) and anything else as `Page`; the rows are read one by one in both shapes.

## Side Effects

- `AppVersion.current(bundle:)` reads `bundle.infoDictionary` [`AppVersion.swift:AppVersion.current(bundle:)`].
- Otherwise none (pure values).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Networking`)
- The row-by-row reading is pinned through the client by `lilyTests/Networking/LossyRowsTests`
  (`aPageWithARowTheAppCannotReadYieldsTheOtherRows`, `aPageWhoseEveryRowIsUnreadableIsEmpty`,
  `aBareListLeavesOutTheRowsTheAppCannotRead`, `aPageWhoseItemsAreNoListStillFails`,
  `aDecoderWithNoNoteStillLeavesTheRowOut`, `aPageIsWrittenAsItWasRead`).
- `UploadTarget` is pinned where a ticket is decoded and sent: `lilyTests/Profile/ProfilePhotoTests`
  (`aTicketDecodesAsTheContractShowsIt`), `lilyTests/Media/PhotoWireTests`
  (`anUploadIsTwoPutsWithTheTicketsHeadersTheSmallCopyFirst`) and the chat's upload suites under `lilyTests/Chat`.

- **2026-12-24.** `LossyRowsTests` (`aPageWhoseEveryRowIsUnreadableFailsUnderOneErrorLine`,
  `aPageOfOneUnreadableRowFails`, `anEmptyPageStaysEmpty`, `aBareListWhoseEveryRowIsUnreadableFails`,
  `anInboxPageWhoseEveryNoticeIsUnreadableFails`, `aDecoderWithNoNoteFailsOnAListItReadsNoneOf`,
  `aPageIsWrittenUnderTheWiresKeys`, and the three strict lists: `aChatPageWithAnUnreadableRowFailsWhole`,
  `thePollsCountsWithAnUnreadableRowFailWhole`, `thePacksWithAnUnreadableRowFailWhole`).

- **2026-12-24, the last polish.** `RetryAfterHeaderTests.whatIsNoCountOfSecondsIsNoHeader`, `.wholeSecondsUpToAWeekAreKept`, `.noHeaderIsNoWait`.
- **2026-12-26** (compiled, not run). `OwnGamesPageTests` (both shapes, a row that cannot be read left out).
