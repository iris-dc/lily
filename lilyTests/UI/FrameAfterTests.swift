import Testing
@testable import lily

/// `FrameAfter`: the work runs once, in a frame after the call, never in the call itself; work left waiting
/// by an earlier call is dropped for the later one; and work that was cancelled does not run.
@MainActor
struct FrameAfterTests {
    /// Waits until `holds`, two seconds at most: a frame comes on the screen's clock.
    private func wait(until holds: () -> Bool) async throws {
        for _ in 0..<200 where !holds() {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    /// Several frames: whatever waited for the next one has run.
    private func frames() async throws {
        try await Task.sleep(for: .milliseconds(150))
    }

    @Test func theWorkRunsOnceInALaterFrame() async throws {
        let frameAfter = FrameAfter()
        var runs = 0
        frameAfter.run { runs += 1 }
        #expect(runs == 0, "not in the call itself")
        try await wait { runs == 1 }
        try await frames()
        #expect(runs == 1, "once, and not again in the frames after")
    }

    @Test func aLaterCallDropsTheWorkThatWaited() async throws {
        let frameAfter = FrameAfter()
        var ran: [String] = []
        frameAfter.run { ran.append("first") }
        frameAfter.run { ran.append("second") }
        try await wait { !ran.isEmpty }
        try await frames()
        #expect(ran == ["second"])
    }

    @Test func cancelledWorkDoesNotRun() async throws {
        let frameAfter = FrameAfter()
        var runs = 0
        frameAfter.run { runs += 1 }
        frameAfter.cancel()
        try await frames()
        #expect(runs == 0)
    }
}
