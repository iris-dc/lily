import Foundation

/// What the coach changed on the grid until its write has an outcome: drawn over the week's answer, sent in its
/// turn, and either joined to the answer (it landed) or taken off the grid (it failed, waited behind one that
/// failed, or lost the hours it was computed over to a read).
extension CoachingScheduleViewModel {
    /// The week on screen as the grid draws it: its answer with the edits still out over it.
    var shownSchedule: CoachSchedule? {
        answers[week.first].map { edits.applied(to: $0.schedule, of: week.first) }
    }

    /// A tap on a week that is owed a read: the read is asked for in its turn and nobody waits for it, so a tap
    /// is never held behind what is out. A week read by then is not asked for again.
    func askForOwedRead() {
        let span = week
        Task { [weak self] in
            await self?.enqueue { [weak self] in await self?.read(span, force: false) }
        }
    }

    /// Draws one date's hours over the answer of `span` from now until `settle`; `nil` for a week with no answer.
    func draw(_ day: ScheduleDay, in span: WeekSpan) -> PendingScheduleEdits.Edit? {
        guard let schedule = answers[span.first]?.schedule else { return nil }
        forgetBuiltGrid()
        return edits.add(day, in: span.first, over: schedule)
    }

    /// The edit's write has its outcome: landed, its date joins the week's answer; else the grid shows the date
    /// as the answer has it, with no read needed.
    func settle(_ edit: PendingScheduleEdits.Edit, landed: Bool) {
        edits.remove(edit)
        if landed, let answer = answers[edit.week] {
            answers[edit.week]?.schedule = answer.schedule.replacing(edit.day)
        }
        forgetBuiltGrid()
    }

    /// A fresh answer for `span`: an edit computed over hours that are no longer the stored ones is taken off
    /// the grid, and its write, still waiting, will not be sent. A date's override is written whole, so sending
    /// it would undo what changed the date meanwhile.
    func callOffEdits(of span: WeekSpan, notStandingOn stored: CoachSchedule) {
        for edit in edits.removeEdits(of: span.first, notStandingOn: stored) {
            logger.warning(.coaches, "The hours of \(edit.day.date.wireText) changed before an edit of them was sent: called off")
        }
    }

    /// One write of a drawn edit, in its turn. Landed, its date joins the kept answer, which is good for the
    /// version the write moved the counter to only when nothing else moved the counter meanwhile, else it stays
    /// owed a read. Failed (the store reported it), the edit leaves the grid, the writes waiting behind it are
    /// called off and the week is read again. A write that waited behind a failed one, or whose edit a read
    /// called off, is not sent. Answers whether it landed.
    @discardableResult
    func write(_ edit: PendingScheduleEdits.Edit, in span: WeekSpan, _ send: @escaping () async -> Bool) async -> Bool {
        let epoch = writeEpoch
        var landed = false
        await enqueue { [weak self] in
            guard let self else { return }
            guard epoch == self.writeEpoch, self.edits.holds(edit) else { return self.settle(edit, landed: false) }
            let before = self.changes.version
            landed = await send()
            self.settle(edit, landed: landed)
            if !landed {
                self.writeEpoch += 1
                self.answers[span.first]?.version = Self.staleVersion
                await self.read(span, force: true)
            } else if self.answers[span.first]?.version == before, self.changes.version == before + 1 {
                self.answers[span.first]?.version = self.changes.version
            }
        }
        return landed
    }
}
