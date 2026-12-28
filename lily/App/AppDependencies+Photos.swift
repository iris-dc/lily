import Foundation

/// The data layer's side of photos, chosen with the rest of it: the bucket and the network, or the mock world's
/// bucket in memory.
struct PhotoWiring {
    let fetcher: any PhotoFetching
    let uploader: any PhotoUploading
    let preparer: any PhotoPreparing
    let cacheDirectory: URL
    /// The picture a run without system pickers hands over as the picked one (`-mock-attachment-picker`).
    let standInPick: (() -> Data)?

    static func device(logger: any Logging) -> PhotoWiring {
        PhotoWiring(fetcher: URLSessionPhotoFetcher(),
                    uploader: URLSessionPhotoUploader(logger: logger),
                    preparer: ImagePhotoPreparer(logger: logger),
                    cacheDirectory: DiskPhotoCache.defaultDirectory,
                    standInPick: nil)
    }

    #if DEBUG
    /// Each stand-in pick is another drawn picture, so photos picked one after the other can be told apart.
    private static func standInPicker() -> () -> Data {
        var picks = 0
        return {
            picks += 1
            return MockPhotoArt.portrait(seed: "picked-\(picks)")
        }
    }

    /// The mock world's photos never reach the device's cache: they live for the process, in a folder of its own.
    static func mock(store: MockPhotoStore, mockPicker: Bool = false, logger: any Logging) -> PhotoWiring {
        let folder = AppConfig.Media.mockCacheDirectoryPrefix + UUID().uuidString
        return PhotoWiring(fetcher: MockPhotoFetcher(store: store),
                           uploader: MockPhotoUploader(store: store),
                           preparer: ImagePhotoPreparer(logger: logger),
                           cacheDirectory: FileManager.default.temporaryDirectory.appending(path: folder),
                           standInPick: mockPicker ? standInPicker() : nil)
    }
    #endif
}

/// What the screens need of photos: the loader every photo is drawn through, and the way a picked one is
/// prepared and sent.
struct PhotoDependencies {
    let loader: any PhotoLoading
    let preparer: any PhotoPreparing
    let sender: PhotoSender
    /// The picture a run without system pickers hands over as the picked one.
    var standInPick: (() -> Data)?

    init(wiring: PhotoWiring, logger: any Logging) {
        self.init(loader: CachedPhotoLoader(cache: DiskPhotoCache(directory: wiring.cacheDirectory, logger: logger),
                                            fetcher: wiring.fetcher,
                                            logger: logger),
                  preparer: wiring.preparer,
                  sender: PhotoSender(uploader: wiring.uploader),
                  standInPick: wiring.standInPick)
    }

    init(loader: any PhotoLoading, preparer: any PhotoPreparing, sender: PhotoSender, standInPick: (() -> Data)? = nil) {
        self.loader = loader
        self.preparer = preparer
        self.sender = sender
        self.standInPick = standInPick
    }
}
