import Testing
import VocalCore

struct PromptSpacingTests {
    private let start = ContinuousClock.now

    private func answers(_ offsets: [Duration]) -> [Bool] {
        var spacing = PromptSpacing()
        return offsets.map { spacing.allows(at: start + $0) }
    }

    @Test func firstAskIsAllowed() {
        #expect(answers([.zero]) == [true])
    }

    @Test func asksWithinThreeSecondsAreOne() {
        #expect(answers([.zero, .milliseconds(200), .milliseconds(2_999), .seconds(3)]) == [true, false, false, true])
    }

    @Test func refusedAsksDoNotExtendTheWait() {
        #expect(answers([.zero, .seconds(2), .milliseconds(3_100)]) == [true, false, true])
    }
}
