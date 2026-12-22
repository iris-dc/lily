import Testing
@testable import lily

/// Every `AppError` once, payload cases sampled.
enum AppErrorCases {
    static let all: [AppError] = [
        .authFailed(provider: .apple), .providerUnavailable(provider: .apple), .invalidCredentials,
        .emailTaken, .emailNotConfirmed, .invalidConfirmationCode, .tooManyAttempts,
        .sessionExpired, .rateLimited(retryAfter: nil), .requestTooLarge, .network, .eventsUnavailable, .eventNotFound,
        .eventFull,
        .alreadyJoined, .notAParticipant, .hostCannotLeave, .tryAgain, .participationFailed, .eventCreationFailed,
        .createIdReused, .notHost, .capacityTooLow, .eventUpdateFailed, .placeNotFound,
        .groupsUnavailable, .groupNotFound, .groupFull, .notAMember, .bannedFromGroup, .memberBanned, .ownerCannotLeave,
        .insufficientRole, .membershipLimitReached, .groupCreationFailed, .groupActionFailed, .contentRejected,
        .inviteExpired, .inviteUnavailable, .inboxUnavailable, .inviteActionFailed, .inviteNotPending, .alreadyMember,
        .cannotInvite, .chatUnavailable, .messageSendFailed, .messageNotFound, .replyTargetNotFound,
        .attachmentNotFound, .attachmentTooLarge(caps: .group), .attachmentTypeNotAllowed, .attachmentsDisabled,
        .attachmentUploadFailed,
        .attachmentUnavailable,
        .pollsNotAllowed, .notAPoll, .pollAnonymous, .voteFailed, .notPinnable, .tooManyPins, .pinFailed,
        .reportFailed, .blockLimitReached, .userNotFound, .accountSuspended, .termsRequired,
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

    /// Exhaustive on purpose: a new `AppError` case fails to compile here, the reminder to add it to `all` too.
    static func listed(_ error: AppError) {
        switch error {
        case .authFailed, .providerUnavailable, .invalidCredentials, .emailTaken, .emailNotConfirmed,
             .invalidConfirmationCode, .tooManyAttempts, .sessionExpired, .rateLimited, .requestTooLarge, .network,
             .eventsUnavailable, .eventNotFound, .eventFull, .alreadyJoined, .notAParticipant, .hostCannotLeave, .tryAgain,
             .participationFailed, .eventCreationFailed, .createIdReused, .notHost, .capacityTooLow, .eventUpdateFailed,
             .placeNotFound,
             .groupsUnavailable, .groupNotFound, .groupFull, .notAMember, .bannedFromGroup, .memberBanned,
             .ownerCannotLeave, .insufficientRole, .membershipLimitReached, .groupCreationFailed, .groupActionFailed,
             .contentRejected, .inviteExpired, .inviteUnavailable, .inboxUnavailable, .inviteActionFailed,
             .inviteNotPending, .alreadyMember, .cannotInvite, .chatUnavailable, .messageSendFailed, .messageNotFound,
             .replyTargetNotFound, .attachmentNotFound, .attachmentTooLarge, .attachmentTypeNotAllowed,
             .attachmentsDisabled, .attachmentUploadFailed, .attachmentUnavailable, .pollsNotAllowed, .notAPoll,
             .pollAnonymous, .voteFailed, .notPinnable, .tooManyPins, .pinFailed, .reportFailed, .blockLimitReached,
             .userNotFound, .accountSuspended, .termsRequired, .profileUnavailable, .profileUpdateFailed, .aboutUpdateFailed,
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
             .premium, .photo,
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
