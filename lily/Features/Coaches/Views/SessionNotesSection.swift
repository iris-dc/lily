import SwiftUI

/// The coach's notes on a session's page, under "Where it stands". Once there are notes both sides read them:
/// what was worked on, under it the homework as a block of its own, and when they were written. The coach of a
/// finished session is offered the way to write them, or to edit or remove them, on a sheet of the section's
/// own. For the person who booked while nothing is written, and for anyone before the session ended, the section
/// draws nothing and takes no room. What a save or a removal answers is drawn at once; the page reads the
/// booking again behind it, and a copy of the page's that is older than the write changes nothing.
struct SessionNotesSection: View {
    let booking: Booking
    let role: BookingRole
    /// The minute the page is drawn at: what is offered, and how the notes' day is worded, are judged against it.
    let moment: Date
    let dependencies: AppDependencies
    /// What the sheet's last write left of the notes, drawn while the page's own copy is behind it.
    @State private var written: SessionNotesWrite?
    /// The booking whose notes are on the sheet.
    @State private var editing: Booking?

    private typealias Copy = AppBranding.Coaches.Notes

    /// The page's copy, or the last write's answer while the page has not caught up with it.
    private var latest: Booking { booking.holdingLatestNotes(against: written) }

    var body: some View {
        let content = SessionNotesContent(booking: latest, role: role, now: moment)
        // The sheet hangs on the one container both the invitation and the notes stand in, so it stays up while
        // a write turns one into the other.
        if content != .nothing {
            DetailSection(title: Copy.title) {
                switch content {
                case .nothing:
                    EmptyView()
                case .invitation:
                    SessionNotesInvitation(onWrite: openSheet)
                case .notes(let notes, let canEdit):
                    SessionNotesBlocks(notes: notes, moment: moment, onEdit: editAction(canEdit))
                }
            }
            .detailMorph(on: content)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionNotes)
            .sheet(item: $editing) { session in
                SessionNotesSheet(viewModel: dependencies.makeSessionNotesViewModel(for: session) { written = $0 },
                                  errorCenter: dependencies.errorCenter)
            }
            .onChange(of: booking.notes) { letThePageCount() }
        }
    }

    /// The sheet opens on the notes as they are drawn, the last write's included.
    private func openSheet() {
        editing = latest
    }

    /// Once the page's copy carries what the last save stored, the answer is let go: notes that are taken down
    /// elsewhere afterwards must not stay on screen by it.
    private func letThePageCount() {
        if written?.isReached(by: booking) == true { written = nil }
    }

    /// The way to the sheet for the coach who may write; `nil` for whoever only reads.
    private func editAction(_ canEdit: Bool) -> (() -> Void)? {
        guard canEdit else { return nil }
        return { openSheet() }
    }
}

/// What the coach of a finished session sees while nothing is written about it: one quiet line and the way to
/// the sheet.
private struct SessionNotesInvitation: View {
    let onWrite: () -> Void

    private typealias Copy = AppBranding.Coaches.Notes

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Text(Copy.invitation)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onWrite) {
                    Label(Copy.write, systemImage: DesignTokens.Symbols.writeNotes)
                }
                .labelStyle(.titleAndIcon)
                .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
                .accessibilityIdentifier(AccessibilityIdentifiers.sessionNotesWrite)
            }
        }
    }
}

/// The notes as both sides read them: what was worked on, the homework as a card of its own where there is some,
/// and a last line that says when they were written, and that they were edited, with the coach's way to edit
/// them at its end. Both texts can be selected, to copy an exercise out of them.
private struct SessionNotesBlocks: View {
    let notes: BookingNotes
    /// The moment the day they were written on is worded against ("Yesterday").
    let moment: Date
    /// `nil` for whoever only reads.
    let onEdit: (() -> Void)?

    private typealias Copy = AppBranding.Coaches.Notes

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            GlassCard {
                words(notes.summary, identifier: AccessibilityIdentifiers.sessionNotesSummary)
            }
            if let homework = notes.homework?.nonBlankTrimmed {
                GlassCard {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                        homeworkTitle
                        words(homework, identifier: AccessibilityIdentifiers.sessionNotesHomework)
                    }
                }
            }
            foot
        }
    }

    private func words(_ text: String, identifier: String) -> some View {
        Text(text)
            .font(.body)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
            .accessibilityIdentifier(identifier)
    }

    /// The accent is on the mark, never on the word.
    private var homeworkTitle: some View {
        Label {
            Text(Copy.homework)
                .font(LilyTheme.Fonts.itemTitle)
        } icon: {
            Image(systemName: DesignTokens.Symbols.homework)
                .foregroundStyle(Color.lilyAccent)
                .accessibilityHidden(true)
        }
        .accessibilityAddTraits(.isHeader)
    }

    /// When the notes were written, in the device's zone as the page's other moments are, and whether they were
    /// edited since.
    private var stamp: String {
        Copy.stamp(SessionTimeFormat().moment(notes.writtenAt, relativeTo: moment), isEdited: notes.updatedAt != nil)
    }

    private var foot: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            Text(stamp)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(AccessibilityIdentifiers.sessionNotesStamp)
            Spacer(minLength: DesignTokens.Spacing.sm)
            if let onEdit {
                Button(Copy.edit, action: onEdit)
                    .lilyTextButton(font: LilyTheme.Fonts.caption)
                    .accessibilityIdentifier(AccessibilityIdentifiers.sessionNotesEdit)
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.xs)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: true)
    ContentScreen {
        ScrollView {
            if let own = coaches[MockCoachFixtures.callerMarker], let offer = own.offers.first {
                let session = Booking(id: MockCoachFixtures.piotrFinishedSessionID,
                                      coach: own,
                                      bookerId: MockCoachFixtures.personID("Piotr"),
                                      bookerName: "Piotr",
                                      offer: offer,
                                      startsAt: Date.now - .day,
                                      createdAt: .now - 3 * .day)
                    .approving(at: .now - 2 * .day)
                let draft = SessionNotesDraft(summary: MockCoachFixtures.notesSummary,
                                              homework: MockCoachFixtures.notesHomework)
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    SessionNotesSection(booking: session, role: .coach, moment: .now, dependencies: dependencies)
                    SessionNotesSection(booking: session.writingNotes(draft, at: .now - .hour),
                                        role: .booker,
                                        moment: .now,
                                        dependencies: dependencies)
                }
                .padding(DesignTokens.Layout.detailMargin)
            }
        }
    }
}
