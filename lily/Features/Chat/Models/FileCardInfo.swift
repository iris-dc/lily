import Foundation
import UniformTypeIdentifiers

/// What a file card shows, for a stored file and for a picked one alike: the name (the kind's word when the sender
/// gave none, and never with a direction control in it), the size in the reader's units, and a glyph for the
/// type, which comes from the name's extension when the system knows it, since that is what the file opens as,
/// and from the content type otherwise. Pure, so the copy is tested without a view.
nonisolated struct FileCardInfo: Equatable, Sendable {
    let displayName: String
    let sizeBytes: Int
    let type: UTType?

    init(fileName: String?, contentType: String, sizeBytes: Int) {
        let shown = fileName.map(Self.shownName)
        displayName = shown.flatMap { $0.isEmpty ? nil : $0 } ?? AppBranding.Chat.Attachments.fileFallbackName
        self.sizeBytes = sizeBytes
        type = Self.type(contentType: contentType, fileName: fileName)
    }

    /// The first glyph of `DesignTokens.Symbols.fileGlyphs` the type conforms to, else the plain document.
    var symbol: String {
        guard let type else { return DesignTokens.Symbols.file }
        return DesignTokens.Symbols.fileGlyphs.first { type.conforms(to: $0.type) }?.symbol ?? DesignTokens.Symbols.file
    }

    /// "812 kB", "1.5 MB": the file style, in `locale` (the app's language by default; tests pin one).
    func sizeText(locale: Locale = AppLocale.locale) -> String {
        Int64(sizeBytes).formatted(.byteCount(style: .file).locale(locale))
    }

    /// The type the name's extension stands for when the system declares one: the sender's content type and the
    /// sender's name need not agree, and the preview is named, and so opened, by the extension. Else the type the
    /// content type names, unless it is the generic octet stream, which says nothing.
    static func type(contentType: String, fileName: String?) -> UTType? {
        if let named = extensionType(of: fileName), named.isDeclared { return named }
        if let type = UTType(mimeType: contentType), type != .data { return type }
        return nil
    }

    private static func extensionType(of fileName: String?) -> UTType? {
        guard let fileName, let dot = fileName.lastIndex(of: "."), dot < fileName.index(before: fileName.endIndex) else {
            return nil
        }
        return UTType(filenameExtension: String(fileName[fileName.index(after: dot)...]))
    }

    /// The name without what would make it read as another: control characters and
    /// `AppConfig.Chat.Attachments.fileNameDroppedScalars`.
    static func shownName(_ fileName: String) -> String {
        let dropped = AppConfig.Chat.Attachments.fileNameDroppedScalars
        let kept = fileName.unicodeScalars.filter { scalar in
            scalar.properties.generalCategory != .control && !dropped.contains { $0.contains(scalar.value) }
        }
        return String(String.UnicodeScalarView(kept))
    }
}

/// The length a video tile shows in its corner: "0:12", "2:05".
nonisolated enum VideoCaption {
    static func duration(_ seconds: Int) -> String {
        Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond))
    }
}
