import Foundation

/// One page of a cursor-paged list, as the backend answers `{items, nextCursor}`; a list without paging leaves the
/// cursor out, so a plain `{items}` decodes too. The items are read row by row: one this build cannot read is left
/// out of the page (`LossyRows`), never the page with it.
nonisolated struct Page<Item: Codable & Hashable & Sendable>: Codable, Hashable, Sendable {
    let items: [Item]
    /// Opaque; passed back as the `cursor` query parameter. Absent on the last page.
    let nextCursor: String?

    private enum CodingKeys: String, CodingKey {
        case items, nextCursor
    }

    init(items: [Item], nextCursor: String? = nil) {
        self.items = items
        self.nextCursor = nextCursor
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(items: try container.decodeRows(Item.self, forKey: .items),
                  nextCursor: try container.decodeIfPresent(String.self, forKey: .nextCursor))
    }
}

/// A list a backend answers bare (`[row, ...]`, from before the list was paged) or as a page (`{items, nextCursor}`):
/// either decodes, a bare list as the one page with nothing after it. The rows are read one by one in both shapes.
nonisolated struct PageOrList<Item: Codable & Hashable & Sendable>: Decodable, Sendable {
    let page: Page<Item>

    init(page: Page<Item>) {
        self.page = page
    }

    init(from decoder: any Decoder) throws {
        if (try? decoder.unkeyedContainer()) != nil {
            page = Page(items: try LossyRows<Item>(from: decoder).rows)
        } else {
            page = try Page(from: decoder)
        }
    }
}
