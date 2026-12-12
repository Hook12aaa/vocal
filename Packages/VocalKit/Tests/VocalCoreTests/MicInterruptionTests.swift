import Foundation
import Testing
import TestFixtures
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct MicInterruptionTests {
    @Test func deviceLostSavesTake() async throws {
        let h = try ControllerHarness(focus: [])
        _ = try await h.startListening(number: 1)

        try await h.recorder.interrupt(.deviceLost)
        try await h.waitForState(.jam(.micDisconnected))

        #expect(await h.recorder.stopCount == 1)
        #expect(try h.store.failedTake() != nil)
        #expect(try h.store.orphans().isEmpty)
        #expect(h.controller.pendingCount == 0)
    }

    @Test func writeFailureStopsTakeKeepsAudioAndJamsStorageFailed() async throws {
        let h = try ControllerHarness(focus: [])
        h.controller.toggle()
        let a = try await h.recorder.waitForStarts(1)[0]

        try await h.recorder.interrupt(.writeFailed)
        try await h.waitForState(.jam(.storageFailed))

        #expect(await h.recorder.stopCount == 1)
        #expect(try h.isKeptAsFailed(a))
        #expect(try h.store.orphans().isEmpty)
        #expect(h.controller.pendingCount == 0)
        #expect(await h.transcriber.calls.isEmpty)
    }

    @Test func micLostBeforeItRunsMeansNoMicrophone() async throws {
        let h = try ControllerHarness(focus: [], recorder: FakeRecorder(holdsStart: true))
        h.controller.toggle()
        _ = try await h.recorder.waitForStarts(1)

        try await h.recorder.interrupt(.deviceLost)
        await h.recorder.confirmInputRunning()
        try await h.waitForState(.jam(.micUnavailable))
        try await h.recorder.waitForStops(1)
        #expect(try h.store.orphans().isEmpty)
        #expect(try h.store.failedTake() == nil)
        #expect(h.controller.resting == .idle)
    }

    @Test func midTakeSwitchKeepsOneFileAndShowsNotice() async throws {
        let sleeps = HeldSleeps()
        let h = try ControllerHarness(focus: [noteX, noteX], sleep: { await sleeps.sleep($0) })
        let (id, a) = try await h.startListening(number: 1)

        try await h.recorder.interrupt(.switchedToBuiltInMic)
        try await h.waitForState(.notice(.switchedToBuiltInMic, frame: nil))
        #expect(try await sleeps.waitForRequests(1) == [DictationController.noticeHold])

        await sleeps.release()
        try await h.waitForState(.listening(silence, takeStartedAt: startDate, take: id))

        h.controller.toggle()
        await h.transcriber.resolve(a, with: .success("one take kept"))
        try await h.waitUntilQueueDrains()

        #expect(await h.recorder.startedURLs == [a])
        #expect(await h.recorder.stopCount == 1)
        #expect(await h.transcriber.calls == [a])
        #expect(h.inserter.log == [.type("one take kept")])
        #expect(h.controller.state == .landed(words: 3, typed: true))
        #expect(try h.store.failedTake() == nil)
    }

    @Test func framesKeepComingWhileTheNoticeShows() async throws {
        let sleeps = HeldSleeps()
        let h = try ControllerHarness(focus: [noteX, noteX], sleep: { await sleeps.sleep($0) })
        let (id, a) = try await h.startListening(number: 1)

        try await h.recorder.interrupt(.switchedToBuiltInMic)
        try await h.waitForState(.notice(.switchedToBuiltInMic, frame: nil))
        try await h.recorder.emit(loud)
        try await h.waitForState(.notice(.switchedToBuiltInMic, frame: loud))
        try await h.recorder.emit(quiet)
        try await h.waitForState(.notice(.switchedToBuiltInMic, frame: quiet))

        _ = try await sleeps.waitForRequests(1)
        await sleeps.release()
        try await h.waitForState(.listening(quiet, takeStartedAt: startDate, take: id))

        h.controller.toggle()
        await h.transcriber.resolve(a, with: .success("kept"))
        try await h.waitUntilQueueDrains()
    }

    @Test func switchWithinStartingWindow() async throws {
        let sleeps = HeldSleeps()
        let h = try ControllerHarness(focus: [noteX, noteX], recorder: FakeRecorder(holdsStart: true), sleep: { await sleeps.sleep($0) })
        h.controller.toggle()
        guard case .starting(let id) = h.controller.state else {
            Issue.record("expected starting, got \(h.controller.state)")
            return
        }
        let a = try await h.recorder.waitForStarts(1)[0]

        try await h.recorder.interrupt(.switchedToBuiltInMic)
        try await h.waitForState(.notice(.switchedToBuiltInMic, frame: nil))
        _ = try await sleeps.waitForRequests(1)
        await sleeps.release()
        try await h.waitForState(.starting(take: id))

        await h.recorder.confirmInputRunning()
        try await h.waitForState(.listening(silence, takeStartedAt: startDate, take: id))

        h.controller.toggle()
        await h.transcriber.resolve(a, with: .success("kept"))
        try await h.waitUntilQueueDrains()
        #expect(await h.recorder.startedURLs == [a])
        #expect(h.controller.state == .landed(words: 1, typed: true))
    }
}
