import SwiftUI

/// The weeks of a page of starts side by side, one to a page. A sideways drag follows the finger and comes to
/// rest on a week; `shown`, the week the model holds, moved by anything else (an arrow of the week's header)
/// slides its page in, and under Reduce Motion stands there at once. Each page scrolls up and down by itself:
/// the two scroll views are the system's own, which hands a drag to the one whose way it set off. The pages
/// that are off screen stay built, so a week read ahead is there when it slides in, and are hidden from
/// VoiceOver and from a test's queries, which meet the week on screen alone. Building a week's grid takes
/// longer than a frame, so a page takes up what was read for it only while the pages stand: it asks the
/// pager's drive whether they do, and is told each time they have come to stand (`weekPagesStand`), so a
/// move draws nothing anew.
struct CoachWeekPager<Page: View>: View {
    let weeks: [WeekSpan]
    /// The week on screen, as the model holds it.
    let shown: WeekSpan
    /// The user's drag brought another week on screen.
    let onShow: (WeekSpan) -> Void
    let page: (WeekSpan) -> Page
    @Environment(\.motion) private var motion
    /// Where the pages stand: on the model's week from the first frame, and wherever it is sent after.
    @State private var position: ScrollPosition
    /// Not observed: what the scroll view reports while it moves re-runs nothing.
    @State private var drive = WeekPagerDrive()
    /// How often the pages have come to stand: what their pages take up their weeks on.
    @State private var stands = 0

    init(weeks: [WeekSpan],
         shown: WeekSpan,
         onShow: @escaping (WeekSpan) -> Void,
         @ViewBuilder page: @escaping (WeekSpan) -> Page) {
        self.weeks = weeks
        self.shown = shown
        self.onShow = onShow
        self.page = page
        _position = State(initialValue: ScrollPosition(id: shown.first))
    }

    private var slide: Animation? {
        motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.normal) : nil
    }

    var body: some View {
        // A page is the pager's own size, measured, never the container's: a `containerRelativeFrame` would
        // take off a safe area that paging does not, and the pages would drift from where they come to rest.
        GeometryReader { geometry in
            pages(of: geometry.size)
        }
    }

    private func pages(of size: CGSize) -> some View {
        // Read here: the scroll view's reports are judged by values, never by the view.
        let count = weeks.count
        return ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(weeks, id: \.first) { week in
                    page(week)
                        .frame(width: size.width, height: size.height, alignment: .top)
                        .accessibilityHidden(week != shown)
                        .id(week.first)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        // Sideways only: each page's own scroll keeps its indicator.
        .scrollIndicators(.hidden, axes: .horizontal)
        .scrollPosition($position)
        .environment(\.weekPagesStand, WeekPagesStand(drive: drive, count: stands))
        .onScrollPhaseChange { _, phase, context in
            let standing = WeekPaging.page(of: context.geometry, pageWidth: size.width, count: count)
            let rested = drive.phaseChanged(to: phase, at: standing)
            rest(on: rested, squarely: WeekPaging.restsOnAPage(context.geometry, pageWidth: size.width))
            if drive.isAtRest { stands += 1 }
        }
        .onScrollGeometryChange(for: Int?.self,
                                of: { WeekPaging.page(of: $0, pageWidth: size.width, count: count) },
                                action: { _, standing in show(drive.reported(standing)) })
        .onChange(of: shown) { _, week in follow(week) }
        .onChange(of: stands) { followOn() }
        // The pages appear on the model's week, and stand on it again once a page changed width (a window
        // resized, a device turned) or the pages lost their first (the week's turn, which leaves the rest
        // where they stood, a page off).
        .onAppear { stand(on: shown) }
        .onChange(of: size.width) { stand(on: shown) }
        .onChange(of: weeks.first) { stand(on: shown) }
    }

    /// Moves the pages to the model's week, where they do not stand on it and no slide of the model's is on
    /// its way: a scroll view sent elsewhere in mid-slide draws its pages back to where that slide began, so a
    /// slide runs its course and the pages are sent on from where it comes to rest (`followOn`).
    private func follow(_ week: WeekSpan) {
        let index = weeks.firstIndex(of: week)
        guard drive.modelShows(index, sliding: slide != nil) else { return }
        guard let slide else { return stand(on: week) }
        // A slide that had nowhere to go ends without a word from the scroll view: its end says so.
        withAnimation(slide, { position.scrollTo(id: week.first) }, completion: {
            if drive.slideEnded(headingTo: index) { stands += 1 }
        })
    }

    /// The pages have come to stand, and go on to the week the model moved on to during the slide that
    /// brought them here. One turn later, so their pages take up what was read first: the week they slide on
    /// to fills from this stand, not from the next, and the slide builds nothing on its way.
    private func followOn() {
        Task { @MainActor in
            guard let next = drive.takeNext(), weeks.indices.contains(next) else { return }
            follow(weeks[next])
        }
    }

    /// Puts the pages on a week at once, with no slide.
    private func stand(on week: WeekSpan) {
        position.scrollTo(id: week.first)
        stands += 1
    }

    /// Tells the model the week the user's drag brought on screen.
    private func show(_ index: Int?) {
        guard let index, weeks.indices.contains(index), weeks[index] != shown else { return }
        onShow(weeks[index])
    }

    /// The user's drag came to rest. The model hears of the week; pages a touch stopped between two weeks (one
    /// that caught a slide and let go without a drag) are brought to stand on the nearer one.
    private func rest(on index: Int?, squarely: Bool) {
        guard let index, weeks.indices.contains(index) else { return }
        show(index)
        if !squarely {
            withAnimation(slide) { position.scrollTo(id: weeks[index].first) }
        }
    }
}

/// Where a pager stands, by what its scroll view reports. Pure, so tests pin it.
nonisolated enum WeekPaging {
    /// The page most of which is in view: the offset in whole pages, rounded, within the pages there are;
    /// `nil` before the pages have a width.
    static func page(at offset: CGFloat, pageWidth: CGFloat, count: Int) -> Int? {
        guard pageWidth > 0, count > 0 else { return nil }
        return min(max(Int((offset / pageWidth).rounded()), 0), count - 1)
    }

    /// Whether the pages stand on one of them, not between two.
    static func restsOnAPage(at offset: CGFloat, pageWidth: CGFloat) -> Bool {
        guard pageWidth > 0 else { return true }
        let pages = offset / pageWidth
        return abs(pages - pages.rounded()) * pageWidth < DesignTokens.Layout.weekPageRestTolerance
    }

    static func page(of geometry: ScrollGeometry, pageWidth: CGFloat, count: Int) -> Int? {
        page(at: offset(of: geometry), pageWidth: pageWidth, count: count)
    }

    static func restsOnAPage(_ geometry: ScrollGeometry, pageWidth: CGFloat) -> Bool {
        restsOnAPage(at: offset(of: geometry), pageWidth: pageWidth)
    }

    /// The offset counts from under the leading inset, like the top one of a scroll view that scrolls down.
    private static func offset(of geometry: ScrollGeometry) -> CGFloat {
        geometry.contentOffset.x + geometry.contentInsets.leading
    }
}

/// Who moves a pager, and so whose word the page it stands on is. While the finger moves the pages, or the
/// momentum it left does, or the system scrolls them for the user (VoiceOver's scroll), the page they report is
/// the user's choice and goes to the model, at the moment most of it is in view and again where the pages come
/// to rest. The model's own slide is reported too and tells the model nothing, so a slide across two pages never
/// shows the model the one between; nor does a window changing width, which moves the pages at rest. The
/// model's week moves the pages only where they do not stand on it already: a week the drag brought is not
/// sent back to the pager. A slide the model asked for runs its course: a week the model moves on to
/// meanwhile (a second arrow) is kept, and the pages are sent there from where the slide comes to rest. The
/// pages stand while nobody moves them and no slide the model asked for is on its way, which an arrow's slide
/// is from the moment of its tap.
final class WeekPagerDrive {
    /// What moves the pages.
    nonisolated enum Mover: Equatable, Sendable {
        case nobody
        case user
        case model
    }

    /// The page the scroll view last reported; `nil` before its first report.
    private(set) var page: Int?
    private(set) var mover = Mover.nobody
    /// The page a slide the model asked for is heading to, until the pages come to rest or the user takes
    /// them: the slide the scroll view reports next is that one.
    private var heading: Int?
    /// The page the model moved on to while a slide it asked for was on its way, until that slide comes to
    /// rest or the user takes the pages.
    private var next: Int?

    /// Whether the pages stand: nothing moves them, and nothing is about to.
    var isAtRest: Bool { mover == .nobody && heading == nil }

    /// The slide the model asked for to the page at `index` has run its time. Answers whether the pages have
    /// come to stand by it: a slide that had nowhere to go is ended here, since the scroll view reports nothing
    /// of it; one the scroll view still runs, or the user caught, ends by its phases. A slide ends its own
    /// heading alone: the pages sent on to another page meanwhile are still on their way there.
    func slideEnded(headingTo index: Int?) -> Bool {
        guard mover == .nobody, let heading, heading == index else { return false }
        self.heading = nil
        return true
    }

    /// The model shows the week at `index`. Answers whether the pages must be moved to stand on it now: not
    /// where they stand on it already, and not while a slide the model asked for is on its way: a scroll view
    /// sent elsewhere in mid-slide draws its pages back to where that slide began, so the week is kept for
    /// where the slide comes to rest (`takeNext`). `sliding` says the pages will slide there, not stand there
    /// at once.
    func modelShows(_ index: Int?, sliding: Bool) -> Bool {
        guard let index else { return false }
        guard heading == nil else {
            next = index
            return false
        }
        next = nil
        guard index != page else { return false }
        heading = sliding ? index : nil
        return true
    }

    /// The page the model moved on to during the slide that has come to rest, answered once.
    func takeNext() -> Int? {
        guard isAtRest else { return nil }
        defer { next = nil }
        return next
    }

    /// Takes the scroll view's phase and where the pages stand. Answers the page to tell the model: the one
    /// the user's drag came to rest on.
    func phaseChanged(to phase: ScrollPhase, at page: Int?) -> Int? {
        let wasUsers = mover == .user
        mover = whoMoves(in: phase)
        if mover != .model { heading = nil }
        // The user took the pages: where they come to rest is the model's week.
        if mover == .user { next = nil }
        if let page { self.page = page }
        return wasUsers && mover == .nobody ? page : nil
    }

    /// Takes the page most of which is in view. Answers the page to tell the model: this one, while the user
    /// moves the pages.
    func reported(_ page: Int?) -> Int? {
        guard let page else { return nil }
        self.page = page
        return mover == .user ? page : nil
    }

    /// A slide is the model's when the model asked for one; any other, and every drag, is the user's.
    private func whoMoves(in phase: ScrollPhase) -> Mover {
        switch phase {
        case .idle: .nobody
        case .animating: heading == nil ? .user : .model
        default: .user
        }
    }
}

/// What a pager tells its pages of its standing: whom to ask whether the pages stand right now, and how often
/// they have come to stand, which changes when they do. Asking costs nothing; only coming to stand draws the
/// pages again.
nonisolated struct WeekPagesStand: Equatable, Sendable {
    let drive: WeekPagerDrive?
    let count: Int

    /// Outside a pager nothing moves.
    @MainActor var isAtRest: Bool { drive?.isAtRest ?? true }

    static func == (lhs: WeekPagesStand, rhs: WeekPagesStand) -> Bool {
        lhs.count == rhs.count
    }
}

extension EnvironmentValues {
    /// The standing of the pager a page lies in.
    @Entry var weekPagesStand = WeekPagesStand(drive: nil, count: 0)
}
