import Foundation
import Testing
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct FailedTakeRetryTests {
    @Test func recoveredTakeIsReportedAndCanBeRetried() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX], failedTakeKept: true)
        let failed = try #require(try h.store.failedTake())

        h.controller.report(.transcriptionFailed)
        #expect(h.controller.state == .jam(.transcriptionFailed))

        h.controller.retryFailedTake()
        await h.transcriber.resolve(failed, with: .success("words kept"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.type("words kept")])
        #expect(try h.store.failedTake() == nil)
    }

    @Test func retryUsesFailedTakeAndClearsIt() async throws {
        let h = try ControllerHarness(focus: [noteX, noteY, noteY])
        let a = try await h.recordTake(number: 1)
        await h.failBothAttempts(of: a)
        try await h.waitForState(.jam(.transcriptionFailed))
        let failed = try #require(try h.store.failedTake())

        h.controller.retryFailedTake()
        #expect(h.controller.pendingCount == 1)
        await h.transcriber.resolve(failed, with: .success("second time lucky"))
        try await h.waitUntilQueueDrains()

        #expect(await h.transcriber.calls == [a, a, failed])
        #expect(h.inserter.log == [.type("second time lucky")])
        #expect(h.controller.state == .landed(words: 3, typed: true))
        #expect(try h.store.failedTake() == nil)
        #expect(h.focus.unconsumed == 0)
    }

    @Test func failureDuringLaterRecordingSurfacesAfterQueueDrains() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX, noteX])
        let a = try await h.recordTake(number: 1)
        let (b, _) = try await h.startListening(number: 2)

        await h.failBothAttempts(of: a)
        try await h.waitUntilQueueDrains()
        #expect(h.controller.state == .listening(silence, takeStartedAt: startDate, take: b))

        h.controller.toggle()
        let bURL = await h.recorder.startedURLs[1]
        await h.transcriber.resolve(bURL, with: .success("bee lands"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.type("bee lands")])
        #expect(h.controller.state == .jam(.transcriptionFailed))
        #expect(try h.isKeptAsFailed(a))
    }

    @Test func successfulRetryLeavesNewerFailedTakeAlone() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX, noteX])
        let a = try await h.recordTake(number: 1)
        await h.failBothAttempts(of: a)
        try await h.waitForState(.jam(.transcriptionFailed))
        let f = try #require(try h.store.failedTake())

        h.controller.retryFailedTake()
        _ = try await h.transcriber.waitForCalls(3)
        let (_, c) = try await h.startListening(number: 2)
        try await h.recorder.interrupt(.deviceLost)
        try await h.waitForState(.jam(.micDisconnected))

        await h.transcriber.resolve(f, with: .success("retry ok"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.type("retry ok")])
        #expect(try h.isKeptAsFailed(c))
        let failed = try #require(try h.store.failedTake())
        #expect(FileManager.default.fileExists(atPath: failed.path))
        #expect(h.controller.state == .jam(.micDisconnected))
    }

    @Test func retrySupersededByLaterFailureJamsWithoutTouchingNewSlot() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX, noteX])
        let a = try await h.recordTake(number: 1)
        await h.failBothAttempts(of: a)
        try await h.waitForState(.jam(.transcriptionFailed))
        let b = try await h.recordTake(number: 2)
        _ = try await h.transcriber.waitForCalls(3)

        h.controller.retryFailedTake()
        await h.failBothAttempts(of: b)
        try await h.waitUntilQueueDrains()

        #expect(await h.transcriber.calls == [a, a, b, b])
        #expect(h.inserter.log.isEmpty)
        #expect(h.controller.state == .jam(.transcriptionFailed))
        #expect(try h.isKeptAsFailed(b))
    }

    @Test func aFailedTakeKeptFromBeforeIsOfferedAtLaunch() throws {
        let h = try ControllerHarness(focus: [], failedTakeKept: true)
        #expect(h.controller.state == .jam(.transcriptionFailed))
        #expect(h.controller.resting == .jam(.transcriptionFailed))
    }

    @Test func restingOffersTheKeptTakeUntilItLands() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX, noteX, noteX, noteX])
        #expect(h.controller.resting == .idle)
        let a = try await h.recordTake(number: 1)
        await h.failBothAttempts(of: a)
        try await h.waitForState(.jam(.transcriptionFailed))
        #expect(h.controller.resting == .jam(.transcriptionFailed))

        let b = try await h.recordTake(number: 2)
        await h.transcriber.resolve(b, with: .success("bee"))
        try await h.waitForState(.landed(words: 1, typed: true))
        #expect(h.controller.resting == .jam(.transcriptionFailed))

        let failed = try #require(try h.store.failedTake())
        h.controller.retryFailedTake()
        await h.transcriber.resolve(failed, with: .success("kept words"))
        try await h.waitUntilQueueDrains()
        #expect(h.controller.state == .landed(words: 2, typed: true))
        #expect(h.controller.resting == .idle)
    }

    @Test func retryWhoseFileIsGoneRestsWithNothingToRetry() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX])
        let a = try await h.recordTake(number: 1)
        await h.failBothAttempts(of: a)
        try await h.waitForState(.jam(.transcriptionFailed))
        let failed = try #require(try h.store.failedTake())

        h.controller.retryFailedTake()
        try FileManager.default.removeItem(at: failed)
        try await h.waitUntilQueueDrains()
        #expect(h.controller.state == .idle)
        #expect(h.controller.resting == .idle)
    }

    @Test func retryWithNoKeptTakeRests() async throws {
        let h = try ControllerHarness(focus: [noteX])
        let a = try await h.recordTake(number: 1)
        await h.failBothAttempts(of: a)
        try await h.waitForState(.jam(.transcriptionFailed))
        try FileManager.default.removeItem(at: try #require(try h.store.failedTake()))

        h.controller.retryFailedTake()
        #expect(h.controller.state == .idle)
        #expect(h.controller.pendingCount == 0)
    }
}
