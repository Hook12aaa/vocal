import Combine
import Testing
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct AutomaticRetryTests {
    @Test func automaticRetryOnceThenJam() async throws {
        let h = try ControllerHarness(focus: [noteX])
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .failure(FakeFailure()))
        #expect(try await h.transcriber.waitForCalls(2) == [a, a])
        await h.transcriber.resolve(a, with: .failure(FakeFailure()))
        try await h.waitUntilQueueDrains()

        #expect(h.controller.state == .jam(.transcriptionFailed))
        #expect(await h.transcriber.calls == [a, a])
        #expect(try h.isKeptAsFailed(a))
        #expect(h.inserter.log.isEmpty)
    }

    @Test func automaticRetrySucceedsSilently() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX])
        var seen: [PillState] = []
        let watching = h.controller.$state.sink { seen.append($0) }
        defer { watching.cancel() }
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .failure(FakeFailure()))
        await h.transcriber.resolve(a, with: .success("second pass"))
        try await h.waitUntilQueueDrains()

        #expect(await h.transcriber.calls == [a, a])
        #expect(h.controller.state == .landed(words: 2, typed: true))
        #expect(h.inserter.log == [.type("second pass")])
        #expect(!seen.contains { if case .jam = $0 { true } else { false } })
        #expect(try h.store.failedTake() == nil)
        #expect(try h.store.orphans().isEmpty)
    }

    @Test func modelMissingIsNotRetriedAndKeepsTheTake() async throws {
        let h = try ControllerHarness(focus: [noteX])
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .failure(TranscriberError.modelMissing))
        try await h.waitUntilQueueDrains()

        #expect(await h.transcriber.calls == [a])
        #expect(h.controller.state == .jam(.modelMissing))
        #expect(try h.isKeptAsFailed(a))
        #expect(h.inserter.log.isEmpty)
    }

    @Test func lateProgressFromTheFailedAttemptIsIgnored() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX])
        let (id, a) = try await h.startListening(number: 1)
        h.controller.toggle()
        var seen: [PillState] = []
        let watching = h.controller.$state.sink { seen.append($0) }
        defer { watching.cancel() }

        await h.transcriber.resolve(a, with: .failure(FakeFailure()))
        _ = try await h.transcriber.waitForCalls(2)
        await h.transcriber.reportProgress(0.9, call: 0)
        await h.transcriber.reportProgress(0.2, call: 1)
        await h.transcriber.reportProgress(0.35, call: 1)
        try await h.waitForState(.reading(progress: 0.35, take: id))
        #expect(seen.contains(.reading(progress: 0.2, take: id)))
        #expect(!seen.contains(.reading(progress: 0.9, take: id)))

        await h.transcriber.resolve(a, with: .success("second pass"))
        try await h.waitUntilQueueDrains()
        #expect(h.controller.state == .landed(words: 2, typed: true))
    }
}
