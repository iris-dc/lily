import Foundation
import Observation

/// Fetches the group behind a reference (an event's "Hosted in" badge) before the detail can show it. A group already
/// loaded stays on screen while a reload runs and when it fails.
@Observable
final class GroupLoaderViewModel {
    enum State: Equatable {
        case loading
        case loaded(SportGroup)
        /// Deleted, or private and the caller is not in it: "This group is no longer available".
        case notFound
        /// Something else went wrong; the popup said what, the screen offers to try again.
        case failed
    }

    let ref: EventGroupRef
    private(set) var state: State = .loading

    private let repository: any GroupRepository
    private let errorCenter: ErrorCenter
    private let logger: any Logging

    init(ref: EventGroupRef, repository: any GroupRepository, errorCenter: ErrorCenter, logger: any Logging) {
        self.ref = ref
        self.repository = repository
        self.errorCenter = errorCenter
        self.logger = logger
    }

    /// The view's task: fetches once. A return from a pushed screen finds the group loaded and asks for nothing; a
    /// cancelled first attempt left `.loading` and is made again.
    func loadIfNeeded() async {
        guard state == .loading else { return }
        await load()
    }

    func load() async {
        if group == nil { state = .loading }
        do {
            state = .loaded(try await repository.group(id: ref.id))
        } catch AppError.groupNotFound {
            logger.info(.groups, "Group \(ref.id) is not available to the caller")
            state = .notFound
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.error(.groups, "Loading group \(ref.id) failed: \(error)")
            if group == nil { state = .failed }
            errorCenter.report(error)
        }
    }

    /// The group once the fetch answered with it.
    var group: SportGroup? {
        if case .loaded(let group) = state { return group }
        return nil
    }

    /// The state without its group: what the screen's fades run on, so a group reloaded in place is no new phase.
    var phase: LoadPhase {
        switch state {
        case .loading: .waiting
        case .loaded: .arrived
        case .notFound: .gone
        case .failed: .failed
        }
    }
}
