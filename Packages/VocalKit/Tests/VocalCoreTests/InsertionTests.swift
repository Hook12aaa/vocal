import Foundation
import Testing
import TestFixtures
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct InsertionTests {
    @Test func insertsInRecordingOrderEvenIfLaterFinishesFirst() async throws {
        let h = try ControllerHarness(focus: [noteX, noteY, noteX, noteY])
        let a = try await h.recordTake(number: 1)
        let b = try await h.recordTake(number: 2)
        #expect(h.controller.pendingCount == 2)

        await h.transcriber.resolve(b, with: .success("bee two"))
        await h.transcriber.resolve(a, with: .success("alpha"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.type("alpha"), .type("bee two")])
        #expect(await h.transcriber.calls == [a, b])
        #expect(h.controller.state == .landed(words: 2, typed: true))
        #expect(try h.store.orphans().isEmpty)
    }

    @Test func nextTakeTypesOnlyAfterThePasteSettles() async throws {
        let inserter = FakeInserter()
        let held = HeldSleeps()
        let h = try ControllerHarness(focus: [noteX, noteY, noteX, noteY], inserter: inserter, sleep: { interval in
            await held.sleep(interval)
            inserter.note(.settled(interval))
        })
        let a = try await h.recordTake(number: 1)
        let b = try await h.recordTake(number: 2)

        await h.transcriber.resolve(a, with: .success("alpha"))
        await h.transcriber.resolve(b, with: .success("bee two"))
        _ = try await held.waitForRequests(1)
        await held.release()
        try await h.waitUntilQueueDrains()

        #expect(Array(h.inserter.log.prefix(3)) == [.type("alpha"), .settled(.milliseconds(300)), .type("bee two")])
    }

    @Test func focusMovedMeansCopiedNotTyped() async throws {
        let h = try ControllerHarness(focus: [noteX, noteZ])
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("one two three"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.copy("one two three")])
        #expect(h.controller.state == .landed(words: 3, typed: false))
        #expect(h.focus.unconsumed == 0)
    }

    @Test func noTargetAtStopIsCopiedWithoutAskingWhichAppIsInFront() async throws {
        let h = try ControllerHarness(focus: [nil])
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("left on the clipboard"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.copy("left on the clipboard")])
        #expect(h.controller.state == .landed(words: 4, typed: false))
        #expect(h.focus.unconsumed == 0)
    }

    @Test func emptyTranscriptTouchesNothing() async throws {
        let h = try ControllerHarness(focus: [noteX])
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("  "))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log.isEmpty)
        #expect(h.controller.state == .nothingHeard)
        #expect(try h.store.orphans().isEmpty)
    }

    @Test func noTypingAccessCopiesAndJams() async throws {
        let h = try ControllerHarness(focus: [noteX], typingGranted: false)
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("hello there"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.copy("hello there")])
        #expect(h.controller.state == .jam(.typingAccessOff))
    }

    @Test func copyFailureKeepsTakeAndJamsTranscriptionFailed() async throws {
        let h = try ControllerHarness(focus: [noteX, noteZ], inserter: FakeInserter(failCopy: true))
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("lost words"))
        try await h.waitUntilQueueDrains()

        #expect(h.controller.state == .jam(.transcriptionFailed))
        #expect(try h.isKeptAsFailed(a))
    }

    @Test func typeFailureJamsTypingAccessOff() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX], inserter: FakeInserter(failType: true))
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("not typed"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log.isEmpty)
        #expect(h.controller.state == .jam(.typingAccessOff))
        #expect(try await h.history.recent().map(\.text) == ["not typed"])
        #expect(try h.store.orphans().isEmpty)
        #expect(try h.store.failedTake() == nil)
    }

    @Test func storeFailureJamsStorageFailed() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX])
        let a = try await h.recordTake(number: 1)
        try FileManager.default.removeItem(at: a)

        await h.transcriber.resolve(a, with: .success("typed fine"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.type("typed fine")])
        #expect(h.controller.state == .jam(.storageFailed))
    }
}
