import Testing
@testable import lily

/// Which pages a stack builds: one for every entry its path holds, none for the page a stack that was replaced
/// had on top, which the new stack is asked for once with its path empty.
struct StackPageRuleTests {
    @Test func aPageIsBuiltForAnEntryThePathHolds() {
        #expect(StackPageRule.builds(pathHoldsPages: true, hasStood: false))
        #expect(StackPageRule.builds(pathHoldsPages: true, hasStood: true))
    }

    @Test func aPageThatStoodOnThePathStaysWhileItIsPopped() {
        #expect(StackPageRule.builds(pathHoldsPages: false, hasStood: true))
    }

    @Test func aPageAskedForWithAnEmptyPathThatNeverStoodThereIsNotBuilt() {
        #expect(!StackPageRule.builds(pathHoldsPages: false, hasStood: false))
    }
}
