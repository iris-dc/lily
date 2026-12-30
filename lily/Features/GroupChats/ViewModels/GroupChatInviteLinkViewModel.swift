import Foundation
import Observation

/// The invite link sheet of a group chat: a link of the chat, copied or shared from there, and reset by the owner,
/// after which every link of the chat is dead but the one the reset answered. Every ask makes a new link and a
/// chat holds only so many, so the sheet asks once a session: the link it was answered is kept in memory
/// (`InviteLinkKeeping`) and shown again at the next opening. The backend ends links without a word to their
/// holders (the owner's reset on another device, the chat's cap), so a sheet that opens on a held link asks
/// once whether it still joins, and for another when it does not. A reset that went unanswered is owed
/// (`InviteLinkKeeping.owesReset`): until a reset is answered the sheet shows no link as the chat's, at this
/// opening or the next, and its retry makes the reset, since an ask would end no link. The link is a secret
/// (whoever holds it may join), so every log line here names the chat and never the link.
@Observable
final class GroupChatInviteLinkViewModel {
    /// The link this session was answered for the chat; `nil` until an ask lands, and again once a reset left
    /// it unknown whether the link still joins.
    private(set) var link: URL?
    private(set) var isLoading = false
    /// No link is held and the sheet offers another try: an ask failed, or a reset is owed.
    private(set) var loadFailed = false
    private(set) var isResetting = false
    /// Only the owner ends the link.
    let canReset: Bool

    /// True for a moment after a copy, while the button says so.
    var justCopied: Bool { copied.isRaised }

    /// What the sheet shows, without the link itself, so a reset swaps the link in place: the link once one is
    /// held, the retry after a read that failed, else the wait for the read.
    var phase: LoadPhase {
        if link != nil { return .arrived }
        return loadFailed ? .failed : .waiting
    }

    /// The link for the system's share once one is held. The log names it by the chat alone: the link is a secret.
    var shareRequest: ShareRequest? {
        link.map { ShareRequest(link: $0, subject: "the invite link of group chat \(chatID)") }
    }

    private let chatID: String
    private let repository: any GroupChatRepository
    private let links: any InviteLinkKeeping
    private let pasteboard: any Pasteboard
    private let logger: any Logging
    private let gate: WriteGate
    private let copied: MomentaryFlag
    /// The link the session held as the sheet opened, until it was asked whether it still joins.
    @ObservationIgnored private var linkToCheck: URL?

    init(chat: SportGroup,
         repository: any GroupChatRepository,
         links: any InviteLinkKeeping,
         pasteboard: any Pasteboard,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         sleep: @escaping Sleep = systemSleep) {
        chatID = chat.id
        canReset = chat.role == .owner
        let held = links.link(of: chat.id)
        link = held
        linkToCheck = held
        loadFailed = chat.role == .owner && links.owesReset(of: chat.id)
        self.repository = repository
        self.links = links
        self.pasteboard = pasteboard
        self.logger = logger
        copied = MomentaryFlag(lasting: AppConfig.AssociatedLinks.copiedDuration, sleep: sleep)
        gate = WriteGate(category: .groups, logger: logger, tryAgainDelay: tryAgainDelay, report: { errorCenter.report($0) })
    }

    /// A reset the person asked for is still owed, and still theirs to make.
    private var owesReset: Bool { canReset && links.owesReset(of: chatID) }

    /// Asks for a link when none is held: a call while one is out, or once a link is held, is dropped, so a sheet
    /// that opens again spends none of the chat's links. A link held from an earlier opening is first asked,
    /// once, whether it still joins (`dropIfDead`). The ask makes a link, so it goes through the gate like a
    /// write (one `TRY_AGAIN` repeat, a dismissed sheet quiet); a failure, the route's used-up allowance included,
    /// reaches the popup and leaves the sheet on its retry. Nothing is asked while a reset is owed: the sheet
    /// stands on its retry, and writes nothing by itself as it opens.
    func load() async {
        guard !isLoading, !owesReset else { return }
        isLoading = true
        defer { isLoading = false }
        if let held = linkToCheck {
            linkToCheck = nil
            await dropIfDead(held)
        }
        guard link == nil else { return }
        loadFailed = false
        let what = "Asking for an invite link of group chat \(chatID)"
        await gate.run(what, settling: { _ in noteLoadFailure() }, {
            hold(try await repository.inviteLink(chatID: chatID))
            logger.debug(.groups, "Invite link of group chat \(chatID) answered")
        })
    }

    /// The link on screen is the one the session keeps.
    private func hold(_ answered: URL) {
        link = answered
        links.keep(answered, of: chatID)
    }

    /// Asks the preview, a read that makes no link, whether `held` still joins. Only the backend's word that it
    /// does not takes it off the screen and out of the session's memory; any other answer, and a check that
    /// could not be made, leaves it where it is and says nothing. A link that took its place meanwhile (a
    /// reset) is left alone.
    private func dropIfDead(_ held: URL) async {
        guard let token = GroupChatInviteLink(url: held)?.token else { return }
        do {
            _ = try await repository.previewInvite(token: token)
            logger.debug(.groups, "Invite link of group chat \(chatID) held from an earlier opening still joins")
        } catch AppError.inviteLinkNotFound {
            guard link == held else { return }
            link = nil
            links.forget(chatID: chatID)
            logger.info(.groups, "Invite link of group chat \(chatID) held from an earlier opening joins no longer: "
                + "asking for another")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.debug(.groups, "Invite link of group chat \(chatID) could not be checked and is kept: "
                + "\(AppError.wrapping(error))")
        }
    }

    /// The gate asks its `settling` about a real failure alone, never about a cancellation, so the failure is noted
    /// there; `false` leaves it to the popup.
    private func noteLoadFailure() -> Bool {
        loadFailed = true
        return false
    }

    /// The sheet's retry: the reset that is owed, else another ask.
    func retry() async {
        if owesReset {
            await resetOwed()
        } else {
            await load()
        }
    }

    /// Ends every link of the chat and shows the one that joins from then on; a call while one is out is dropped.
    /// A refusal says the links stand, and the one on screen stays under the popup. An answer that was lost says
    /// nothing, and asking for a link would not either (that is always a new one), so the reset is made once more
    /// (`resetAgain`).
    func reset() async {
        guard canReset, !isResetting, link != nil else { return }
        isResetting = true
        defer { isResetting = false }
        let what = "Resetting the invite link of group chat \(chatID)"
        await gate.run(what, settling: { await resetAgain(what, after: $0) }, {
            hold(try await repository.resetInviteLink(chatID: chatID))
            logger.info(.groups, "Invite link of group chat \(chatID) reset")
        })
    }

    /// Puts the link on the pasteboard and says so on the button for `AppConfig.AssociatedLinks.copiedDuration`.
    /// The link lets its holder into the chat, so it is copied for this device alone and for a while.
    func copy() async {
        guard let link else { return }
        pasteboard.copy(secret: link.absoluteString, for: AppConfig.InviteLinks.copyLifetime)
        logger.debug(.groups, "Invite link of group chat \(chatID) copied")
        await copied.raise()
    }

    /// The reset's answer was lost, so the link on screen may be dead already. The reset is made once more: two
    /// resets leave one live link as one does, and the second's answer is that link. When it gives no answer,
    /// or is refused, nothing says whether the link held still joins, nor whether the others were ended: it is
    /// held no longer, here and for the session, the reset is owed, and the sheet stands on its retry, which
    /// makes it again (`resetOwed`). Only a repeat refused for good leaves a retry that asks.
    /// `true` when the repeat was answered; anything else leaves the first failure to the popup.
    private func resetAgain(_ what: String, after error: any Error) async -> Bool {
        guard (error as? AppError)?.leavesInviteLinkOutcomeUnknown == true else { return false }
        logger.info(.groups, "\(what): the answer was lost, resetting once more")
        do {
            hold(try await LostRace.attemptTwice(delay: gate.tryAgainDelay, logger: logger, category: .groups, retrying: what) {
                try await repository.resetInviteLink(chatID: chatID)
            })
            logger.info(.groups, "Invite link of group chat \(chatID) reset by the repeat")
            return true
        } catch {
            link = nil
            loadFailed = true
            let isOff = AppError.wrapping(error).refusesInviteLinkResetForGood
            if isOff {
                links.forget(chatID: chatID)
            } else {
                links.noteResetOwed(of: chatID)
            }
            logger.warning(.groups, "Invite link of group chat \(chatID) is held no longer: its reset's answer was lost "
                + "and the repeat failed (\(AppError.wrapping(error))); the reset is \(isOff ? "off" : "owed")")
            return false
        }
    }

    /// The reset the person asked for, made again from the sheet's retry: its answer is the one link that joins
    /// from then on, and settles it. A failure reaches the popup and leaves the retry standing with the reset
    /// still owed, unless the backend's word is that this person resets nothing here: then the retry asks.
    private func resetOwed() async {
        guard !isResetting, !isLoading else { return }
        isResetting = true
        loadFailed = false
        defer { isResetting = false }
        let what = "Resetting the invite link of group chat \(chatID), as owed"
        await gate.run(what, settling: { dropOwedResetIfRefusedForGood($0) }, {
            hold(try await repository.resetInviteLink(chatID: chatID))
            logger.info(.groups, "Invite link of group chat \(chatID) reset: the reset owed is settled")
        })
        loadFailed = link == nil
    }

    /// `false` always: the failure is the popup's.
    private func dropOwedResetIfRefusedForGood(_ error: any Error) -> Bool {
        guard AppError.wrapping(error).refusesInviteLinkResetForGood else { return false }
        links.settleReset(of: chatID)
        logger.info(.groups, "The reset owed for group chat \(chatID) is off: this person resets nothing there")
        return false
    }
}

extension AppError {
    /// A lost connection, or the invite link routes' fallback for an answer without a known code: the backend may
    /// have joined the caller or replaced the link before either. Read by both link view models.
    var leavesInviteLinkOutcomeUnknown: Bool {
        self == .network || self == .inviteLinkUnavailable
    }

    /// The backend's word that the caller resets no link of the chat, now or on a later try: the chat is not
    /// there for them, or is not theirs to reset.
    var refusesInviteLinkResetForGood: Bool {
        self == .groupNotFound || self == .notAMember || self == .insufficientRole
    }
}
