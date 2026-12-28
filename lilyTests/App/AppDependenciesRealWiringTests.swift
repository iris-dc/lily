import Foundation
import Testing
@testable import lily

/// The root's initializer gives its geocoder and its photo wiring the mock world's as defaults, so a default root
/// that was handed neither would still build and run: every place a point around Berlin, every photo kept in
/// memory. These pin that the default root is handed the real ones, and a mock run the mocks.
@MainActor
struct AppDependenciesRealWiringTests {
    private let mockEvents = AppConfig.LaunchArguments.mockEvents
    private let mockLocation = AppConfig.LaunchArguments.mockLocation

    private func photoWiring(arguments: [String]) -> PhotoWiring {
        AppDependencies.makeRepositories(arguments: arguments,
                                         identity: FakeIdentityProvider(),
                                         tokenProvider: nil,
                                         logger: SpyLogger()).photos
    }

    @Test func theDefaultRootGeocodesAndStoresPhotosForReal() {
        let root = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())

        #expect(root.geocoder is CoreLocationGeocoder)
        #expect(root.photos.sender.uploader is URLSessionPhotoUploader, "the root was handed the set's photo wiring")
    }

    @Test func theRemoteSetFetchesAndUploadsPhotosOverTheNetworkIntoTheDevicesCache() {
        let photos = photoWiring(arguments: [])

        #expect(photos.fetcher is URLSessionPhotoFetcher)
        #expect(photos.uploader is URLSessionPhotoUploader)
        #expect(photos.cacheDirectory == DiskPhotoCache.defaultDirectory)
    }

    @Test func aMockRunKeepsItsPlacesAndPhotosToItself() {
        let root = AppDependencies.makeDefault(arguments: [mockEvents, mockLocation], defaults: makeTestDefaults())
        #expect(root.geocoder is MockGeocodingService)
        #expect(root.photos.sender.uploader is MockPhotoUploader)

        let photos = photoWiring(arguments: [mockEvents])
        #expect(photos.fetcher is MockPhotoFetcher)
        #expect(photos.cacheDirectory != DiskPhotoCache.defaultDirectory, "the mock world's photos never reach the cache")
    }

    /// The geocoder follows the location service, not the data layer.
    @Test func theGeocoderFollowsTheLocationArgumentAlone() {
        let logger = SpyLogger()
        #expect(AppDependencies.makeGeocoder(arguments: [], logger: logger) is CoreLocationGeocoder)
        #expect(AppDependencies.makeGeocoder(arguments: [mockEvents], logger: logger) is CoreLocationGeocoder)
        #expect(AppDependencies.makeGeocoder(arguments: [mockLocation], logger: logger) is MockGeocodingService)
    }
}
