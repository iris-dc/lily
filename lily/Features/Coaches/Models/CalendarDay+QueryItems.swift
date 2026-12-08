import Foundation

nonisolated extension CalendarDay {
    /// `from` and `days`, as the slots and the schedule routes both take a range of the coach's dates.
    func rangeItems(days: Int) -> [URLQueryItem] {
        [URLQueryItem(name: AppConfig.API.Query.from, value: wireText),
         URLQueryItem(name: AppConfig.API.Query.days, value: String(days))]
    }
}
