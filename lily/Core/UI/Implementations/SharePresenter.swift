import Foundation

/// The app's `SharePresenting`: says in the log what was asked for, hands the link to the stage, and says so
/// when the system did not take the sheet. It keeps nothing between two asks.
final class SharePresenter: SharePresenting {
    private let stage: any ShareStage
    private let logger: any Logging

    init(stage: any ShareStage, logger: any Logging) {
        self.stage = stage
        self.logger = logger
    }

    func share(_ request: ShareRequest, from anchor: ShareAnchor) {
        logger.info(.ui, "System share asked for \(request.subject)")
        stage.present(request.link, from: anchor) { [logger] isUp in
            guard !isUp else { return }
            logger.error(.ui, "The system's share sheet could not be presented for \(request.subject)")
        }
    }
}
