import Testing
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct FinishTakesTests {
    @Test func finishTakesStopsTheRecordingAndWaitsForEveryTakeToLand() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX, noteX, noteX])
        let a = try await h.recordTake(number: 1)
        h.controller.toggle()
        let b = try await h.recorder.waitForStarts(2)[1]
        #expect(h.controller.hasUnfinishedTakes)

        let finished = Task { await h.controller.finishTakes() }
        try await h.recorder.waitForStops(2)
        await h.transcriber.resolve(a, with: .success("alpha"))
        await h.transcriber.resolve(b, with: .success("bee"))
        await finished.value

        #expect(h.inserter.log == [.type("alpha"), .type("bee")])
        #expect(!h.controller.hasUnfinishedTakes)
        #expect(h.controller.pendingCount == 0)
        #expect(try h.store.orphans().isEmpty)
    }

    @Test func finishTakesKeepsAFailingTakeAsFailed() async throws {
        let h = try ControllerHarness(focus: [noteX])
        h.controller.toggle()
        let a = try await h.recorder.waitForStarts(1)[0]

        let finished = Task { await h.controller.finishTakes() }
        await h.failBothAttempts(of: a)
        await finished.value

        #expect(try h.isKeptAsFailed(a))
        #expect(h.controller.state == .jam(.transcriptionFailed))
    }

    @Test func finishTakesWithNothingUnfinishedReturnsAtOnce() async throws {
        let h = try ControllerHarness(focus: [])

        #expect(!h.controller.hasUnfinishedTakes)
        await h.controller.finishTakes()
        #expect(h.controller.state == .idle)
    }
}
