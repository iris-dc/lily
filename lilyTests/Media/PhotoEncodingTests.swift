import CoreGraphics
import Foundation
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import lily

/// A picked picture as the two JPEG files a photo is uploaded as: sized to its kind, cut to the framed part, and
/// refused when it is no picture or weighs more than its kind may.
struct PhotoEncodingTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: "photo-encoding-\(UUID().uuidString)")

    init() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private func picture(_ width: Int, _ height: Int) throws -> Data {
        try ImageFiles.blankPictureData(width: width, height: height, type: .jpeg)
    }

    @Test func aCoachPhotoKeepsItsShapeWithinTheLongestSide() throws {
        let photo = try PhotoEncoding.prepare(try picture(3000, 2000), crop: nil, spec: .coachPhoto, in: directory)

        #expect(photo.width == 2048 && (1364...1366).contains(photo.height))
        let stored = try ImageFiles.dimensions(of: photo.fileURL)
        #expect(stored.width == photo.width && stored.height == photo.height)
        let small = try ImageFiles.dimensions(of: photo.thumbnailURL)
        #expect(small.width == 512 && small.height < 512, "the small copy is the same picture, smaller")
        let bytes = try Data(contentsOf: photo.fileURL).count
        let smallBytes = try Data(contentsOf: photo.thumbnailURL).count
        #expect(photo.sizeBytes == bytes && photo.thumbnailSizeBytes == smallBytes)
        #expect(photo.request == PhotoUploadRequest(sizeBytes: photo.sizeBytes, thumbnailSizeBytes: photo.thumbnailSizeBytes))
    }

    @Test func aProfilePhotoIsTheFramedSquareAtItsSide() throws {
        let middle = CGRect(x: 1.0 / 6, y: 0, width: 2.0 / 3, height: 1)

        let photo = try PhotoEncoding.prepare(try picture(3000, 2000), crop: middle, spec: .avatar, in: directory)

        #expect((1023...1025).contains(photo.width) && (1023...1025).contains(photo.height))
        let small = try ImageFiles.dimensions(of: photo.thumbnailURL)
        #expect(max(small.width, small.height) == 256)
    }

    @Test func aSmallPictureIsNeverMadeLarger() throws {
        let photo = try PhotoEncoding.prepare(try picture(400, 300), crop: nil, spec: .avatar, in: directory)
        #expect(photo.width == 400 && photo.height == 300)
    }

    /// The whole picture is decoded only as large as the framed part needs: never the 48 MP a camera shot holds.
    @Test func theDecodeIsSizedToTheFramedPart() {
        let middle = CGRect(x: 1.0 / 6, y: 0, width: 2.0 / 3, height: 1)
        #expect(PhotoEncoding.workingSide(upright: (3000, 2000), kept: middle, maxDimension: 1024) == 1536)
        #expect(PhotoEncoding.workingSide(upright: (3000, 2000), kept: .unit, maxDimension: 2048) == 2048)
        #expect(PhotoEncoding.workingSide(upright: (800, 600), kept: .unit, maxDimension: 2048) == 800, "never upscaled")
    }

    /// A portrait shot is stored on its side with an orientation tag: the frame is given in the picture as it is
    /// seen, so its middle square comes out at the full side, not at three quarters of it.
    @Test func aPortraitShotStoredOnItsSideIsFramedUpright() throws {
        let sideways = try ImageFiles.blankPictureData(width: 4000, height: 3000, type: .jpeg, orientation: 6)
        let middle = CGRect(x: 0, y: 0.125, width: 1, height: 0.75)

        let photo = try PhotoEncoding.prepare(sideways, crop: middle, spec: .avatar, in: directory)

        #expect((1023...1025).contains(photo.width) && (1023...1025).contains(photo.height))
    }

    /// The pixel cap is for pictures somebody else sent: the user's own 24 MP shot is framed like any other.
    @Test func theUsersOwnLargeShotIsDecodedForFraming() async throws {
        let shot = try ImageFiles.blankPictureData(width: 5712, height: 4284, type: .jpeg)

        let image = try await ImageFile.load(shot, maxDimension: AppConfig.Media.cropPreviewDimension)

        #expect(image.size.width == 2048 && !ImageFile.isWithinPixelCap(width: 5712, height: 4284))
    }

    @Test func bytesThatAreNoPictureAreRefused() {
        #expect(throws: AppError.photo(.notAPicture)) {
            try PhotoEncoding.prepare(Data("not a picture".utf8), crop: nil, spec: .avatar, in: directory)
        }
        #expect(throws: AppError.photo(.notAPicture)) {
            let outside = CGRect(x: 2, y: 2, width: 1, height: 1)
            return try PhotoEncoding.prepare(try picture(100, 100), crop: outside, spec: .avatar, in: directory)
        }
    }

    @Test func aPhotoOverItsCapIsRefused() throws {
        let tight = PhotoSpec(maxDimension: 1024, thumbnailMaxDimension: 256, maxBytes: 10, thumbnailMaxBytes: 100_000)
        #expect(throws: AppError.photo(.tooLarge)) {
            try PhotoEncoding.prepare(try picture(600, 600), crop: nil, spec: tight, in: directory)
        }
        let tightCopy = PhotoSpec(maxDimension: 1024, thumbnailMaxDimension: 256, maxBytes: 1_000_000, thumbnailMaxBytes: 10)
        #expect(throws: AppError.photo(.tooLarge)) {
            try PhotoEncoding.prepare(try picture(600, 600), crop: nil, spec: tightCopy, in: directory)
        }
    }

    @Test func theKindsCarryTheContractsSizes() {
        #expect(PhotoSpec.avatar.maxDimension == 1024 && PhotoSpec.avatar.thumbnailMaxDimension == 256)
        #expect(PhotoSpec.avatar.maxBytes == 1_048_576 && PhotoSpec.avatar.thumbnailMaxBytes == 102_400)
        #expect(PhotoSpec.coachPhoto.maxDimension == 2048 && PhotoSpec.coachPhoto.thumbnailMaxDimension == 512)
        #expect(PhotoSpec.coachPhoto.maxBytes == 5_242_880 && PhotoSpec.coachPhoto.thumbnailMaxBytes == 204_800)
        #expect(AppConfig.Media.coachPhotosMax == 10 && AppConfig.Media.jpegQuality == 0.85)
    }

    @Test func aPreparedPhotosFilesGoWhenItIsDiscarded() throws {
        let photo = try PhotoEncoding.prepare(try picture(300, 300), crop: nil, spec: .avatar, in: directory)
        photo.discard()
        #expect(!FileManager.default.fileExists(atPath: photo.fileURL.path()))
        #expect(!FileManager.default.fileExists(atPath: photo.thumbnailURL.path()))
    }
}
