import Combine
import Foundation
import Testing
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct RecordingTests {
    @Test func startsImmediatelyWhileEarlierTakeTranscribes() async throws {
        let h = try ControllerHarness(focus: [noteX])
        let a = try await h.recordTake(number: 1)
        #expect(try await h.transcriber.waitForCalls(1) == [a])

        _ = try await h.startListening(number: 2)
        #expect(h.controller.pendingCount == 1)

        await h.transcriber.resolve(a, with: .success(""))
        try await h.waitUntilQueueDrains()
    }

    @Test func listeningAndReadingCarryTheRecordedTakeAndRetryCarriesNone() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX, noteX])
        let (id, a) = try await h.startListening(number: 1)
        #expect(a == h.store.url(of: id))
        #expect(h.controller.isRecording)

        h.controller.toggle()
        #expect(!h.controller.isRecording)
        #expect(h.controller.state == .reading(progress: nil, take: id))
        await h.failBothAttempts(of: a)
        try await h.waitForState(.jam(.transcriptionFailed))
        let failed = try #require(try h.store.failedTake())

        h.controller.retryFailedTake()
        #expect(h.controller.state == .reading(progress: nil, take: nil))
        await h.transcriber.resolve(failed, with: .success("again"))
        try await h.waitUntilQueueDrains()
    }

    @Test func listeningOnlyAfterRecorderConfirmsInput() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX], recorder: FakeRecorder(holdsStart: true))

        h.controller.toggle()
        guard case .starting(let id) = h.controller.state else {
            Issue.record("expected starting, got \(h.controller.state)")
            return
        }
        let a = try await h.recorder.waitForStarts(1)[0]
        #expect(h.controller.state == .starting(take: id))

        await h.recorder.confirmInputRunning()
        try await h.waitForState(.listening(silence, takeStartedAt: startDate, take: id))

        h.controller.toggle()
        await h.transcriber.resolve(a, with: .success("live"))
        try await h.waitUntilQueueDrains()
        #expect(h.controller.state == .landed(words: 1, typed: true))
    }

    @Test func frameBeforeTheInputRunsDoesNotTurnOnListening() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX], recorder: FakeRecorder(holdsStart: true))
        var seen: [PillState] = []
        let watching = h.controller.$state.sink { seen.append($0) }
        defer { watching.cancel() }
        h.controller.toggle()
        guard case .starting(let id) = h.controller.state else {
            Issue.record("expected starting, got \(h.controller.state)")
            return
        }
        let a = try await h.recorder.waitForStarts(1)[0]

        try await h.recorder.emit(loud)
        await h.recorder.confirmInputRunning()
        try await h.waitForState(.listening(silence, takeStartedAt: startDate, take: id))
        #expect(!seen.contains(.listening(loud, takeStartedAt: startDate, take: id)))

        h.controller.toggle()
        await h.transcriber.resolve(a, with: .success("kept"))
        try await h.waitUntilQueueDrains()
    }

    @Test func noMicPermissionJams() async throws {
        let h = try ControllerHarness(focus: [], micGranted: false)

        h.controller.toggle()

        #expect(h.controller.state == .jam(.micAccessOff))
        #expect(await h.recorder.startedURLs.isEmpty)
        #expect(h.controller.pendingCount == 0)
    }

    @Test func missingModelJamsBeforeRecording() async throws {
        let h = try ControllerHarness(focus: [], modelInstalled: false)

        h.controller.toggle()

        #expect(h.controller.state == .jam(.modelMissing))
        #expect(await h.recorder.startedURLs.isEmpty)
        #expect(h.controller.pendingCount == 0)
    }

    @Test func recorderStartFailureJamsMicUnavailable() async throws {
        let h = try ControllerHarness(focus: [], recorder: FakeRecorder(failStart: true))

        h.controller.toggle()
        try await h.waitForState(.jam(.micUnavailable))

        #expect(try h.store.failedTake() == nil)
        #expect(await h.recorder.stopCount == 0)
        #expect(h.controller.pendingCount == 0)
    }

    @Test func recorderStartFailureAfterStopJamsMicUnavailable() async throws {
        let h = try ControllerHarness(focus: [noteX], recorder: FakeRecorder(failStart: true))

        h.controller.toggle()
        h.controller.toggle()
        try await h.waitUntilQueueDrains()

        #expect(h.controller.state == .jam(.micUnavailable))
        #expect(await h.transcriber.calls.isEmpty)
        #expect(await h.recorder.stopCount == 0)
        #expect(try h.store.failedTake() == nil)
    }

    @Test func recorderStopFailureKeepsTakeAndJamsMicDisconnected() async throws {
        let h = try ControllerHarness(focus: [noteX], recorder: FakeRecorder(failStop: true))
        let a = try await h.recordTake(number: 1)
        try await h.waitUntilQueueDrains()

        #expect(h.controller.state == .jam(.micDisconnected))
        #expect(await h.transcriber.calls.isEmpty)
        #expect(try h.isKeptAsFailed(a))
    }
}
