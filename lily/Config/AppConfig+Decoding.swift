import Foundation

nonisolated extension AppConfig.API {
    /// Under this key the decoder of a response carries the note of the rows it left out (`DroppedRows`).
    static let droppedRowsKey = "iris.lily.dropped-rows"
}
