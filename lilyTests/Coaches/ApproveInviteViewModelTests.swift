import Foundation
import Testing
@testable import lily

/// The sheet a coach approves a request on: what its field opens on, what each button sends through the screen
/// that raised it, and the usual text kept after an approval that landed.
@MainActor
struct ApproveInviteViewModelTests {
    private static let usual = "We meet at the clubhouse door. Bring water."

    private let store = SpyCoachProfileStore()
    private let logger = SpyLogger()
    /// The messages the raising screen was asked to approve with, in order; `nil` for an approval without one.
    private let sent = Recorded<String?>()
    /// How many usual texts the store had been asked to keep when each approval was sent.
    private let keptBeforeApproval = Recorded<Int>()
    private let own = Coach.fixture(id: TestFixtures.user.id)
    /// Piotr Nowak asks the caller's coach for Saturday 12 December 2026, 10:00 in Berlin.
    private let request = Booking.fixture(coach: .fixture(id: TestFixtures.user.id),
                                          bookerId: "u-piotr",
                                          bookerName: "Piotr Nowak",
                                          startsAt: CoachTime.instant("2026-12-12", "10:00"))

    /// The sheet for the request on a device in New York, over a store that holds `coach`; the approval it asks
    /// for lands, or does not.
    private func makeViewModel(for coach: Coach?, lands: Bool = true) -> ApproveInviteViewModel {
        store.coach = coach
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.newYork
        return ApproveInviteViewModel(booking: request,
                                      store: store,
                                      logger: logger,
                                      locale: Locale(identifier: "en_GB"),
                                      calendar: calendar) { [sent, keptBeforeApproval, store] message in
            sent.record(message)
            keptBeforeApproval.record(store.savedInvitations.count)
            return lands
        }
    }

    private func makeViewModel(usual: String? = nil, lands: Bool = true) -> ApproveInviteViewModel {
        makeViewModel(for: own.settingInvitationText(usual), lands: lands)
    }

    @Test func theFieldOpensOnTheGeneratedLineAndTheStoredUsualText() {
        let viewModel = makeViewModel(usual: Self.usual)
        let text = viewModel.invitation.text

        #expect(text.hasPrefix("Hi Piotr, see you on ") && text.hasSuffix("Tiergarten.\n\(Self.usual)"), "\(text)")
        #expect(viewModel.invitation.canSend && !viewModel.invitation.offersSavingUsual && !viewModel.savesUsualText)
    }

    @Test func withoutAUsualTextTheFieldHoldsTheGeneratedLineAndTheSwitchWaitsForMore() {
        let viewModel = makeViewModel()

        #expect(viewModel.invitation.text == viewModel.invitation.greeting && viewModel.invitation.canSend)
        #expect(!viewModel.invitation.offersSavingUsual, "nothing of the coach's own to keep yet")

        viewModel.invitation.text += "\nCourt 3 is ours."
        #expect(viewModel.invitation.offersSavingUsual && !viewModel.savesUsualText, "offered, and off until asked for")
    }

    /// The device is in New York; the sheet reads the session on the coach's own clock, as the pane does, and
    /// on the booking's until the own coach is known.
    @Test func theSessionIsWordedOnTheCoachsClock() {
        let berlin = makeViewModel()
        #expect(berlin.invitation.greeting.contains("Saturday") && berlin.invitation.greeting.contains("10:00"))
        #expect(berlin.format.calendar.timeZone == CoachTime.berlin)

        let unknown = makeViewModel(for: nil)
        #expect(unknown.format.calendar.timeZone == CoachTime.berlin, "the zone the request was made in")
        #expect(unknown.invitation.text == unknown.invitation.greeting, "and no usual text to start from")

        let moved = makeViewModel(for: .fixture(id: TestFixtures.user.id, timeZone: "Asia/Kathmandu"))
        #expect(moved.format.calendar.timeZone == CoachTime.kathmandu)
        #expect(moved.invitation.greeting.contains("14:45"), "\(moved.invitation.greeting)")
    }

    /// A session taken from a pack is paid for with the pack: the sheet says so where the request's card on the
    /// pane does, and states no price for it; a session asked for by itself keeps its price.
    @Test func aSessionTakenFromAPackIsWordedAsOneNotWithAPrice() {
        let price = request.offer.priceText.unbroken
        let alone = makeViewModel()
        #expect(alone.offerLine == request.offerLine && alone.offerLine.hasSuffix(price) && alone.packLine == nil)

        let taken = request.takenFromPack(id: "pack-1", sessions: 5)
        let fromPack = ApproveInviteViewModel(booking: taken, store: store, logger: logger) { _ in true }
        #expect(fromPack.offerLine == taken.offerFact && fromPack.packLine == "From a pack of 5".unbroken)
        #expect(!fromPack.offerLine.contains(price), "nothing is paid for a session of a pack by itself")
    }

    @Test func approveAndSendApprovesWithTheFieldsTextTrimmed() async {
        let viewModel = makeViewModel(usual: Self.usual)
        viewModel.invitation.text += "  \n"

        await viewModel.send()

        #expect(sent.values == ["\(viewModel.invitation.greeting)\n\(Self.usual)"])
        #expect(!viewModel.isApproving && store.savedInvitations.isEmpty, "nothing was asked to be kept")
    }

    @Test func approveWithoutAMessageSendsNone() async {
        let viewModel = makeViewModel(usual: Self.usual)

        await viewModel.approveWithoutMessage()

        #expect(sent.values == [nil] && store.savedInvitations.isEmpty && !viewModel.isApproving)
    }

    /// Nothing to send, or more than the backend takes: "Approve and send" does nothing; the approval without
    /// a message still goes.
    @Test func aBlankOrOverlongTextIsNotSent() async {
        let viewModel = makeViewModel()

        viewModel.invitation.text = "  "
        await viewModel.send()
        viewModel.invitation.text = String(repeating: "a", count: AppConfig.Coaches.invitationLimit + 1)
        await viewModel.send()
        #expect(sent.values.isEmpty)

        await viewModel.approveWithoutMessage()
        #expect(sent.values == [nil])
    }

    /// With the switch on, what the coach wrote beyond the generated line is kept, once the approval landed and
    /// not before.
    @Test func theUsualTextIsSavedAfterTheApprovalLanded() async {
        let viewModel = makeViewModel()
        viewModel.invitation.text += "\n\(Self.usual)"
        viewModel.savesUsualText = true

        await viewModel.send()

        #expect(sent.values == ["\(viewModel.invitation.greeting)\n\(Self.usual)"])
        #expect(store.savedInvitations == [Self.usual] && store.coach?.invitationText == Self.usual)
        #expect(keptBeforeApproval.values == [0], "the approval first")
    }

    /// The switch says what to keep, whichever button approves; a line reworded for this person is never
    /// part of it.
    @Test func theUsualTextIsSavedWithAnApprovalWithoutAMessageToo() async {
        let viewModel = makeViewModel(usual: "An older text")
        viewModel.invitation.text = "Hello Piotr, see you soon!\n\(Self.usual)"
        viewModel.savesUsualText = true

        await viewModel.approveWithoutMessage()

        #expect(sent.values == [nil])
        #expect(store.savedInvitations == [Self.usual], "what follows the line that names the person")
    }

    /// With the stored usual text deleted from the field, the switch on removes it; off, nothing is asked of
    /// the store: "do not save" is not "save none".
    @Test func aStoredUsualTextTheCoachDeletedIsRemovedOnlyWithTheSwitchOn() async {
        let off = makeViewModel(usual: Self.usual)
        off.invitation.text = off.invitation.greeting
        await off.send()
        #expect(sent.values.count == 1 && store.savedInvitations.isEmpty && store.coach?.invitationText == Self.usual)

        let on = makeViewModel(usual: Self.usual)
        on.invitation.text = on.invitation.greeting
        #expect(on.invitation.offersSavingUsual && on.invitation.removesUsual)
        on.savesUsualText = true
        await on.send()
        #expect(sent.values.count == 2 && store.savedInvitations == [nil] && store.coach?.invitationText == nil)
    }

    /// A switch turned on to keep a text never comes to mean removing the stored one, nor the reverse: it goes
    /// off when what it would do changes, and stays on while the coach only writes on.
    @Test func theSwitchGoesOffWhenWhatItWouldDoChanges() {
        let viewModel = makeViewModel(usual: Self.usual)
        let opening = viewModel.invitation.text

        viewModel.invitation.text = opening + " Court 3 is ours."
        viewModel.savesUsualText = true
        viewModel.invitation.text += " See you!"
        #expect(viewModel.savesUsualText, "still a text to keep")

        viewModel.invitation.text = viewModel.invitation.greeting
        #expect(viewModel.invitation.removesUsual && !viewModel.savesUsualText, "on to keep is not on to remove")
        viewModel.savesUsualText = true
        viewModel.invitation.text = opening + " Court 3 is ours."
        #expect(!viewModel.invitation.removesUsual && !viewModel.savesUsualText, "nor the reverse")
    }

    @Test func nothingIsSavedWhenTheApprovalDidNotLand() async {
        let viewModel = makeViewModel(lands: false)
        viewModel.invitation.text += "\n\(Self.usual)"
        viewModel.savesUsualText = true

        await viewModel.send()

        #expect(sent.values.count == 1 && store.savedInvitations.isEmpty && !viewModel.isApproving)
    }

    /// The switch counts only while it is drawn: for a text that is new and that the backend would take.
    @Test func nothingIsSavedWithTheSwitchOffOrWithNothingNewToKeep() async {
        let off = makeViewModel()
        off.invitation.text += "\nCourt 3 is ours."
        await off.send()

        let unchanged = makeViewModel(usual: Self.usual)
        unchanged.savesUsualText = true
        await unchanged.send()

        #expect(sent.values.count == 2 && store.savedInvitations.isEmpty)
    }

    /// The store reported the failed save; the approval stands, and is neither undone nor sent again.
    @Test func aFailedSaveOfTheUsualTextLeavesTheApprovalAlone() async {
        let viewModel = makeViewModel()
        store.savesInvitation = false
        viewModel.invitation.text += "\n\(Self.usual)"
        viewModel.savesUsualText = true

        await viewModel.send()

        #expect(sent.values.count == 1 && store.savedInvitations == [Self.usual], "one approval, one try to keep the text")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: request.id, "usual invitation was not saved") == 1)
        #expect(!logger.entries.contains { $0.message.contains("clubhouse") }, "ids only: the text is not for the log")
    }

    /// While an approval is out the sheet is locked, and a second tap on either button is dropped.
    @Test func aSecondTapWhileTheApprovalIsOutIsDropped() async {
        let hold = RequestHold()
        hold.isEnabled = true
        store.coach = own
        let viewModel = ApproveInviteViewModel(booking: request, store: store, logger: logger) { [sent] message in
            sent.record(message)
            await hold.wait()
            return true
        }

        let first = Task { await viewModel.send() }
        await settle(until: { hold.isHolding })
        #expect(viewModel.isApproving)
        await viewModel.send()
        await viewModel.approveWithoutMessage()
        #expect(sent.values.count == 1)

        hold.release()
        await first.value
        #expect(!viewModel.isApproving)
    }

    /// The approval landed and the sheet is on its way out: it stays busy until the usual text is saved, so a
    /// tap that still reaches it approves nothing again and saves nothing twice.
    @Test func theSheetStaysBusyUntilTheUsualTextIsSaved() async {
        let coaching = CoachHarness()
        coaching.ownCoach.stored = own
        let ownStore = coaching.makeMyCoachStore()
        await ownStore.loadIfStale()
        let viewModel = ApproveInviteViewModel(booking: request, store: ownStore, logger: logger) { [sent] message in
            sent.record(message)
            return true
        }
        viewModel.invitation.text += "\n\(Self.usual)"
        viewModel.savesUsualText = true

        coaching.ownCoach.saveHold.isEnabled = true
        let first = Task { await viewModel.send() }
        await settle(until: { coaching.ownCoach.saveHold.isHolding })
        #expect(viewModel.isApproving && sent.values.count == 1, "approved, and busy with the save")
        await viewModel.send()
        await viewModel.approveWithoutMessage()
        #expect(sent.values.count == 1 && coaching.ownCoach.savedInvitations.count == 1)

        coaching.ownCoach.saveHold.release()
        await first.value
        #expect(!viewModel.isApproving && ownStore.coach?.invitationText == Self.usual)
    }
}
