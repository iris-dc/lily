import Foundation
import Testing
@testable import lily

struct ErrorMessageMapperTests {
    /// The mapper's leaf switches end in the generic copy, so a case missing from them would read "Something went wrong"
    /// and still pass a non-empty check; only `.unknown` may carry that copy.
    @Test(arguments: AppErrorCases.all)
    func everyErrorHasCopy(error: AppError) {
        let message = ErrorMessageMapper.message(for: error)
        #expect(!message.title.isEmpty)
        #expect(!message.body.isEmpty)
        #expect(error == .unknown || message != ErrorMessageMapper.message(for: .unknown),
                "\(error) fell through to the generic copy")
    }

    /// Pinned so a change to the refusal copy is a deliberate diff, not a side effect of editing the mapper.
    @Test func participationRefusalsHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .tryAgain).title == "Please try again")
        #expect(ErrorMessageMapper.message(for: .createIdReused) == ErrorMessageMapper.message(for: .tryAgain))
        #expect(ErrorMessageMapper.message(for: .participationFailed).title == "Couldn't update your spot")
    }

    /// `TRY_AGAIN` answers group writes, invites and chat sends as well as joins, so the copy names no game.
    @Test func tryAgainNamesNoDomain() {
        let body = ErrorMessageMapper.message(for: .tryAgain).body
        #expect(body == "Someone made a change at the same moment. Give it another tap.")
    }

    /// Pinned: an invite that could not be sent, an inbox that could not load and an answer that failed each say so,
    /// and a verdict on the invite reads as one, not as a failure to retry.
    @Test func inviteAndInboxFailuresHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .inviteUnavailable).title == "Couldn't send the invite")
        #expect(ErrorMessageMapper.message(for: .inboxUnavailable).title == "Couldn't load your notifications")
        #expect(ErrorMessageMapper.message(for: .inviteActionFailed).title == "Couldn't answer the invite")
        #expect(ErrorMessageMapper.message(for: .inviteNotPending).title == "This invite was already answered")
        #expect(ErrorMessageMapper.message(for: .alreadyMember).title == "They're already in this group")
        #expect(ErrorMessageMapper.message(for: .cannotInvite).title == "This person can't be invited")
    }

    /// An edit's refusals and failures read as the host's, not like a join that failed.
    @Test func hostFailuresHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .eventUpdateFailed).title == "Couldn't save your changes")
        #expect(ErrorMessageMapper.message(for: .notHost).title == "Not your event")
        #expect(ErrorMessageMapper.message(for: .capacityTooLow).title == "Too few spots")
    }

    /// A host at the cap reads how many upcoming events one may host and what frees a place, not the generic
    /// creation failure. The app lets a host edit an event and nothing else, so the sentence names the start alone:
    /// no word of cancelling or deleting, which no screen offers.
    @Test func theEventLimitNamesTheCapAndWhatFreesAPlace() {
        let message = ErrorMessageMapper.message(for: .eventLimit)

        #expect(message.title == "Too many upcoming events")
        #expect(message.body == "You can host at most 30 upcoming events. A place frees up once one of them has started.")
        let body = message.body.lowercased()
        #expect(!body.contains("cancel") && !body.contains("delete"))
    }

    /// A create that fails for no named reason must not read like a join that failed.
    @Test func creationFailureHasItsOwnTitle() {
        #expect(ErrorMessageMapper.message(for: .eventCreationFailed).title == "Couldn't create your event")
    }

    /// The event invite refusals read as invites, with the start-time refusal of their own (`EVENT_STARTED`).
    @Test func eventInviteRefusalsHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .eventStarted).title == "This event has already started")
        #expect(ErrorMessageMapper.message(for: .eventStarted).body == "Invites can only be sent before the start.")
        #expect(ErrorMessageMapper.message(for: .inviteeAlreadyJoined).title == "They're already in this event")
        #expect(ErrorMessageMapper.message(for: .cannotInviteToEvent).title == "Only players can invite")
        #expect(ErrorMessageMapper.message(for: .eventInviteLimit).title == "Can't invite more people")
        #expect(ErrorMessageMapper.message(for: .eventInviteLimit).body == "This event has invited as many people as it can.")
    }

    /// The room behind an event or a tournament can be unavailable — a backend that predates it, or a room the
    /// caller may not read: the remapped copy names that surface's chat, never a group.
    @Test func missingRoomRefusalsNameTheSurfacesChat() {
        #expect(ErrorMessageMapper.message(for: .eventChatUnavailable)
                == ErrorMessage(title: "Chat unavailable", body: "The chat isn't available for this event."))
        #expect(ErrorMessageMapper.message(for: .tournamentChatUnavailable)
                == ErrorMessage(title: "Chat unavailable", body: "The chat isn't available for this tournament."))
    }

    /// Being throttled is not being offline; the copy asks for a pause, not for a connection check, whatever the wait.
    @Test func rateLimitedHasItsOwnTitle() {
        #expect(ErrorMessageMapper.message(for: .rateLimited(retryAfter: 3)).title == "Slow down a moment")
        let timed = ErrorMessageMapper.message(for: .rateLimited(retryAfter: 3))
        #expect(timed == ErrorMessageMapper.message(for: .rateLimited(retryAfter: nil)))
    }

    /// The `Retry-After` seconds ride along from the API error; a 429 without them still maps.
    @Test func rateLimitedCarriesRetryAfterThroughTheMapping() {
        let throttled = APIErrorBody(code: "RATE_LIMITED", message: "m")
        let timed = APIError.http(status: 429, body: throttled, retryAfter: 3)
        #expect(timed.appError(fallback: .unknown) == .rateLimited(retryAfter: 3))
        #expect(APIError.http(status: 429, body: nil).appError(fallback: .unknown) == .rateLimited(retryAfter: nil))
        #expect(BackendErrorCode.rateLimited.appError == .rateLimited(retryAfter: nil))
    }

    /// Pinned like the event copy: a group refusal must not read like an event one, and the limits come from config.
    @Test func groupChatAndModerationErrorsHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .groupsUnavailable).title == "Groups unavailable")
        #expect(ErrorMessageMapper.message(for: .groupFull).title == "Group is full")
        #expect(ErrorMessageMapper.message(for: .ownerCannotLeave).title == "You own this group")
        #expect(ErrorMessageMapper.message(for: .groupCreationFailed).title == "Couldn't create your group")
        #expect(ErrorMessageMapper.message(for: .inviteExpired).title == "Invite expired")
        #expect(ErrorMessageMapper.message(for: .messageSendFailed).title == "Not sent")
        #expect(ErrorMessageMapper.message(for: .termsRequired)
                == ErrorMessage(title: "The terms of use changed", body: "Please try again in a moment."),
                "the refusal laurel retired (2026-11-08) keeps transitional copy, never an acceptance prompt")
        #expect(ErrorMessageMapper.message(for: .replyTargetNotFound)
                == ErrorMessage(title: "That message is gone", body: "It was deleted before your reply was sent."))
        #expect(ErrorMessageMapper.message(for: .membershipLimitReached).body.contains("\(AppConfig.Groups.maxMemberships)"))
        #expect(ErrorMessageMapper.message(for: .accountSuspended).body.contains(AppConfig.Moderation.supportEmail))
    }

    /// Pinned: an attachment refused, missing or failed each say so, and the size caps name the numbers from config
    /// for all three kinds.
    @Test func attachmentErrorsHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .attachmentNotFound).title == "Attachment missing")
        #expect(ErrorMessageMapper.message(for: .attachmentTooLarge(caps: .group)).title == "That's too big")
        let caps = ErrorMessageMapper.message(for: .attachmentTooLarge(caps: .group)).body
        #expect(caps.contains("10 MB") && caps.contains("50 MB") && caps.contains("3 minutes") && caps.contains("40 MB"))
        let direct = ErrorMessageMapper.message(for: .attachmentTooLarge(caps: .direct)).body
        #expect(direct.contains("10 MB") && direct.contains("videos up to 40 MB") && direct.contains("files up to 40 MB"),
                "a conversation names its own caps")
        #expect(!direct.contains("50 MB"))
        #expect(ErrorMessageMapper.message(for: .attachmentTypeNotAllowed).title == "That can't be sent")
        #expect(ErrorMessageMapper.message(for: .attachmentsDisabled).title == "Attachments are off")
        #expect(ErrorMessageMapper.message(for: .attachmentUploadFailed).title == "Couldn't upload the attachment")
        #expect(ErrorMessageMapper.message(for: .attachmentUnavailable).title == "Couldn't load the attachment")
    }

    /// The backend answers both caps with one code; the tournaments cap names its own number, never the groups' copy.
    @Test func tournamentInviteAndCapRefusalsHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .inviteeAlreadyEntered).title == "They're already in this tournament")
        #expect(ErrorMessageMapper.message(for: .cannotInviteToTournament).title == "Only players can invite")
        #expect(ErrorMessageMapper.message(for: .tournamentMembershipLimit).title == "Too many tournaments")
        let cap = ErrorMessageMapper.message(for: .tournamentMembershipLimit).body
        #expect(cap.contains("\(AppConfig.Tournaments.maxPerUser)"))
        #expect(!cap.contains("group"))
    }

    @Test func profileFailuresHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .profileUpdateFailed).title == "Couldn't save your name")
        #expect(ErrorMessageMapper.message(for: .aboutUpdateFailed).title == "Couldn't save your description")
        #expect(ErrorMessageMapper.message(for: .interestsUpdateFailed).title == "Couldn't save your interests")
        #expect(ErrorMessageMapper.message(for: .profileUnavailable).title == "Couldn't load this profile")
    }

    /// The delete flow's two failures say so; its settled outcomes (401, `USER_NOT_FOUND`) never reach the popup.
    @Test func accountDeletionFailuresHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .deletionPlanUnavailable).title == "Couldn't check your account")
        #expect(ErrorMessageMapper.message(for: .accountDeletionFailed).title == "Couldn't delete your account")
    }

    @Test func peopleErrorsHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .profileUnavailable).title == "Couldn't load this profile")
        #expect(ErrorMessageMapper.message(for: .conversationFailed).title == "Couldn't start the conversation")
        #expect(ErrorMessageMapper.message(for: .conversationLimit).title == "You have too many conversations")
        #expect(ErrorMessageMapper.message(for: .conversationLimit).body.contains("\(AppConfig.People.maxConversations)"))
    }

    @Test func providerFailureNamesProvider() {
        #expect(ErrorMessageMapper.message(for: .authFailed(provider: .google)).body.contains("Google"))
    }

    /// Pinned: the sheet keeps Apple and Google visible, so the copy must promise rather than apologise.
    @Test func unavailableProviderIsComingSoonAndPointsToEmail() {
        let message = ErrorMessageMapper.message(for: .providerUnavailable(provider: .google))
        #expect(message.title == "Coming soon")
        #expect(message.body == "Sign in with Google isn't available yet. Use your email for now.")
    }

    @Test func confirmationErrorsHaveTheirOwnTitles() {
        #expect(ErrorMessageMapper.message(for: .emailTaken).title == "Email already in use")
        #expect(ErrorMessageMapper.message(for: .emailNotConfirmed).title == "Confirm your email")
        #expect(ErrorMessageMapper.message(for: .invalidConfirmationCode).title == "That code didn't match")
        #expect(ErrorMessageMapper.message(for: .tooManyAttempts).title == "Too many attempts")
        #expect(ErrorMessageMapper.message(for: .sessionExpired).title == "Session expired")
    }

    /// Pinned: a sign-up for a taken address names both ways in and, for an account whose sign-up was never
    /// finished, when the address is free again, in words that are true of either account; each failure on the
    /// way back into an account says what to do next.
    @Test func recoveryFailuresSayWhatToDoNext() {
        #expect(ErrorMessageMapper.message(for: .emailTaken).body
            == "There's already an account with this email. Sign in, or reset your password. "
            + "If its sign-up was never finished, the email frees up in about a day and you can sign up again.")
        #expect(ErrorMessageMapper.message(for: .tooManyAttempts).body == "Please try again later.",
                "the pool's limits last from seconds to a day: no moment is promised")
        let unanswered = "There's no answer yet. Wait a moment and try again, or go back."
        #expect(ErrorMessageMapper.message(for: .authTimedOut) == .init(title: "Taking longer than usual", body: unanswered))
        #expect(ErrorMessageMapper.message(for: .recovery(.resetUnanswered)).body
            == unanswered + " If it went through, sign in with your new password.")
        #expect(ErrorMessageMapper.message(for: .recovery(.codeExpired))
            == ErrorMessage(title: "That code has expired", body: "Ask for a new code and enter that one."))
        #expect(ErrorMessageMapper.message(for: .recovery(.alreadyConfirmed)).title == "Email already confirmed")
        #expect(ErrorMessageMapper.message(for: .recovery(.passwordNotAccepted)).title == "Choose another password")
        #expect(ErrorMessageMapper.message(for: .recovery(.emailNeeded)).title == "Enter your email first")
        #expect(ErrorMessageMapper.message(for: .recovery(.resetFailed)).title == "Couldn't reset your password")
    }

    @Test func wrappingNormalisesForeignErrors() {
        #expect(AppError.wrapping(AppError.network) == .network)
        #expect(AppError.wrapping(URLError(.notConnectedToInternet)) == .network)
        #expect(AppError.wrapping(NSError(domain: "x", code: 1)) == .unknown)
    }
}

@MainActor
struct ErrorCenterTests {
    @Test func reportPresentsMappedMessageAndLogs() {
        let logger = SpyLogger()
        let center = ErrorCenter(logger: logger)

        center.report(AppError.network)

        #expect(center.current?.error == .network)
        #expect(center.current?.message == ErrorMessageMapper.message(for: .network))
        #expect(logger.messages(in: .ui).count == 1)
    }

    /// The fault is logged where it happened, at its own level; the popup leaves an info line only.
    @Test func presentingAnErrorIsAnInfoLineNotAnErrorLine() {
        let logger = SpyLogger()
        let center = ErrorCenter(logger: logger)

        center.report(AppError.network)

        #expect(logger.count(in: .ui, at: .info, mentioning: "network") == 1)
        #expect(logger.messages(in: .ui, at: .error).isEmpty)
    }

    @Test func repeatedReportsGetFreshIdentity() {
        let center = ErrorCenter(logger: SpyLogger())
        center.report(AppError.network)
        let first = center.current?.id
        center.report(AppError.network)
        #expect(center.current?.id != first)
    }

    @Test func dismissWithStaleIdIsIgnored() {
        let center = ErrorCenter(logger: SpyLogger())
        center.report(AppError.network)
        let stale = center.current!.id
        center.report(AppError.unknown)

        center.dismiss(stale)
        #expect(center.current?.error == .unknown)

        center.dismiss()
        #expect(center.current == nil)
    }

    @Test func onlyTheLatestPresenterDraws() {
        let center = ErrorCenter(logger: SpyLogger())
        let root = UUID()
        let sheet = UUID()

        center.beginPresenting(root)
        #expect(center.isTopPresenter(root))

        center.beginPresenting(sheet)
        #expect(center.isTopPresenter(sheet))
        #expect(!center.isTopPresenter(root))

        center.endPresenting(sheet)
        #expect(center.isTopPresenter(root))
    }

    @Test func aForeignErrorIsMappedBeforePresentation() {
        let logger = SpyLogger()
        let center = ErrorCenter(logger: logger)

        center.report(URLError(.timedOut) as any Error)

        #expect(center.current?.error == .network)
        #expect(logger.count(in: .ui, at: .info) == 1)
        #expect(logger.hasLine(in: .ui, at: .info, mentioning: "network"))
    }

    /// A mount that comes back (a root reappearing over the sheet it was under) must not be held twice, or ending it would
    /// leave a stale copy on top: `beginPresenting` ends before it appends.
    @Test func aPresenterThatComesBackMovesToTheTopOnce() {
        let center = ErrorCenter(logger: SpyLogger())
        let root = UUID()
        let sheet = UUID()

        center.beginPresenting(root)
        center.beginPresenting(sheet)
        center.beginPresenting(root)

        #expect(center.presenters == [sheet, root])
        #expect(center.isTopPresenter(root))

        center.endPresenting(root)
        #expect(center.presenters == [sheet])
    }
}
