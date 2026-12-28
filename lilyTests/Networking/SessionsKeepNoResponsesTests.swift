import Foundation
import Testing
@testable import lily

/// No session the app builds has a URL cache: what an account downloads is kept where its sign-out sweeps (the
/// attachment cache) or nowhere (the API's answers), never in the shared cache database under `Library/Caches`.
@MainActor
struct SessionsKeepNoResponsesTests {
    @Test func noSessionTheAppBuildsHasAURLCache() {
        let sessions = ["api": URLSessionAPIClient.makeSession(),
                        "attachment downloads": AttachmentLoader.makeSession(),
                        "attachment uploads": URLSessionAttachmentUploader.makeSession(),
                        "presigned uploads": PresignedPut.makeSession(),
                        "photo downloads": URLSessionPhotoFetcher.makeSession(),
                        "photo uploads": URLSessionPhotoUploader.makeSession()]

        for (name, session) in sessions {
            #expect(session.configuration.urlCache == nil, "\(name)")
        }
    }

    /// The session the composition root hands the attachment loader, not a default one.
    @Test func theRootDownloadsAttachmentsWithoutAURLCache() {
        let repositories = GroupRepositories.remote(client: FakeAPIClient(),
                                                    realtimeEndpoint: nil,
                                                    identity: FakeIdentityProvider(),
                                                    tokenProvider: nil,
                                                    logger: SpyLogger())

        let configuration = repositories.attachmentSession.configuration
        #expect(configuration.urlCache == nil)
        #expect(configuration.requestCachePolicy == .reloadIgnoringLocalCacheData)
    }

    @Test func theLoadersOwnSessionAndTheAPIsNeverReadACachedAnswer() {
        #expect(AttachmentLoader.makeSession().configuration.requestCachePolicy == .reloadIgnoringLocalCacheData)
        #expect(URLSessionAPIClient.makeSession().configuration.requestCachePolicy == .reloadIgnoringLocalCacheData)
        #expect(URLSessionAPIClient.makeSession().configuration.timeoutIntervalForRequest == AppConfig.API.requestTimeout)
    }
}
