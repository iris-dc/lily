import Testing
@testable import lily

/// Every `AppError` once, payload cases sampled.
enum AppErrorCases {
    static let all: [AppError] = [
        .authFailed(provider: .apple), .providerUnavailable(provider: .apple), .invalidCredentials,
        .emailTaken, .emailNotConfirmed, .invalidConfirmationCode, .tooManyAttempts, .authTimedOut,
        .sessionExpired, .rateLimited(retryAfter: nil), .requestTooLarge, .network, .eventsUnavailable, .eventNotFound,
        .eventFull,
        .alreadyJoined, .notAParticipant, .hostCannotLeave, .tryAgain, .tryAgainLater(retryAfter: 5),
        .participationFailed, .eventCreationFailed,
        .createIdReused, .notHost, .capacityTooLow, .eventLimit, .eventUpdateFailed,
        .startMovesSpent(retryAfter: 3_600),
        .groupsUnavailable, .groupNotFound, .groupFull, .notAMember, .bannedFromGroup, .memberBanned, .ownerCannotLeave,
        .insufficientRole, .membershipLimitReached, .groupCreationFailed, .groupActionFailed, .contentRejected,
        .inviteExpired, .inviteUnavailable, .inboxUnavailable, .inviteActionFailed, .inviteNotPending, .alreadyMember,
        .cannotInvite, .chatUnavailable, .messageSendFailed, .messageNotFound, .replyTargetNotFound,
        .attachmentNotFound, .attachmentTooLarge(caps: .group), .attachmentTypeNotAllowed, .attachmentsDisabled,
        .attachmentUploadFailed,
        .attachmentUnavailable, .attachmentFilesGone,
        .pollsNotAllowed, .notAPoll, .pollAnonymous, .voteFailed, .notPinnable, .tooManyPins, .pinFailed,
        .reportFailed, .blockLimitReached, .userNotFound, .accountSuspended,
        .profileUnavailable, .profileUpdateFailed, .aboutUpdateFailed, .interestsUpdateFailed, .conversationFailed,
        .conversationLimit, .deletionPlanUnavailable, .accountDeletionFailed,
        .groupChatCreationFailed, .groupChatUpdateFailed, .groupChatPeopleUnavailable, .groupChatLimit, .groupChatFull,
        .inviteLinkNotFound, .inviteLinkUnavailable,
        .tournamentsUnavailable, .tournamentNotFound, .tournamentCreationFailed, .tournamentUpdateFailed, .tournamentActionFailed,
        .registrationClosed, .tournamentFull, .alreadyEntered, .teamFull, .entryNotFound, .notOrganizer, .tournamentLocked,
        .notEnoughEntries, .notInMatch, .matchNotReady, .matchNotFound, .drawNotAllowed, .tournamentLimit,
        .tournamentMembershipLimit, .inviteeAlreadyEntered, .cannotInviteToTournament, .tournamentInviteLimit,
        .tournamentChatUnavailable,
        .inviteeAlreadyJoined, .cannotInviteToEvent, .eventStarted, .eventInviteLimit, .eventChatUnavailable,
        .feedbackFailed,
        .coachesUnavailable, .coachNotFound, .offerNotFound, .cannotBookSelf, .slotUnavailable, .bookingLimit,
        .bookingAlreadyRequested, .bookingRequestFailed, .bookingsUnavailable, .bookingNotFound, .bookingNotPending,
        .bookingStarted, .bookingNotActive, .notYourBooking, .bookingActionFailed, .reviewNotAllowed, .reviewFailed,
        .coachUpdateFailed, .scheduleUnavailable, .availabilityUpdateFailed, .offerChanged, .reviewNotFound,
        .displayNameRequired, .proposalExists, .proposalNotFound, .bookingNotEnded,
        .offerHasPacks, .packNotFound, .packNotPending, .packNotActive, .packExhausted, .packIDReused,
        .tooManyPackRequests, .packActionFailed, .notYourPack,
        .unknown,
    ] + PremiumFailure.allCases.map(AppError.premium) + PhotoFailure.allCases.map(AppError.photo)
        + RecoveryFailure.allCases.map(AppError.recovery) + EventRemovalFailure.allCases.map(AppError.eventRemoval)
        + TournamentRemovalFailure.allCases.map(AppError.tournamentRemoval)
        + TournamentRoomFailure.allCases.map(AppError.tournamentRoom)
        + OvertakenWrite.allCases.map(AppError.overtaken)

    /// Exhaustive on purpose: a new `AppError` case fails to compile here, the reminder to add it to `all` too.
    static func listed(_ error: AppError) {
        switch error {
        case .authFailed, .providerUnavailable, .invalidCredentials, .emailTaken, .emailNotConfirmed,
             .invalidConfirmationCode, .tooManyAttempts, .authTimedOut, .sessionExpired, .rateLimited,
             .requestTooLarge, .network,
             .eventsUnavailable, .eventNotFound, .eventFull, .alreadyJoined, .notAParticipant, .hostCannotLeave, .tryAgain,
             .tryAgainLater, .participationFailed, .eventCreationFailed, .createIdReused, .notHost, .capacityTooLow, .eventLimit,
             .eventUpdateFailed, .startMovesSpent,
             .groupsUnavailable, .groupNotFound, .groupFull, .notAMember, .bannedFromGroup, .memberBanned,
             .ownerCannotLeave, .insufficientRole, .membershipLimitReached, .groupCreationFailed, .groupActionFailed,
             .contentRejected, .inviteExpired, .inviteUnavailable, .inboxUnavailable, .inviteActionFailed,
             .inviteNotPending, .alreadyMember, .cannotInvite, .chatUnavailable, .messageSendFailed, .messageNotFound,
             .replyTargetNotFound, .attachmentNotFound, .attachmentTooLarge, .attachmentTypeNotAllowed,
             .attachmentsDisabled, .attachmentUploadFailed, .attachmentUnavailable, .attachmentFilesGone,
             .pollsNotAllowed, .notAPoll,
             .pollAnonymous, .voteFailed, .notPinnable, .tooManyPins, .pinFailed, .reportFailed, .blockLimitReached,
             .userNotFound, .accountSuspended, .profileUnavailable, .profileUpdateFailed, .aboutUpdateFailed,
             .interestsUpdateFailed, .conversationFailed, .conversationLimit, .deletionPlanUnavailable,
             .accountDeletionFailed, .groupChatCreationFailed, .groupChatUpdateFailed, .groupChatPeopleUnavailable,
             .groupChatLimit, .groupChatFull, .inviteLinkNotFound, .inviteLinkUnavailable,
             .tournamentsUnavailable, .tournamentNotFound, .tournamentCreationFailed,
             .tournamentUpdateFailed, .tournamentActionFailed, .registrationClosed, .tournamentFull, .alreadyEntered,
             .teamFull, .entryNotFound, .notOrganizer, .tournamentLocked, .notEnoughEntries, .notInMatch,
             .matchNotReady, .matchNotFound, .drawNotAllowed, .tournamentLimit, .tournamentMembershipLimit,
             .inviteeAlreadyEntered, .cannotInviteToTournament, .tournamentInviteLimit, .tournamentChatUnavailable,
             .inviteeAlreadyJoined, .cannotInviteToEvent, .eventStarted, .eventInviteLimit, .eventChatUnavailable,
                  .feedbackFailed,
             .coachesUnavailable, .coachNotFound, .offerNotFound, .cannotBookSelf, .slotUnavailable, .bookingLimit,
             .bookingAlreadyRequested, .bookingRequestFailed, .bookingsUnavailable, .bookingNotFound, .bookingNotPending,
             .bookingStarted, .bookingNotActive, .notYourBooking, .bookingActionFailed, .reviewNotAllowed, .reviewFailed,
             .coachUpdateFailed, .scheduleUnavailable, .availabilityUpdateFailed, .offerChanged, .reviewNotFound,
             .displayNameRequired, .proposalExists, .proposalNotFound, .bookingNotEnded,
             .offerHasPacks, .packNotFound, .packNotPending, .packNotActive, .packExhausted, .packIDReused,
             .tooManyPackRequests, .packActionFailed, .notYourPack,
             .premium, .photo, .recovery, .eventRemoval, .tournamentRemoval, .tournamentRoom, .overtaken,
             .unknown:
            break
        }
    }
}

struct AppErrorCasesTests {
    /// A case listed twice would stand in for one left out.
    @Test func everyCaseIsListedOnce() {
        #expect(Set(AppErrorCases.all.map { "\($0)" }).count == AppErrorCases.all.count)
    }
}
