import Foundation
import Synchronization

/// A list of rows as the backend answers it, read row by row: a row this build cannot read (an instant it cannot
/// parse, a strict kind it does not know) is left out and noted in the decoder's `DroppedRows`, so one bad row never
/// costs the caller the whole list. A list that had rows and keeps none is no bad row but a contract that moved:
/// it fails the answer (`UnreadableList`), as an empty list would tell the caller something false. An answer that
/// is one object still fails as a whole, and so does a list that is no list.
nonisolated struct LossyRows<Row: Decodable>: Decodable {
    let rows: [Row]

    init(from decoder: any Decoder) throws {
        let attempts = try decoder.singleValueContainer().decode([Attempt].self)
        rows = attempts.compactMap(\.row)
        let kind = String(describing: Row.self)
        guard !rows.isEmpty || attempts.isEmpty else { throw UnreadableList(kind: kind, count: attempts.count) }
        guard let dropped = decoder.userInfo[DroppedRows.userInfoKey] as? DroppedRows else { return }
        for (index, attempt) in attempts.enumerated() where attempt.row == nil {
            dropped.note(DroppedRow(index: index, kind: kind, id: attempt.id))
        }
    }

    /// One element of the list: the row, or the id it carries when the row itself cannot be read.
    private struct Attempt: Decodable {
        let row: Row?
        let id: String?

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            row = try? container.decode(Row.self)
            id = row == nil ? (try? container.decode(Identified.self))?.id : nil
        }
    }

    private struct Identified: Decodable {
        let id: String
    }
}

/// A list none of whose rows could be read: what it holds and how many rows it had. Never anything of a row.
nonisolated struct UnreadableList: Error, Equatable, Sendable {
    let kind: String
    let count: Int
}

/// A row a decode left out: where it stood in its list, what the list holds and the row's id when it has one. Never
/// anything else of the row.
nonisolated struct DroppedRow: Equatable, Sendable {
    let index: Int
    let kind: String
    let id: String?
}

/// The rows one decode left out, for whoever asked for the decode to log: a reference the decoder's `userInfo`
/// carries into every list of the answer (`APIJSONCoding.decode`). A decoder without one drops rows unnoted.
nonisolated final class DroppedRows: Sendable {
    static let userInfoKey = CodingUserInfoKey(rawValue: AppConfig.API.droppedRowsKey)!

    private let noted = Mutex<[DroppedRow]>([])

    var rows: [DroppedRow] { noted.withLock { $0 } }

    func note(_ row: DroppedRow) {
        noted.withLock { $0.append(row) }
    }
}

/// A response that is a bare list of rows (`[SportEvent]`), which the client reads row by row.
nonisolated protocol BareRowList {
    static func decodeRows(from data: Data, with decoder: JSONDecoder) throws -> Self
}

nonisolated extension Array: BareRowList where Element: Decodable {
    static func decodeRows(from data: Data, with decoder: JSONDecoder) throws -> [Element] {
        try decoder.decode(LossyRows<Element>.self, from: data).rows
    }
}

nonisolated extension KeyedDecodingContainer {
    /// The list under `key`, read row by row (`LossyRows`); a missing key fails as any required key does.
    func decodeRows<Row: Decodable>(_ type: Row.Type, forKey key: Key) throws -> [Row] {
        try decode(LossyRows<Row>.self, forKey: key).rows
    }
}
