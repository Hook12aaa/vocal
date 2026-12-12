import Testing
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ClearedMessageTests {
    @Test func setupFinishedClearsTheSetupMessage() throws {
        let h = try ControllerHarness(focus: [], modelInstalled: false)
        h.controller.toggle()
        #expect(h.controller.state == .jam(.modelMissing))

        h.controller.setupFinished()
        #expect(h.controller.state == .idle)
    }

    @Test func setupFinishedLeavesATakeKeptForTheModelRetryable() async throws {
        let h = try ControllerHarness(focus: [noteX])
        let a = try await h.recordTake(number: 1)
        await h.transcriber.resolve(a, with: .failure(TranscriberError.modelMissing))
        try await h.waitUntilQueueDrains()
        #expect(h.controller.state == .jam(.modelMissing))

        h.controller.setupFinished()
        #expect(h.controller.state == .jam(.transcriptionFailed))
    }

    @Test func setupFinishedLeavesOtherMessagesAlone() throws {
        let h = try ControllerHarness(focus: [], micGranted: false)
        h.controller.toggle()
        h.controller.setupFinished()
        #expect(h.controller.state == .jam(.micAccessOff))
    }

    @Test func micAccessGrantedClearsTheMicMessage() throws {
        let h = try ControllerHarness(focus: [], micGranted: false)
        h.controller.toggle()
        #expect(h.controller.state == .jam(.micAccessOff))

        h.controller.accessGranted(.mic)
        #expect(h.controller.state == .idle)
    }

    @Test func micAccessGrantedLeavesOtherMessagesAlone() throws {
        let h = try ControllerHarness(focus: [], modelInstalled: false)
        h.controller.toggle()
        h.controller.accessGranted(.mic)
        #expect(h.controller.state == .jam(.modelMissing))
    }

    @Test func typingAccessGrantedClearsTheTypingMessage() async throws {
        let h = try ControllerHarness(focus: [noteX], typingGranted: false)
        let a = try await h.recordTake(number: 1)
        await h.transcriber.resolve(a, with: .success("hello there"))
        try await h.waitForState(.jam(.typingAccessOff))

        h.controller.accessGranted(.typing)
        #expect(h.controller.state == .idle)
    }

    @Test func clearingAMessageRestsOnAKeptTake() throws {
        let h = try ControllerHarness(focus: [], micGranted: false, failedTakeKept: true)
        h.controller.toggle()
        #expect(h.controller.state == .jam(.micAccessOff))

        h.controller.accessGranted(.mic)
        #expect(h.controller.state == .jam(.transcriptionFailed))
    }
}
