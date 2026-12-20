import Foundation

/// Whether the welcome offer covers the shell's entry: while it does, the shell loads nothing that would ask for a
/// permission over it. Once the shell has read who is a member, it says so: a member is owed no offer.
protocol WelcomeOffering {
    var isDue: Bool { get }
    func dropIfMember()
}
