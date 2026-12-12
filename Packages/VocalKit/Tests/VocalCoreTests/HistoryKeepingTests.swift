import Foundation
import Testing
import VocalCore

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct HistoryKeepingTests {
    @Test func aTypedDictationIsKeptAsTyped() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX])
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("typed and kept"))
        try await h.waitUntilQueueDrains()

        #expect(h.controller.state == .landed(words: 3, typed: true))
        let kept = try await h.history.recent()
        #expect(kept.map(\.text) == ["typed and kept"])
        #expect(kept.map(\.app) == [noteX.bundleID])
        h.retention.set(.off)
        #expect(try await h.history.recent().isEmpty)
    }

    @Test func aPasteNeverTakenLandsAsMissedAndIsKept() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX], inserter: FakeInserter(pasteOutcome: .ignored))
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("never pasted in"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.type("never pasted in")])
        #expect(h.controller.state == .missed(words: 3))
        #expect(try await h.history.recent().first?.text == "never pasted in")
        #expect(try await h.history.recent().first?.app == noteX.bundleID)
        h.retention.set(.off)
        #expect(try await h.history.recent().map(\.text) == ["never pasted in"])
        #expect(try h.store.orphans().isEmpty)
        #expect(try h.store.failedTake() == nil)
    }

    @Test func aDictationWhenTheAppMovedOnIsCopiedLandsUntypedAndIsKept() async throws {
        let h = try ControllerHarness(focus: [noteX, noteZ])
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("moved on"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.copy("moved on")])
        #expect(h.controller.state == .landed(words: 2, typed: false))
        let kept = try await h.history.recent()
        #expect(kept.map(\.text) == ["moved on"])
        #expect(kept.map(\.app) == [noteX.bundleID])
        h.retention.set(.off)
        #expect(try await h.history.recent().map(\.text) == ["moved on"])
    }

    @Test func aTakeWithNoTargetIsKeptWithNoApp() async throws {
        let h = try ControllerHarness(focus: [nil])
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("from nowhere"))
        try await h.waitUntilQueueDrains()

        #expect(h.controller.state == .landed(words: 2, typed: false))
        let kept = try await h.history.recent()
        #expect(kept.map(\.text) == ["from nowhere"])
        #expect(kept.map(\.app) == [nil])
    }

    @Test func aDictationUnderSecureInputIsNeverKept() async throws {
        let h = try ControllerHarness(focus: [noteX, noteZ], secureInputActive: true)
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("a secret"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.copy("a secret")])
        #expect(h.controller.state == .landed(words: 2, typed: false))
        #expect(try await h.history.recent().isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: h.historyDirectory.path).isEmpty)
    }

    @Test func aMissedPasteUnderSecureInputForgetsTheUntypedOneBeforeIt() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX, noteX, noteX], inserter: FakeInserter(pasteOutcome: .ignored))
        h.retention.set(.off)
        let a = try await h.recordTake(number: 1)
        await h.transcriber.resolve(a, with: .success("held until the next"))
        try await h.waitUntilQueueDrains()
        #expect(try await h.history.recent().map(\.text) == ["held until the next"])

        h.secureInput.set(active: true)
        let b = try await h.recordTake(number: 2)
        await h.transcriber.resolve(b, with: .success("a secret"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.type("held until the next"), .type("a secret")])
        #expect(h.controller.state == .missed(words: 2))
        #expect(try await h.history.recent().isEmpty)
    }

    @Test func secureInputIsReadWhenTheTakeStops() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX], secureInputActive: true)
        let a = try await h.recordTake(number: 1)
        h.secureInput.set(active: false)

        await h.transcriber.resolve(a, with: .success("typed in a password field"))
        try await h.waitUntilQueueDrains()

        #expect(h.controller.state == .landed(words: 5, typed: true))
        #expect(try await h.history.recent().isEmpty)
    }

    @Test func aRetriedTakeReadsSecureInputFromTheCurrentProbe() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX], failedTakeKept: true, secureInputActive: true)
        let failed = try #require(try h.store.failedTake())

        h.controller.retryFailedTake()
        await h.transcriber.resolve(failed, with: .success("retried in secret"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.type("retried in secret")])
        #expect(try await h.history.recent().isEmpty)
    }

    @Test func whenHistoryCannotWriteTheTakeJamsAsStorageFailedAndTheNextTakeRuns() async throws {
        let h = try ControllerHarness(focus: [noteX, noteX, noteY, noteY])
        try FileManager.default.removeItem(at: h.historyDirectory)
        let a = try await h.recordTake(number: 1)

        await h.transcriber.resolve(a, with: .success("typed but not kept"))
        try await h.waitUntilQueueDrains()

        #expect(h.controller.state == .jam(.storageFailed))
        #expect(try h.store.orphans().isEmpty)
        #expect(try h.store.failedTake() == nil)

        try FileManager.default.createDirectory(at: h.historyDirectory, withIntermediateDirectories: true)
        let b = try await h.recordTake(number: 2)
        await h.transcriber.resolve(b, with: .success("the next one"))
        try await h.waitUntilQueueDrains()

        #expect(h.inserter.log == [.type("typed but not kept"), .type("the next one")])
        #expect(h.controller.state == .landed(words: 3, typed: true))
        #expect(try await h.history.recent().map(\.text) == ["the next one"])
        #expect(h.focus.unconsumed == 0)
    }
}
