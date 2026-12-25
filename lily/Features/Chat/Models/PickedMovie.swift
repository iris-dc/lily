import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// A video from the Photos picker, copied into the folder of unsent files inside the import closure, the only place
/// the picker's file is readable. The copy belongs to the composer (`MediaSource.ownedFile`), which removes it once
/// the preparer is done; one that never reached a composer goes with the folder's next sweep (`UnsentFiles`).
nonisolated struct PickedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let folder = UnsentFiles.defaultDirectory
            UnsentFiles.make(folder)
            let copy = folder.appending(path: "picked-\(UUID().uuidString.lowercased()).\(received.file.pathExtension)")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedMovie(url: copy)
        }
    }
}
