import Foundation

/// The backend's `GET /api/me`: what the caller is allowed to do. `Me` would be the endpoint's name, but two letters
/// are below the project's minimum for a type name. A missing `attachmentsEnabled` or `photosEnabled` reads as off:
/// each field arrived with its feature, and an older backend has no bucket to take either. The two terms fields stay decoded for wire
/// compatibility and are ignored: the app never prompts for terms — agreement is by use, and the backend stamps
/// `acceptedTermsVersion` at account creation.
nonisolated struct Account: Hashable, Codable, Sendable {
    let userId: String
    let isOperator: Bool
    /// The terms version the backend names current; decoded and ignored.
    let termsVersion: Int
    /// The version stamped at account creation; decoded and ignored.
    let acceptedTermsVersion: Int?
    /// Where live chat connects; absent while the backend has no realtime API configured.
    let realtimeEndpoint: URL?
    /// Whether the backend takes chat attachments (it has a bucket); the composer hides its attach button otherwise.
    let attachmentsEnabled: Bool
    /// Whether the backend takes profile photos and coach photos; the ways to add one hide otherwise.
    let photosEnabled: Bool

    private enum CodingKeys: String, CodingKey {
        case userId, isOperator, termsVersion, acceptedTermsVersion, realtimeEndpoint, attachmentsEnabled, photosEnabled
    }

    init(userId: String,
         isOperator: Bool = false,
         termsVersion: Int,
         acceptedTermsVersion: Int? = nil,
         realtimeEndpoint: URL? = nil,
         attachmentsEnabled: Bool = false,
         photosEnabled: Bool = false) {
        self.userId = userId
        self.isOperator = isOperator
        self.termsVersion = termsVersion
        self.acceptedTermsVersion = acceptedTermsVersion
        self.realtimeEndpoint = realtimeEndpoint
        self.attachmentsEnabled = attachmentsEnabled
        self.photosEnabled = photosEnabled
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(userId: try container.decode(String.self, forKey: .userId),
                  isOperator: try container.decode(Bool.self, forKey: .isOperator),
                  termsVersion: try container.decode(Int.self, forKey: .termsVersion),
                  acceptedTermsVersion: try container.decodeIfPresent(Int.self, forKey: .acceptedTermsVersion),
                  realtimeEndpoint: try container.decodeIfPresent(URL.self, forKey: .realtimeEndpoint),
                  attachmentsEnabled: try container.decodeIfPresent(Bool.self, forKey: .attachmentsEnabled) ?? false,
                  photosEnabled: try container.decodeIfPresent(Bool.self, forKey: .photosEnabled) ?? false)
    }
}
