import Foundation
import Testing
@testable import lily

/// The span around now an instant for a game, a tournament or a match may lie in: the backend's own, which the mocks
/// answer by, and the narrower one the forms keep to, so a draft that passes never earns the backend's 400.
struct InstantWindowTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// Laurel's `time-window` block as its `src/main/resources/application.yaml` holds it, key by key: the one
    /// place the app's copy of the backend's rule is compared with what the backend is configured with. A change
    /// there is made here first, and the mocks and the forms follow from the constants.
    private static let laurelsBlock = [
        "past": "P1D", "future": "P731D", "kept-from": "2020-01-01T00:00:00Z", "kept-until": "2100-01-01T00:00:00Z",
    ]

    /// Whole days of an ISO-8601 duration of the `P<n>D` shape, the only one the block uses.
    private static func seconds(ofDays duration: String) throws -> TimeInterval {
        let days = try #require(Int(duration.dropFirst().dropLast()))
        #expect(duration.hasPrefix("P") && duration.hasSuffix("D"))
        return TimeInterval(days) * 86_400
    }

    @Test func theBackendsWindowAndKeptRangeAreLaurels() throws {
        let block = Self.laurelsBlock
        let instants = ISO8601DateFormatter()

        #expect(AppConfig.TimeWindow.backendPast == (try Self.seconds(ofDays: try #require(block["past"]))))
        #expect(AppConfig.TimeWindow.backendFuture == (try Self.seconds(ofDays: try #require(block["future"]))))
        #expect(AppConfig.TimeWindow.keptFrom == instants.date(from: try #require(block["kept-from"])))
        #expect(AppConfig.TimeWindow.keptUntil == instants.date(from: try #require(block["kept-until"])))
        #expect(InstantWindow.backend == InstantWindow(past: 86_400, future: 731 * 86_400))
    }

    /// 730 days ahead and 23 hours back: a day and an hour short of the backend's ends, and the two years the hint
    /// names.
    @Test func theFormsStayStrictlyInsideTheBackendsWindow() {
        #expect(AppConfig.TimeWindow.future == 730 * 86_400 && AppConfig.TimeWindow.futureYears == 2)
        #expect(AppConfig.TimeWindow.past == 23 * 3_600)
        #expect(InstantWindow.forms.future < InstantWindow.backend.future)
        #expect(InstantWindow.forms.past < InstantWindow.backend.past)
        #expect(InstantWindow.backend.admits(InstantWindow.forms.latest(now: now), now: now))
        #expect(InstantWindow.backend.admits(InstantWindow.forms.earliest(now: now), now: now))
    }

    /// Both ends are in, a second past either is out, as `TimeWindowProperties.admits` reads them.
    @Test func theEndsAreInAndASecondPastThemIsOut() {
        let window = InstantWindow.backend
        let earliest = now.addingTimeInterval(-86_400)
        let latest = now.addingTimeInterval(731 * 86_400)

        #expect(window.earliest(now: now) == earliest && window.latest(now: now) == latest)
        #expect(window.admits(earliest, now: now) && window.admits(latest, now: now) && window.admits(now, now: now))
        #expect(!window.admits(earliest.addingTimeInterval(-1), now: now))
        #expect(!window.admits(latest.addingTimeInterval(1), now: now))
    }

    /// Only a stored instant from 2020 to 2100, both ends in, is kept by sending it back: one outside was written
    /// before the window and the edit that touches it must send a new one (`TimeWindowProperties.keeps`).
    @Test func aStoredInstantOutsideTheKeptRangeIsNotKept() {
        let window = InstantWindow.backend
        let from = AppConfig.TimeWindow.keptFrom
        let until = AppConfig.TimeWindow.keptUntil

        #expect(InstantWindow.isKept(from, stored: from) && InstantWindow.isKept(until, stored: until))
        #expect(window.admits(from, keeping: from, now: now) && window.admits(until, keeping: until, now: now))
        for outside in [from.addingTimeInterval(-1), until.addingTimeInterval(1), .distantPast, .distantFuture] {
            #expect(!InstantWindow.isKept(outside, stored: outside))
            #expect(!window.admits(outside, keeping: outside, now: now))
        }
        #expect(!InstantWindow.isKept(from, stored: nil), "nothing stored, nothing kept")
    }

    /// A picker for an instant that may lie in the past begins a little inside the forms' window, so the first
    /// time it offers still passes a check that reads the clock some minutes later.
    @Test func aPickerBeginsALittleInsideTheFormsWindow() {
        let first = InstantWindow.forms.pickerEarliest(now: now)

        #expect(first == InstantWindow.forms.earliest(now: now).addingTimeInterval(300))
        #expect(InstantWindow.forms.admits(first.addingTimeInterval(-59), now: now.addingTimeInterval(240)))
    }

    /// An instant sent as it is stored is no new instant, however far off; a new one in its place is judged, and an
    /// absent one passes.
    @Test func aStoredInstantSentBackIsKeptWhereverItLies() {
        let window = InstantWindow.backend
        let lastMonth = now.addingTimeInterval(-30 * 86_400)
        let farAhead = now.addingTimeInterval(900 * 86_400)

        #expect(window.admits(lastMonth, keeping: lastMonth, now: now))
        #expect(window.admits(farAhead, keeping: farAhead, now: now))
        #expect(!window.admits(lastMonth, keeping: nil, now: now))
        #expect(!window.admits(lastMonth, keeping: farAhead, now: now), "another stored instant keeps nothing")
        #expect(!window.admits(lastMonth.addingTimeInterval(60), keeping: lastMonth, now: now), "moved a minute: a new instant")
        #expect(window.admits(nil, keeping: lastMonth, now: now) && window.admits(nil, keeping: nil, now: now))
        #expect(window.admits(now, keeping: lastMonth, now: now), "a new instant inside the window passes as ever")
    }

    /// The backend stores whole seconds and compares at them, so the fraction a device's date carries changes nothing.
    @Test func storedAndSentAreComparedAtTheSecond() {
        let stored = Date(timeIntervalSince1970: 1_700_000_000)

        #expect(InstantWindow.isSameSecond(stored, stored.addingTimeInterval(0.999)))
        #expect(!InstantWindow.isSameSecond(stored, stored.addingTimeInterval(1)))
        #expect(!InstantWindow.isSameSecond(stored, stored.addingTimeInterval(-0.001)))
        #expect(InstantWindow.backend.admits(stored.addingTimeInterval(0.5), keeping: stored, now: now))
    }
}
