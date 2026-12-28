import Foundation

extension PremiumStore {
    /// "Restore purchases": the store account is asked for its purchases again, and everything it holds is
    /// handed over, a purchase refused earlier in this launch included: the caller asked, and is owed the answer.
    /// The backend says whose each one is. One bought for the caller is theirs to be told of as before (a
    /// refusal, a purchase paid and not active yet); one that names another account or none is somebody's the
    /// backend knows, so why it was not taken (another account's, no connection) is told only when the caller
    /// is no member at the end, and one the record already runs as long as is not asked about at all.
    func restore() async throws {
        guard let userID = identity.currentUserID else { return }
        try await purchaser.restore()
        refused = []
        let token = AccountToken.token(for: userID)
        let boughtBefore = boughtHere
        var untaken: AppError?
        var taken = false
        for receipt in await heldReceipts(for: userID) {
            let isOwn = receipt.accountToken == token
            guard isOwn || !reflects(receipt) else { continue }
            do {
                if isOwn {
                    try await claimAsked(receipt, for: userID)
                } else {
                    boughtHere = true
                    try await claim(receipt, for: userID)
                }
                taken = true
            } catch let error as AppError where Self.isVerdict(error) || !isOwn {
                untaken = untaken ?? error
            }
        }
        if !taken { boughtHere = boughtBefore }
        logger.info(.premium, "Purchases restored for \(userID); premium \(isPremium)")
        if !isPremium, let untaken { throw untaken }
    }
}
