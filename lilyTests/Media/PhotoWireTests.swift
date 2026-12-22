import Foundation
import Testing
@testable import lily

/// Photos on the wire, as the contract shows them: `avatar` on a person wherever one is answered (absent when
/// they have none), a coach's `photos`, the account's switch, a photo's report, and the two PUTs of an upload.
@MainActor
struct PhotoWireTests {
    private static let avatar = """
    "avatar":{"url":"https://media.iskra.red/avatars/u-2/01JF.jpg","thumbUrl":"https://media.iskra.red/avatars/u-2/01JF_t.jpg"}
    """
    private let expected = RemotePhoto(url: URL(string: "https://media.iskra.red/avatars/u-2/01JF.jpg")!,
                                       thumbUrl: URL(string: "https://media.iskra.red/avatars/u-2/01JF_t.jpg")!)
    private let logger = SpyLogger()

    @Test func aPersonCarriesTheirPhotoWhereverTheyAreAnswered() throws {
        let member = try ContractSamples.decode(GroupMember.self, from: """
        {"userId":"u-2","displayName":"Noor","role":"member","joinedAt":"2026-12-01T10:00:00Z",\(Self.avatar)}
        """)
        let participant = try ContractSamples.decode(EventParticipant.self, from: """
        {"userId":"u-2","displayName":"Noor","joinedAt":"2026-12-01T10:00:00Z","isHost":false,\(Self.avatar)}
        """)
        let counterpart = try ContractSamples.decode(Counterpart.self, from: """
        {"userId":"u-2","displayName":"Noor",\(Self.avatar)}
        """)
        let own = try ContractSamples.decode(Profile.self, from: """
        {"userId":"u-2","displayName":"Noor","createdAt":"2026-12-01T10:00:00Z",\(Self.avatar)}
        """)
        let theirs = try ContractSamples.decode(UserProfile.self, from: """
        {"userId":"u-2","displayName":"Noor","sharedGroups":[],\(Self.avatar)}
        """)

        #expect(member.avatar == expected && participant.avatar == expected && counterpart.avatar == expected)
        #expect(own.avatar == expected && theirs.avatar == expected)
        #expect(member.withRole(.admin).avatar == expected, "a change of role keeps the photo")
    }

    @Test func aPersonWithoutAPhotoHasNone() throws {
        let member = try ContractSamples.decode(GroupMember.self, from: """
        {"userId":"u-2","displayName":"Noor","role":"member","joinedAt":"2026-12-01T10:00:00Z"}
        """)
        let own = try ContractSamples.decode(Profile.self, from: """
        {"userId":"u-2","displayName":"Noor","createdAt":"2026-12-01T10:00:00Z"}
        """)

        let sent = try ContractSamples.jsonObject(of: member)
        #expect(member.avatar == nil && own.avatar == nil)
        #expect(sent["avatar"] == nil, "an absent photo is left out, never null")
    }

    @Test func aCoachCarriesTheCircleAndThePhotosInTheirOrder() throws {
        let stored = try APIJSONCoding.makeEncoder().encode(Coach.fixture())
        var object = try #require(try JSONSerialization.jsonObject(with: stored) as? [String: Any])
        #expect(object["photos"] as? [Any] == nil || (object["photos"] as? [Any])?.isEmpty == true)
        object["avatar"] = ["url": expected.url.absoluteString, "thumbUrl": expected.thumbUrl.absoluteString]
        object["photos"] = [
            ["id": "p2", "url": "https://media.iskra.red/coaches/c/p2.jpg", "thumbUrl": "https://media.iskra.red/coaches/c/p2_t.jpg",
             "width": 2048, "height": 1365],
            ["id": "p1", "url": "https://media.iskra.red/coaches/c/p1.jpg", "thumbUrl": "https://media.iskra.red/coaches/c/p1_t.jpg",
             "width": 1365, "height": 2048, "addedAt": "2026-12-22T10:00:00Z"],
        ]

        let coach = try APIJSONCoding.makeDecoder().decode(Coach.self, from: JSONSerialization.data(withJSONObject: object))

        #expect(coach.avatar == expected && coach.photos.map(\.id) == ["p2", "p1"])
        #expect(coach.photos[0].width == 2048 && coach.photos[0].aspect > 1 && coach.photos[1].aspect < 1)
        #expect(coach.photos[0].photo.thumbUrl.lastPathComponent == "p2_t.jpg")

        object["photos"] = nil
        let without = try APIJSONCoding.makeDecoder().decode(Coach.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(without.photos.isEmpty, "a backend that sends no photos is a coach without any")
    }

    /// A photo that fills a frame of another shape is decoded for its own longest side, not the frame's.
    @Test func aFilledFramesDecodeIsSizedToThePhoto() {
        let wide = CoachPhoto.fixture("w", width: 1600, height: 900)
        let tall = CoachPhoto.fixture("t", width: 900, height: 1600)
        let square = CGSize(width: 90, height: 90)

        #expect(wide.longestSide(filling: square) == 160 && tall.longestSide(filling: square) == 160)
        #expect(abs(wide.longestSide(filling: CGSize(width: 400, height: 300)) - 300.0 * 1600 / 900) < 0.001)
        #expect(abs(tall.longestSide(filling: CGSize(width: 400, height: 300)) - 400.0 * 1600 / 900) < 0.001)
        #expect(CoachPhoto.fixture("u", width: 0, height: 0).longestSide(filling: square) == 90, "a square when unknown")
    }

    @Test func theAccountSaysWhetherPhotosAreTaken() throws {
        let on = try ContractSamples.decode(Account.self, from: """
        {"userId":"u-1","isOperator":false,"termsVersion":1,"photosEnabled":true}
        """)
        let silent = try ContractSamples.decode(Account.self, from: """
        {"userId":"u-1","isOperator":false,"termsVersion":1}
        """)

        #expect(on.photosEnabled && !silent.photosEnabled, "a backend that does not say takes none")
    }

    @Test func aPhotosReportNamesTheCoachAndThePhoto() throws {
        let target = ReportTarget.coachPhoto(.fixture("p1"), of: "coach-1")
        let body = try ContractSamples.jsonObject(of: ReportPayload(target: target, reason: .inappropriate))

        #expect(body["targetType"] as? String == "coach_photo" && body["targetId"] as? String == "coach-1/p1")
        #expect(body["groupId"] == nil && target.logCategory == .coaches)
    }

    /// The chat's bubbles take a sender's photo from the room's roster: a message carries none.
    @Test func aBubbleWearsItsSendersPhotoFromTheRoster() throws {
        var noor = GroupMember.fixture(userId: "u-2")
        noor.avatar = expected
        let messages: [ChatMessage] = [.fixture(id: "m1", senderUserID: "u-2"), .fixture(id: "m2", senderUserID: "u-3")]
        let input = ChatTimeline.Input(messages: messages,
                                       members: [noor, .fixture(userId: "u-3")],
                                       currentUserID: "me")

        let photos = ChatTimeline.rows(input).compactMap { row -> RemotePhoto?? in
            if case .message(let message) = row { return .some(message.senderPhoto) }
            return nil
        }

        #expect(photos == [expected, nil])
    }

    @Test func anUploadIsTwoPutsWithTheTicketsHeadersTheSmallCopyFirst() async throws {
        let backend = StubBackend(status: 200)
        let uploader = URLSessionPhotoUploader(session: backend.makeSession(), logger: logger)
        let photo = try makePreparedPhoto()
        var shares: [Double] = []

        try await uploader.upload(photo, with: ticket(on: backend)) { shares.append($0) }

        #expect(backend.requests.map(\.httpMethod) == ["PUT", "PUT"])
        #expect(backend.requests.map { $0.url?.path() } == ["/incoming/u-1/up-1/thumb", "/incoming/u-1/up-1"])
        #expect(backend.requests.map { $0.httpBody?.count } == [5, 1000])
        for request in backend.requests {
            #expect(request.value(forHTTPHeaderField: "Content-Type") == "image/jpeg")
            #expect(request.value(forHTTPHeaderField: AppConfig.API.Headers.appVersion) == nil, "a bucket gets no app headers")
        }
        #expect(shares.last == 1)
        photo.discard()
    }

    @Test func aRefusedPutFailsTheUploadWithoutNamingTheAddress() async throws {
        let backend = StubBackend(status: 403, json: "<Error><Code>AccessDenied</Code></Error>")
        let uploader = URLSessionPhotoUploader(session: backend.makeSession(), logger: logger)
        let photo = try makePreparedPhoto()

        await #expect(throws: AppError.photo(.uploadFailed)) {
            try await uploader.upload(photo, with: ticket(on: backend)) { _ in }
        }

        #expect(backend.requests.count == 1, "the photo is not sent after its small copy was refused")
        #expect(logger.count(in: .network, at: .error, mentioning: "Photo up-1 upload refused with status 403") == 1)
        #expect(!logger.entries.contains { $0.message.contains("incoming/") || $0.message.contains("Signature") })
        photo.discard()
    }

    private func ticket(on backend: StubBackend) -> PhotoUploadTicket {
        let headers = ["Content-Type": "image/jpeg", "x-amz-meta-uploader": "u-1"]
        let photo = backend.baseURL.appending(path: "/incoming/u-1/up-1")
        return PhotoUploadTicket(uploadId: "up-1",
                                 upload: UploadTarget(url: photo, headers: headers),
                                 thumbnailUpload: UploadTarget(url: photo.appending(path: "thumb"), headers: headers),
                                 expiresAt: .distantFuture)
    }

    /// A photo of a thousand bytes and a small copy of five, in a folder of this test's own.
    private func makePreparedPhoto() throws -> PreparedPhoto {
        let folder = FileManager.default.temporaryDirectory.appending(path: "photo-wire-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "photo.jpg")
        let thumbnail = folder.appending(path: "photo_t.jpg")
        try Data(repeating: 9, count: 1000).write(to: file)
        try Data(repeating: 1, count: 5).write(to: thumbnail)
        return PreparedPhoto(fileURL: file,
                             thumbnailURL: thumbnail,
                             sizeBytes: 1000,
                             thumbnailSizeBytes: 5,
                             width: 40,
                             height: 25)
    }
}
