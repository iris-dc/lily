import Foundation
import Observation

/// The coaches the app read this session, by id, kept for a coach's page's first frame: a page whose opener holds
/// no copy of the coach (a booking's card) draws the one read last, or the one fetched ahead for it, instead of
/// opening on nothing. A hint, never the truth: the page still reads the coach. Observable, so a page that is
/// already open draws a coach the moment the fetch-ahead stores them. With a coach goes what this device calls
/// the surroundings of their spot, once a page asked: the next page of a coach without a venue says roughly
/// where from its first frame and asks nothing.
protocol CoachCache: AnyObject, Observable {
    func coach(id: String) -> Coach?
    func store(_ coach: Coach)
    func remove(id: String)
    /// What the surroundings of the coach's spot are called; `nil` until a name was stored for the spot the
    /// coach has now.
    func areaName(of coach: Coach) -> String?
    /// Keeps `name` for the coach's spot for as long as the coach is kept; a coach the cache does not hold
    /// keeps none.
    func store(areaName name: String, of coach: Coach)
}

extension CoachCache {
    /// A list's answer: every coach on it.
    func store(_ coaches: [Coach]) {
        for coach in coaches {
            store(coach)
        }
    }
}
