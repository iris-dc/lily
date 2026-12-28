import Foundation

/// JSON conventions shared with the backend: field names as they are, instants as ISO-8601 in UTC. The backend
/// writes second precision (`2026-09-13T17:00:00Z`); reading also accepts fractional seconds from other producers.
nonisolated enum APIJSONCoding {
    private static let fractionalInstant = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    private static let instant = Date.ISO8601FormatStyle()

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = parseInstant(text) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an ISO-8601 instant: \(text)")
            }
            return date
        }
        return decoder
    }

    /// A response read with its lists taken row by row: a bare list as the whole answer (`BareRowList`) and the lists
    /// a page type reads that way itself (`decodeRows`). The rows left out come back beside the value, for the
    /// caller to log; a decoder of its own per answer carries their note.
    static func decodeResponse<Value: Decodable>(_ type: Value.Type,
                                                 from data: Data) throws -> (value: Value, dropped: [DroppedRow]) {
        let decoder = makeDecoder()
        let dropped = DroppedRows()
        decoder.userInfo[DroppedRows.userInfoKey] = dropped
        if let list = type as? any BareRowList.Type, let rows = try list.decodeRows(from: data, with: decoder) as? Value {
            return (rows, dropped.rows)
        }
        return (try decoder.decode(type, from: data), dropped.rows)
    }

    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    /// An instant as a query parameter carries it: what the encoder writes into a body, to the second in UTC.
    static func instantText(_ date: Date) -> String {
        instant.format(date)
    }

    /// Fractional first, so `.250` is kept when present; the plain style then covers the backend's own output.
    static func parseInstant(_ text: String) -> Date? {
        (try? fractionalInstant.parse(text)) ?? (try? instant.parse(text))
    }
}
