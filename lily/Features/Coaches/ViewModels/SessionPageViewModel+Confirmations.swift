import Foundation

/// The writes of a session's page that ask first, and the cancel at its foot. A question is raised only while
/// its write could be sent and no other is out; the caller's word sends it the page's one way (`write`), judged
/// again by the page's own clock, since a question may stand open past the session's start.
extension SessionPageViewModel {
    /// A decline cannot be taken back, so it asks first.
    func askToDecline() {
        guard offersAnswer, !isWriting else { return }
        confirmation = .declineRequest
    }

    /// The foot's cancel: a request the coach has not answered is withdrawn at once, a confirmed session only
    /// after the confirmation.
    func askToCancel() async {
        guard !isWriting else { return }
        switch cancel {
        case .request: await cancelNow()
        case .session: confirmation = .cancelSession
        case nil: break
        }
    }

    /// The caller's word on a write that asked first.
    func confirm(_ confirmation: SessionConfirmation) async {
        switch confirmation {
        case .cancelSession:
            await cancelNow()
        case .declineRequest:
            guard offersAnswer else { return }
            await write { [writer] in await writer.decline($0) }
        case .declineProposal:
            guard answersProposal else { return }
            await write { [writer] in await writer.declineProposal($0) }
        case .withdrawProposal:
            await withdrawProposal()
        }
    }

    private func cancelNow() async {
        guard cancel != nil else { return }
        await write { [writer] in await writer.cancel($0) }
    }
}
