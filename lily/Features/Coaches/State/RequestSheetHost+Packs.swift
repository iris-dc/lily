import Foundation

/// The host of "Get a pack": what stands on its sheet is the request's own model.
typealias PackRequestSheetHost = RequestSheetHost<PackRequestViewModel>

extension RequestSheetHost: PackSheetRaising where Standing == PackRequestViewModel {
    /// `fresh` is a coach as their page now reads them: a request still to send for a pack they no longer
    /// offer goes down, and the page under it shows what they offer instead.
    func takeDown(outdatedBy fresh: Coach?) {
        guard let presented, presented.isOutdated(by: fresh) else { return }
        takeDown(unsent: presented.id)
    }

    /// The page of the coach `id` closes itself, its coach gone: a request still to send goes down with the
    /// page it was asked on, and never stands over another.
    func takeDown(goneCoach id: String) {
        guard let presented, presented.coach.id == id else { return }
        takeDown(unsent: presented.id)
    }

    func cameToNothing(_ request: PackRequestViewModel) {
        forget(yielded: request.id)
    }
}
