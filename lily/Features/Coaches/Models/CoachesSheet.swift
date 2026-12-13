import Foundation

/// What the Coaches tab presents over itself: the become-a-coach flow, or the sign-in sheet a guest gets instead.
nonisolated enum CoachesSheet: String, Identifiable, Hashable, Sendable {
    case wizard
    case signIn

    var id: String { rawValue }
}

/// The flow splits between the shared presenter's two hosts; the sign-in stays a plain sheet.
extension CoachesSheet: WizardPresentable {
    var isWizard: Bool { self == .wizard }
}
