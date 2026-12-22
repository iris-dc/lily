import Foundation
import Testing
@testable import lily

/// Reporting a person's profile photo: who is offered it, what goes out, and what the reporter is told when the
/// photo was taken down before the report arrived.
@MainActor
struct PhotoReportTests {
    private let harness = GroupHarness()
    private let users = FakeUserRepository()
    private let photo = RemotePhoto.fixture()

    private func profileViewModel(showing avatar: RemotePhoto?) async -> UserProfileViewModel {
        users.profileResult = .success(UserProfile(userId: "u-2",
                                                   displayName: "Marta",
                                                   bio: nil,
                                                   sharedGroups: [],
                                                   sharedEvents: [],
                                                   sharedTournaments: [],
                                                   avatar: avatar))
        let viewModel = UserProfileViewModel(destination: .fixture(),
                                             repository: users,
                                             identity: harness.identity,
                                             conversations: ConversationStarter(repository: users,
                                                                                myGroups: harness.store,
                                                                                places: harness.places,
                                                                                errorCenter: harness.errorCenter,
                                                                                logger: harness.logger,
                                                                                tryAgainDelay: .zero),
                                             errorCenter: harness.errorCenter,
                                             logger: harness.logger)
        await viewModel.load()
        return viewModel
    }

    @Test func aProfilePhotoIsReportedBySomeoneSignedInWhoIsNotThePerson() async {
        let shown = await profileViewModel(showing: photo)
        #expect(shown.canReportPhoto && shown.photoReportTarget == .avatar(of: "u-2"))

        let bare = await profileViewModel(showing: nil)
        #expect(!bare.canReportPhoto, "initials are nothing to report")

        harness.identity.currentUserID = "u-2"
        #expect(!shown.canReportPhoto, "nobody reports their own photo")
        harness.identity.currentUserID = nil
        #expect(!shown.canReportPhoto, "a guest has nobody to report as")
    }

    @Test func theReportNamesThePersonAndNoRoom() throws {
        let target = ReportTarget.avatar(of: "u-2")
        let body = try ContractSamples.jsonObject(of: ReportPayload(target: target, reason: .inappropriate))

        #expect(body["targetType"] as? String == "avatar" && body["targetId"] as? String == "u-2")
        #expect(body["groupId"] == nil && target.logCategory == .groups)
    }

    /// `PHOTO_NOT_FOUND` on a report is about the reported photo, not an upload of the caller's.
    @Test func aPhotoTakenDownBeforeTheReportIsToldAsGone() async {
        let client = FakeAPIClient()
        client.error = APIError.http(status: 404, body: APIErrorBody(code: "PHOTO_NOT_FOUND", message: "m"))
        let repository = RemoteModerationRepository(client: client)

        await #expect(throws: AppError.photo(.gone)) {
            try await repository.report(ReportPayload(target: .avatar(of: "u-2"), reason: .spam))
        }
        let message = ErrorMessageMapper.message(for: AppError.photo(.gone))
        #expect(message.title == "This photo is no longer here" && message.body == "It was removed or replaced.")
    }

    /// The screen expects it, so it is a warning; the reporter still reads why nothing was sent.
    @Test func aGonePhotoReachesThePopupAndLogsAtWarning() async {
        let moderation = FakeModerationRepository()
        moderation.error = AppError.photo(.gone)
        let viewModel = ReportViewModel(target: .avatar(of: "u-2"),
                                        title: AppBranding.Photos.report,
                                        repository: moderation,
                                        errorCenter: harness.errorCenter,
                                        logger: harness.logger)
        viewModel.reason = .inappropriate

        await viewModel.submit()

        #expect(!viewModel.isSubmitted && harness.presentedError == .photo(.gone))
        #expect(harness.logs(.warning).mentioning("avatar", "u-2").count == 1 && harness.logs(.error).isEmpty)
    }

    /// The mock world keeps the backend's rule: not one's own, and only a photo that is shown.
    @Test func theMockTakesAReportOfAPhotoThatIsShown() async throws {
        let logger = SpyLogger()
        let world = MockGroupRepository(identity: FakeIdentityProvider(currentUserID: "me"), logger: logger)
        let people = ["a", "b", "c", "d", "e", "f"].map { "person-\($0)" }
        let wearing = try #require(people.first { world.photos.avatar(of: $0, caller: "me") != nil })
        let bare = try #require(people.first { world.photos.avatar(of: $0, caller: "me") == nil })
        let repository = MockModerationRepository(logger: logger, people: world)

        let receipt = try await repository.report(ReportPayload(target: .avatar(of: wearing), reason: .inappropriate))
        #expect(!receipt.id.isEmpty)
        #expect(logger.messages(in: .groups, at: .info) == ["Mock report filed on avatar \(wearing)"])

        await #expect(throws: AppError.photo(.gone)) {
            try await repository.report(ReportPayload(target: .avatar(of: bare), reason: .inappropriate))
        }
        await #expect(throws: AppError.reportFailed) {
            try await repository.report(ReportPayload(target: .avatar(of: "me"), reason: .inappropriate))
        }
    }
}
