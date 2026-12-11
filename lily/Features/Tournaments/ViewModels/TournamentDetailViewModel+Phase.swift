import Foundation

/// What the detail and its entries list stand on, without the tournament the state carries. In an extension so the
/// view model's main file keeps the loading alone.
extension TournamentDetailViewModel {
    /// What the screen's fade runs on. It waits only when the opener knew the id and the name alone and the cache
    /// held nothing; the opener's copy and the loaded detail are one phase, so the scroll view keeps its identity,
    /// and its offset, when the fetch answers.
    var phase: LoadPhase {
        switch state {
        case .loading: .waiting
        case .previewing, .loaded: .arrived
        case .notFound: .gone
        case .failed: .failed
        }
    }
}
