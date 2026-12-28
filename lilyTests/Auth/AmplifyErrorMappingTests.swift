import Amplify
import AWSCognitoAuthPlugin
import Foundation
import Testing
@testable import lily

/// The one table between Amplify's errors and the app's, a row at a time. The errors are built by hand, which needs
/// no configured Amplify: what the pool really answers is not proven here, only what the app makes of each answer.
@MainActor
struct AmplifyErrorMappingTests {
    /// `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let poolConditions: [(AWSCognitoAuthError, CognitoClientError)] = [
        (.userNotFound, .userNotFound), (.userNotConfirmed, .userNotConfirmed),
        (.usernameExists, .usernameExists), (.aliasExists, .usernameExists),
        (.invalidPassword, .invalidPassword), (.codeMismatch, .codeMismatch), (.codeExpired, .codeExpired),
        (.limitExceeded, .limitExceeded), (.limitExceededException, .limitExceeded),
        (.requestLimitExceeded, .limitExceeded), (.failedAttemptsLimitExceeded, .limitExceeded),
        (.invalidParameter, .invalidParameter), (.network, .network),
    ]

    @Test(arguments: poolConditions)
    func aPoolConditionCarriedByAServiceErrorIsNamed(condition: AWSCognitoAuthError, expected: CognitoClientError) {
        #expect(CognitoClientError(amplify: AuthError.service("the pool's message", "", condition)) == expected)
    }

    /// The two that end a session: a wrong row here signs a user out for a wrong password, or never ends a dead session.
    @Test func aRefusedRefreshAndASignedOutSessionAreAnExpiredSessionAndNothingElseIs() {
        #expect(CognitoClientError(amplify: AuthError.sessionExpired("", "", nil)) == .sessionExpired)
        #expect(CognitoClientError(amplify: AuthError.signedOut("", "", nil)) == .sessionExpired)
        #expect(CognitoClientError(amplify: AuthError.notAuthorized("", "", nil)) == .notAuthorized)
        let withACondition = AuthError.notAuthorized("", "", AWSCognitoAuthError.userNotConfirmed)
        #expect(CognitoClientError(amplify: withACondition) == .notAuthorized, "a wrong password stays one whatever rides along")
    }

    /// The description of a service error is the pool's own message, which quotes the value it refused: the
    /// kind is kept for the log, the words are not.
    @Test func anErrorWithoutANamedConditionIsNamedByItsKindNeverItsDescription() {
        let quoting = "Value 'jane@example.com' at 'username' failed to satisfy constraint"
        #expect(CognitoClientError(amplify: AuthError.service(quoting, "", nil)) == .other("service"))
        #expect(CognitoClientError(amplify: AuthError.validation("field", "described", "", nil)) == .other("validation"))
        #expect(CognitoClientError(amplify: AuthError.configuration("described", "", nil)) == .other("configuration"))
        #expect(CognitoClientError(amplify: AuthError.invalidState("described", "", nil)) == .other("invalidState"))
        #expect(CognitoClientError(amplify: AuthError.unknown(quoting, nil)) == .other("unknown"))
    }

    /// A condition of the pool the app does not tell apart (a failed delivery, a trigger that threw) stays
    /// unnamed, and is what the log is told with the kind.
    @Test(arguments: [AWSCognitoAuthError.codeDelivery, .lambda, .passwordResetRequired, .resourceNotFound, .userCancelled])
    func aPoolConditionTheAppDoesNotNameIsOther(condition: AWSCognitoAuthError) {
        #expect(CognitoClientError(amplify: AuthError.service("described", "", condition)) == .other("service: \(condition)"))
    }

    /// An error that rides along and is neither the pool's condition nor a lost connection is told by its type.
    @Test func anUnderlyingErrorOfAnotherKindIsNamedByItsType() {
        struct Foreign: Error { let detail = "jane@example.com" }

        #expect(CognitoClientError(amplify: AuthError.service("described", "", Foreign())) == .other("service: Foreign"))
    }

    @Test func aConditionIsReadWhicheverErrorCarriesIt() {
        #expect(CognitoClientError(amplify: AuthError.unknown("described", AWSCognitoAuthError.codeMismatch)) == .codeMismatch)
        #expect(CognitoClientError(amplify: AuthError.invalidState("described", "", AWSCognitoAuthError.limitExceeded))
            == .limitExceeded)
    }

    @Test func aConnectionFailureIsTheNetworkAtEitherLevel() {
        #expect(CognitoClientError(amplify: URLError(.notConnectedToInternet)) == .network)
        #expect(CognitoClientError(amplify: AuthError.service("described", "", URLError(.timedOut))) == .network)
        #expect(CognitoClientError(amplify: AuthError.unknown("described", URLError(.networkConnectionLost))) == .network)
    }

    /// Nothing of a foreign error's content travels: its type's name alone.
    @Test func anErrorThatIsNotAmplifysIsOtherNamedByItsType() {
        struct Foreign: Error { let detail = "jane@example.com" }

        #expect(CognitoClientError(amplify: Foreign()) == .other("Foreign"))
        #expect(CognitoClientError(amplify: CancellationError()) == .other("CancellationError"))
    }

    // MARK: Sign-in steps

    @Test func aSignInThatIsDoneOrNeedsTheCodeIsNamedAndTheRestGoByTheirCaseNameAlone() {
        #expect(AmplifyCognitoClient.step(of: .done) == .done)
        #expect(AmplifyCognitoClient.step(of: .confirmSignUp(nil)) == .confirmationRequired)
        #expect(AmplifyCognitoClient.step(of: .resetPassword(nil)) == .otherStep("resetPassword"))
        #expect(AmplifyCognitoClient.step(of: .confirmSignInWithNewPassword(nil)) == .otherStep("confirmSignInWithNewPassword"))
        #expect(AmplifyCognitoClient.step(of: .confirmSignInWithTOTPCode) == .otherStep("confirmSignInWithTOTPCode"))
    }

    /// A step that mails or texts a code carries where it went; the name kept for the log must not.
    @Test func aStepsDeliveryDestinationNeverReachesItsName() {
        let details = AuthCodeDeliveryDetails(destination: .email("jane@example.com"), attributeKey: .email)

        #expect(AmplifyCognitoClient.step(of: .confirmSignInWithOTP(details)) == .otherStep("confirmSignInWithOTP"))
        #expect(AmplifyCognitoClient.step(of: .confirmSignInWithSMSMFACode(details, ["hint": "jane@example.com"]))
            == .otherStep("confirmSignInWithSMSMFACode"))
    }

    // MARK: A request the pool's web ACL refused

    /// It has no error of its own: Amplify's suggestion alone names it. It is a limit to wait out, not a failed
    /// sign-in; any other service error with no condition stays unnamed.
    @Test func aRequestRefusedByTheWebACLIsALimit() {
        let suggestion = "Check if you are allowed to make this request based on the web ACL thats associated with your user pool"

        #expect(CognitoClientError(amplify: AuthError.service("Forbidden", suggestion, nil)) == .limitExceeded)
        #expect(CognitoClientError(amplify: AuthError.service("Forbidden", "Received an error message from the service", nil))
            == .other("service"))
    }

    // MARK: Sign-out results

    /// A partial sign-out with the pool's own refusal of a sign-out everywhere cannot be built outside the plug-in
    /// (its error's initialiser is internal): that row is `SignOutVerdict`'s, tested on plain values below. Here,
    /// what the client makes of the results that can be built.
    @Test(arguments: [false, true])
    func aSignOutFailsWhenAmplifyCouldNotEndTheSessionOnTheDevice(everywhere: Bool) {
        let failed = AWSCognitoSignOutResult.failed(AuthError.service("described", "", AWSCognitoAuthError.network))
        let partial = AWSCognitoSignOutResult.partial(revokeTokenError: nil, globalSignOutError: nil, hostedUIError: nil)

        #expect(AmplifyCognitoClient.failure(of: failed, everywhere: everywhere) == .network)
        #expect(AmplifyCognitoClient.failure(of: .complete, everywhere: everywhere) == nil)
        #expect(AmplifyCognitoClient.failure(of: partial, everywhere: everywhere) == nil)
    }

    /// A result that is not Cognito's proves nothing: enough for a sign-out of this device, a failure for one
    /// meant to end every session.
    @Test func aResultThatCannotBeReadFailsASignOutEverywhereAlone() {
        #expect(AmplifyCognitoClient.failure(of: nil, everywhere: false) == nil)
        #expect(AmplifyCognitoClient.failure(of: nil, everywhere: true) != nil)
    }
}

/// What a sign-out's result means to its caller, on plain values: the row that decides whether a sign-out
/// everywhere went through.
@MainActor
struct SignOutVerdictTests {
    /// The pool's refusal to sign the account out everywhere fails a sign-out everywhere, and only that one: the
    /// session on the device ended either way, which is all a sign-out of this device needs.
    @Test func thePoolsRefusalFailsASignOutEverywhereAndNoOther() {
        let refused = SignOutVerdict.partial(globalRefusal: .notAuthorized)

        #expect(refused.failure(everywhere: true) == .notAuthorized)
        #expect(refused.failure(everywhere: false) == nil)
    }

    /// Tokens not revoked, with no refusal of the sign-out everywhere itself: every session is ended.
    @Test func aPartialSignOutWithoutThatRefusalWentThrough() {
        let partial = SignOutVerdict.partial(globalRefusal: nil)

        #expect(partial.failure(everywhere: true) == nil && partial.failure(everywhere: false) == nil)
        #expect(SignOutVerdict.complete.failure(everywhere: true) == nil)
    }

    @Test(arguments: [false, true])
    func aSignOutAmplifyCouldNotMakeFailsEitherWay(everywhere: Bool) {
        #expect(SignOutVerdict.failed(.network).failure(everywhere: everywhere) == .network)
    }

    @Test func anUnreadableResultIsNoProofThatEverySessionEnded() {
        #expect(SignOutVerdict.unreadable.failure(everywhere: false) == nil)
        #expect(SignOutVerdict.unreadable.failure(everywhere: true) != nil)
    }
}
