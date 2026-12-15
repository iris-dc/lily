import CoreGraphics
import Foundation
import Observation

/// The share sheet of a coach's page: who the page is of, its link, the link as a QR code drawn once on the
/// device, and Copy, which says so on its button for a moment. Nothing here asks the network. Each presentation
/// has its own model, which is what the sheet is presented by.
@Observable
final class CoachShareViewModel: Identifiable {
    let coachID: String
    let name: String
    let headline: String
    let link: URL
    /// The link as a QR code; `nil` when the device could not draw one, and the sheet shows the link alone.
    let code: CGImage?

    /// True for a moment after a copy, while the button says so.
    var justCopied: Bool { copied.isRaised }

    /// The link for the system's share, which the sheet's Share asks for.
    var shareRequest: ShareRequest { .coachPage(link, coachID: coachID) }

    private let pasteboard: any Pasteboard
    private let logger: any Logging
    private let copied: MomentaryFlag

    /// `nil` for a coach whose page has no link to hand out: an account that is gone, or an id no link carries.
    /// `draw` makes the QR code of a text; the device's own generator where none is given.
    init?(coach: Coach,
          pasteboard: any Pasteboard,
          logger: any Logging,
          sleep: @escaping Sleep = systemSleep,
          drawing draw: ((String) -> CGImage?)? = nil) {
        guard !coach.isDeleted, let link = CoachShareLink(coachID: coach.id).url else { return nil }
        coachID = coach.id
        name = coach.shownName
        headline = coach.headline
        self.link = link
        if let draw {
            code = draw(link.absoluteString)
        } else {
            code = QRCodeImage.make(encoding: link.absoluteString)
        }
        self.pasteboard = pasteboard
        self.logger = logger
        copied = MomentaryFlag(lasting: AppConfig.AssociatedLinks.copiedDuration, sleep: sleep)
        if code == nil { logger.warning(.coaches, "No QR code could be drawn for the page of coach \(coach.id)") }
        logger.info(.coaches, "Share sheet of coach \(coach.id) opened")
    }

    /// Puts the link on the pasteboard and says so on the button for `AppConfig.AssociatedLinks.copiedDuration`.
    func copy() async {
        pasteboard.copy(link.absoluteString)
        logger.info(.coaches, "Link to the page of coach \(coachID) copied")
        await copied.raise()
    }
}
