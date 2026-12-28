import Foundation

nonisolated extension AppConfig {
    /// What an id or a wire name is made of. Text read off the wire that goes where its characters matter (a file's
    /// name, a log line) is held to it.
    enum PlainName {
        static let characters = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")
            .union(CharacterSet(charactersIn: "0123456789_-"))
        static let maxLength = 64
    }
}
