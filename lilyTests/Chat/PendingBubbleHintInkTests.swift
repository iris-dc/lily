import SwiftUI
import Testing
@testable import lily

/// The hint under a failed bubble, read off a picture of the row: where it takes two lines, both end at the
/// bubble's right edge, as its one line does. Read in Russian, whose hints are the long ones.
@MainActor
struct PendingBubbleHintInkTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
    private static let width: CGFloat = 280
    /// How far two lines' ends may lie apart: their last letters differ, the edge they are set to does not.
    private static let tolerance: CGFloat = 3

    private func inRussian<Value>(_ work: () -> Value) -> Value {
        let context = AppLocale.Context(language: .russian, current: { Locale(identifier: "en_US") })
        return AppLocale.$scoped.withValue(context, operation: work)
    }

    @Test func aHintOfTwoLinesEndsBothAtTheBubblesEdge() async throws {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [.fixture(id: "m1")]))
        viewModel.draft.text = "hello"
        harness.chat.sendErrors = [AppError.attachmentTypeNotAllowed]
        await viewModel.send()
        let bubble = try #require(viewModel.pending.first)
        let hint = inRussian { AppBranding.Chat.failedHint(for: bubble) }
        #expect(hint.hasPrefix("Не отправлено."))

        let row = PendingMessageBubble(message: bubble, viewModel: viewModel, onTapQuote: { _ in })
            .environment(\.transcriptWidth, Self.width)
            .frame(width: Self.width)
        let drawn = try #require(inRussian { Picture.drawing(row) }).inkRightEdges
        // The bubble, then the hint's two lines.
        #expect(drawn.count == 3, "bands end at \(drawn)")
        let lines = drawn.suffix(2)
        #expect(abs((lines.first ?? 0) - (lines.last ?? 0)) <= Self.tolerance, "the hint's lines end at \(lines)")
        #expect(abs((drawn.first ?? 0) - (lines.last ?? 0)) <= Self.tolerance, "the bubble ends at \(drawn.first ?? 0)")

        // The same words set from the left end their second line short of the first: the picture can tell.
        let leading = Text(hint).font(.caption2).frame(width: 200, alignment: .trailing)
        let plain = try #require(Picture.drawing(leading)).inkRightEdges
        #expect(plain.count == 2 && abs((plain.first ?? 0) - (plain.last ?? 0)) > 10, "set from the left: \(plain)")
    }
}
